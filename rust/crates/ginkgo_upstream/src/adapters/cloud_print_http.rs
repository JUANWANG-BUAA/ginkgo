//! Library cloud print protocol adapter (`print.lib.buaa.edu.cn`, API §6K).
//!
//! Reuses the single frozen `HttpTransport` via a borrowed wrapper and runs in
//! an isolated in-memory `Session` so print-station cookies (`SESSIONID`,
//! `OSESSIONID`) never leak into or overwrite the main CAS cookie jar.
use super::gateway::check_gateway_response;
use crate::{
    auth::session::{RouteMode, Session, SessionCookies},
    codecs::cloud_print as codec,
    foundation::{
        cookie::CookieJar,
        http::{HttpMethod, HttpRequest, HttpResponse, HttpTransport, TransportError},
        webvpn,
    },
    AppError, ErrorCode,
};
use base64::{engine::general_purpose::STANDARD, Engine as _};
use ginkgo_domain::features::{
    cloud_print::{
        validate_cloud_print_file, validate_job_id, CloudPrintJob, CloudPrintOptions,
        CloudPrintPreview, CloudPrintStation, CLOUD_PRINT_FILE_LIMIT,
    },
    mutation::{MutationOutcome, MutationState},
};
use serde_json::json;
use std::time::{SystemTime, UNIX_EPOCH};
use url::Url;

pub const HOST: &str = "print.lib.buaa.edu.cn";
pub const ORIGIN: &str = "https://print.lib.buaa.edu.cn";
pub const PAGE: &str = "https://print.lib.buaa.edu.cn/client/new/cprintPc/cprint.html";
pub const QUEUE_PAGE: &str = "https://print.lib.buaa.edu.cn/client/new/cprintPc/printDoc.html";

const SSO_HOST: &str = "sso.buaa.edu.cn";
const LOGIN_PAGE_PATH: &str = "/authcenter/toLoginPage";
const APP_CALLBACK_PATH: &str = "/api/client/Auth/SSOLogin";
const UNIFIED_ENTRY_PATH: &str = "/api/client/Auth/UniEntry";
const MAX_JSON_LIMIT: usize = 4 * 1024 * 1024;
const MAX_PREVIEW_LIMIT: usize = 8 * 1024 * 1024;

struct BorrowTransport<'a, T>(&'a T);

impl<T: HttpTransport + Sync> HttpTransport for BorrowTransport<'_, T> {
    async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
        self.0.send(request).await
    }
}

fn endpoint(path: &str) -> String {
    format!("{ORIGIN}/api/client/{path}")
}

fn timestamped(path: &str) -> String {
    let stamp = rand::random::<u64>();
    format!("{ORIGIN}/api/client/{path}?timestamp=0.{stamp:016}")
}

fn routed_external_url(mode: RouteMode, raw: &str) -> Result<String, AppError> {
    if mode == RouteMode::WebVpn && webvpn::should_route(raw) {
        webvpn::wrap(raw).map_err(|_| AppError::invalid())
    } else {
        Ok(raw.to_owned())
    }
}

fn https_origin(url: &Url, host: &str) -> bool {
    url.scheme() == "https"
        && url
            .host_str()
            .is_some_and(|candidate| candidate.eq_ignore_ascii_case(host))
        && url.port_or_known_default() == Some(443)
        && url.username().is_empty()
        && url.password().is_none()
        && url.fragment().is_none()
}

fn resolve_target(location: &str, base: &str) -> Result<Url, AppError> {
    let resolved = webvpn::resolve_redirect(location, base).ok_or_else(AppError::changed)?;
    let url = Url::parse(&resolved).map_err(|_| AppError::changed())?;
    if !url.username().is_empty() || url.password().is_some() {
        return Err(AppError::changed());
    }
    Ok(url)
}

fn resolve_absolute_target(raw: &str) -> Result<Url, AppError> {
    let _ = Url::parse(raw).map_err(|_| AppError::changed())?;
    resolve_target(raw, PAGE)
}

/// Build an isolated session sharing only the transport (zero vault persistence).
fn build_isolated_session<'a, T: HttpTransport + Sync>(
    main: &'a Session<T>,
    mode: RouteMode,
    cached_cookies: Option<&SessionCookies>,
) -> Session<BorrowTransport<'a, T>> {
    let isolated = Session::new(BorrowTransport(main.transport()));
    isolated.set_route(mode);
    match mode {
        RouteMode::WebVpn => {
            let webvpn = cached_cookies
                .map(|c| c.webvpn.clone())
                .unwrap_or_else(|| main.cookie_snapshot().webvpn);
            isolated.restore_cookies(SessionCookies {
                direct: CookieJar::new(),
                webvpn,
            });
        }
        RouteMode::Direct | RouteMode::Automatic => {
            if let Some(cached) = cached_cookies {
                isolated.restore_cookies(SessionCookies {
                    direct: cached.direct.clone(),
                    webvpn: CookieJar::new(),
                });
            }
        }
    }
    isolated
}

/// Build a read-only SSO session for Direct CAS hops so `CASTGC` is sent only
/// to `sso.buaa.edu.cn` and never shared with the print host jar.
fn build_direct_sso_session<T: HttpTransport + Sync>(
    main: &Session<T>,
) -> Session<BorrowTransport<'_, T>> {
    let sso = Session::new(BorrowTransport(main.transport()));
    sso.set_route(RouteMode::Direct);
    sso.restore_cookies(SessionCookies {
        direct: main.cookie_snapshot().direct,
        webvpn: CookieJar::new(),
    });
    sso
}

async fn send_checked<T: HttpTransport + Sync>(
    session: &Session<T>,
    request: HttpRequest,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<HttpResponse, AppError> {
    check_owner()?;
    let response = session.send(request).await?;
    check_owner()?;
    check_gateway_response(&response)?;
    Ok(response)
}

async fn auth_check<T: HttpTransport + Sync>(
    print_session: &Session<T>,
    expected_account: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<(), AppError> {
    let mut request = HttpRequest::new(HttpMethod::Post, endpoint("Auth/Check"))
        .header("Content-Length", "0")
        .header("Accept", "application/json, text/plain, */*");
    // Unifound nginx rejects empty POST without Content-Length (HTTP 411).
    request.body = Some(String::new());
    request.response_limit = Some(MAX_JSON_LIMIT);
    let response = send_checked(print_session, request, check_owner).await?;
    let envelope = codec::parse_envelope(response.status, &response.body)?;
    let logon_name = codec::parse_auth_account(&envelope)?;
    if !logon_name.eq_ignore_ascii_case(expected_account) {
        return Err(AppError::module_auth_required());
    }
    Ok(())
}

fn validate_bootstrap(url: &Url) -> Result<(), AppError> {
    if !https_origin(url, HOST) || url.path() != LOGIN_PAGE_PATH {
        return Err(AppError::changed());
    }
    if url.query_pairs().count() != 2 {
        return Err(AppError::changed());
    }
    let redirect_url = url
        .query_pairs()
        .find(|(k, _)| k == "redirectUrl")
        .map(|(_, v)| v.into_owned())
        .ok_or_else(AppError::changed)?;
    let callback = resolve_absolute_target(&redirect_url)?;
    if callback.as_str() != format!("http://{HOST}{APP_CALLBACK_PATH}")
        && callback.as_str() != format!("https://{HOST}{APP_CALLBACK_PATH}")
    {
        return Err(AppError::changed());
    }
    let target_b64 = url
        .query_pairs()
        .find(|(k, _)| k == "targetPageUrl")
        .map(|(_, v)| v.into_owned())
        .ok_or_else(AppError::changed)?;
    let decoded = STANDARD
        .decode(target_b64.as_bytes())
        .map_err(|_| AppError::changed())?;
    let target_raw = std::str::from_utf8(&decoded).map_err(|_| AppError::changed())?;
    let target = resolve_absolute_target(target_raw)?;
    if !https_origin(&target, HOST)
        || target.path() != "/client/new/cprintPc/cprint.html"
        || target.query_pairs().count() != 1
        || !target
            .query_pairs()
            .all(|(k, v)| k == "sessionId" && !v.is_empty())
    {
        return Err(AppError::changed());
    }
    Ok(())
}

fn validate_cas_service(login: &Url) -> Result<Url, AppError> {
    let mut pairs = login.query_pairs();
    let Some((key, value)) = pairs.next() else {
        return Err(AppError::changed());
    };
    if key != "service" || pairs.next().is_some() {
        return Err(AppError::changed());
    }
    let target = resolve_absolute_target(&value)?;
    if !https_origin(&target, HOST)
        || target.query().is_some()
        || !target
            .path()
            .strip_prefix("/authcenter/doAuth/")
            .is_some_and(|id| id.len() == 32 && id.bytes().all(|b| b.is_ascii_hexdigit()))
    {
        return Err(AppError::changed());
    }
    Ok(target)
}

/// Establish or verify an isolated print-station cookie session.
pub async fn ensure_session<T: HttpTransport + Sync>(
    main: &Session<T>,
    mode: RouteMode,
    expected_account: &str,
    cached_cookies: Option<&SessionCookies>,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<SessionCookies, AppError> {
    let effective_mode = match mode {
        RouteMode::WebVpn => RouteMode::WebVpn,
        RouteMode::Direct | RouteMode::Automatic => RouteMode::Direct,
    };
    // Fast path: reuse cached print cookies if Auth/Check still accepts them.
    if let Some(cached) = cached_cookies {
        let isolated = build_isolated_session(main, effective_mode, Some(cached));
        match auth_check(&isolated, expected_account, check_owner).await {
            Ok(()) => return Ok(isolated.cookie_snapshot()),
            Err(err) if err.code == ErrorCode::ModuleAuthRequired => {}
            Err(err) => return Err(err),
        }
    }

    // Fresh isolated login flow: never mutates `main` cookies.
    let print_session = build_isolated_session(main, effective_mode, None);
    let direct_sso = (effective_mode == RouteMode::Direct).then(|| build_direct_sso_session(main));

    let mut page_req = HttpRequest::get(PAGE);
    page_req.response_limit = Some(MAX_JSON_LIMIT);
    let page_resp = send_checked(&print_session, page_req, check_owner).await?;
    if page_resp.status != 200 {
        return Err(AppError::changed());
    }

    match auth_check(&print_session, expected_account, check_owner).await {
        Ok(()) => return Ok(print_session.cookie_snapshot()),
        Err(err) if err.code == ErrorCode::ModuleAuthRequired => {}
        Err(err) => return Err(err),
    }

    let backurl = routed_external_url(effective_mode, PAGE)?;
    let mut sso_page_url =
        Url::parse(&endpoint("Auth/SSoPage")).map_err(|_| AppError::changed())?;
    sso_page_url
        .query_pairs_mut()
        .append_pair("backurl", &backurl);
    let mut sso_req = HttpRequest::get(sso_page_url.as_str())
        .header("Accept", "application/json, text/plain, */*");
    sso_req.response_limit = Some(MAX_JSON_LIMIT);
    let sso_resp = send_checked(&print_session, sso_req, check_owner).await?;
    let sso_env = codec::parse_envelope(sso_resp.status, &sso_resp.body)?;
    let bootstrap_raw = sso_env
        .get("result")
        .and_then(serde_json::Value::as_str)
        .ok_or_else(AppError::changed)?;
    let mut current = resolve_absolute_target(bootstrap_raw)?;
    validate_bootstrap(&current)?;

    let mut expected_service: Option<Url> = None;
    for _ in 0..8 {
        let mut hop_req = HttpRequest::get(current.as_str());
        hop_req.response_limit = Some(MAX_JSON_LIMIT);
        let response = if current.host_str() == Some(SSO_HOST) {
            if let Some(sso) = &direct_sso {
                send_checked(sso, hop_req, check_owner).await?
            } else {
                send_checked(&print_session, hop_req, check_owner).await?
            }
        } else {
            send_checked(&print_session, hop_req, check_owner).await?
        };

        if response.status == 200 {
            if current.host_str() == Some(SSO_HOST) {
                return Err(AppError::session_expired());
            }
            if current.path() == "/client/new/cprintPc/cprint.html" {
                auth_check(&print_session, expected_account, check_owner).await?;
                return Ok(print_session.cookie_snapshot());
            }
            return Err(AppError::changed());
        }

        if !matches!(response.status, 301 | 302 | 303 | 307 | 308) {
            return Err(AppError::changed());
        }
        let location = response.header("location").ok_or_else(AppError::changed)?;
        let mut next = resolve_target(location, &response.final_url)?;

        // Official SSOLogin callback is emitted as HTTP; upgrade only that exact path.
        if next.scheme() == "http"
            && next
                .host_str()
                .is_some_and(|h| h.eq_ignore_ascii_case(HOST))
            && next.port().is_none()
            && next.path() == APP_CALLBACK_PATH
        {
            next.set_scheme("https").map_err(|()| AppError::changed())?;
        }

        if https_origin(&next, SSO_HOST) && next.path() == "/login" && expected_service.is_none() {
            expected_service = Some(validate_cas_service(&next)?);
        } else if !https_origin(&next, HOST) {
            return Err(AppError::with_detail(
                ErrorCode::ChangedResponse,
                "cloud_print_untrusted_redirect",
            ));
        } else if current.path() == APP_CALLBACK_PATH && next.path() == UNIFIED_ENTRY_PATH {
            let mut has_session = false;
            let mut has_func = false;
            for (name, value) in next.query_pairs() {
                match name.as_ref() {
                    "SessionId" if !has_session && !value.is_empty() => has_session = true,
                    "Func" if !has_func && !value.is_empty() => has_func = true,
                    _ => return Err(AppError::changed()),
                }
            }
            if expected_service.is_none() || !has_session || !has_func {
                return Err(AppError::changed());
            }
        } else if current.path() == UNIFIED_ENTRY_PATH {
            if next.path() != "/client/new/cprintPc/cprint.html"
                || !next
                    .query_pairs()
                    .all(|(k, v)| k == "sessionId" && !v.is_empty())
            {
                return Err(AppError::changed());
            }
        } else if !expected_service.as_ref().is_some_and(|service| {
            service.path() == next.path()
                || matches!(
                    next.path(),
                    APP_CALLBACK_PATH | "/client/new/cprintPc/cprint.html"
                )
        }) {
            return Err(AppError::changed());
        }
        current = next;
    }

    Err(AppError::new(ErrorCode::RedirectLimit))
}

pub async fn load_jobs<T: HttpTransport + Sync>(
    main: &Session<T>,
    mode: RouteMode,
    cookies: &SessionCookies,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<Vec<CloudPrintJob>, AppError> {
    let session = build_isolated_session(main, mode, Some(cookies));
    let mut request = HttpRequest::get(timestamped("PrintJob/Get"))
        .header("Accept", "application/json, text/plain, */*");
    request.response_limit = Some(MAX_JSON_LIMIT);
    let response = send_checked(&session, request, check_owner).await?;
    let envelope = codec::parse_envelope(response.status, &response.body)?;
    codec::parse_jobs(&envelope)
}

pub async fn load_preview<T: HttpTransport + Sync>(
    main: &Session<T>,
    mode: RouteMode,
    cookies: &SessionCookies,
    job_id: &str,
    raw_create_time: &str,
    page: u32,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<CloudPrintPreview, AppError> {
    validate_job_id(job_id)?;
    if page == 0
        || raw_create_time.is_empty()
        || raw_create_time.len() > 24
        || !raw_create_time.bytes().all(|b| b.is_ascii_digit())
    {
        return Err(AppError::invalid());
    }
    let session = build_isolated_session(main, mode, Some(cookies));
    let mut url =
        Url::parse(&timestamped("PrintJob/PreviewPage")).map_err(|_| AppError::changed())?;
    url.query_pairs_mut()
        .append_pair("dwJobId", job_id)
        .append_pair("dwCreateTime", raw_create_time)
        .append_pair("pageNo", &page.to_string());
    let mut request =
        HttpRequest::get(url.as_str()).header("Accept", "application/json, text/plain, */*");
    request.response_limit = Some(MAX_PREVIEW_LIMIT);
    let response = send_checked(&session, request, check_owner).await?;
    let envelope = codec::parse_envelope(response.status, &response.body)?;
    let png_bytes = codec::parse_preview_png(&envelope)?;
    Ok(CloudPrintPreview { png_bytes })
}

pub async fn load_stations<T: HttpTransport + Sync>(
    main: &Session<T>,
    mode: RouteMode,
    cookies: &SessionCookies,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<Vec<CloudPrintStation>, AppError> {
    let session = build_isolated_session(main, mode, Some(cookies));
    let mut groups_req = HttpRequest::get(endpoint("Station/GetSrvList"))
        .header("Accept", "application/json, text/plain, */*");
    groups_req.response_limit = Some(MAX_JSON_LIMIT);
    let groups_resp = send_checked(&session, groups_req, check_owner).await?;
    let groups_env = codec::parse_envelope(groups_resp.status, &groups_resp.body)?;

    let mut devices_req = HttpRequest::get(timestamped("Station/GetList"))
        .header("Accept", "application/json, text/plain, */*");
    devices_req.response_limit = Some(MAX_JSON_LIMIT);
    let devices_resp = send_checked(&session, devices_req, check_owner).await?;
    let devices_env = codec::parse_envelope(devices_resp.status, &devices_resp.body)?;
    codec::parse_stations(&groups_env, &devices_env)
}

/// Single non-idempotent upload to `POST /api/client/CloudPrint/Upload`.
/// Never retries once sent; uncertain responses direct the user to refresh the queue.
pub async fn upload_file<T: HttpTransport + Sync>(
    main: &Session<T>,
    mode: RouteMode,
    cookies: &SessionCookies,
    name: &str,
    mut bytes: Vec<u8>,
    options: CloudPrintOptions,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> MutationOutcome {
    let Ok(kind) = validate_cloud_print_file(name, bytes.len()) else {
        return MutationOutcome::not_submitted("文件格式或大小不符合要求（需 1 B 至 32 MiB）");
    };
    if options.validate_for_file(kind.is_image).is_err() {
        return MutationOutcome::not_submitted("打印参数无效，未提交");
    }
    if check_owner().is_err() {
        return MutationOutcome::not_submitted("账号会话已变化，未上传");
    }

    let paper = options.effective_paper(kind.disables_auto_paper);
    let (from, to) = options.effective_page_range(kind.is_image);

    let mut upload_name = name.to_owned();
    let mut upload_mime = kind.mime;
    if kind.is_jpeg
        && options.convert_jpeg_to_pdf
        && let Some(pdf_bytes) = codec::wrap_jpeg_as_single_page_pdf(&bytes, paper)
        && pdf_bytes.len() <= CLOUD_PRINT_FILE_LIMIT
    {
        bytes = pdf_bytes;
        upload_name = format!("{name}.pdf");
        upload_mime = "application/pdf";
    }

    let Ok(tick) = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis())
    else {
        return MutationOutcome::not_submitted("本机时间异常，未上传");
    };
    let Ok(back_url) = routed_external_url(mode, &format!("{QUEUE_PAGE}?t={tick}")) else {
        return MutationOutcome::not_submitted("回调地址构造失败，未上传");
    };

    let boundary = format!("ginkgo-print-{:032x}", rand::random::<u128>());
    let prefix = format!(
            "--{boundary}\r\nContent-Disposition: form-data; name=\"szPath\"; filename=\"{upload_name}\"\r\nContent-Type: {upload_mime}\r\n\r\n"
        );
    let mut trailer = Vec::with_capacity(1024);
    trailer.extend_from_slice(b"\r\n");

    let paper_str = paper.wire_code().to_string();
    let from_str = from.to_string();
    let to_str = to.to_string();
    let copies_str = options.copies.to_string();
    for (key, value) in [
        ("dwColor", options.color.wire_code()),
        ("dwPaperId", paper_str.as_str()),
        ("dwDuplex", options.duplex.wire_code()),
        ("dwFrom", from_str.as_str()),
        ("dwTo", to_str.as_str()),
        ("dwCopies", copies_str.as_str()),
        ("BackURL", back_url.as_str()),
    ] {
        trailer.extend_from_slice(
            format!(
                "--{boundary}\r\nContent-Disposition: form-data; name=\"{key}\"\r\n\r\n{value}\r\n"
            )
            .as_bytes(),
        );
    }
    trailer.extend_from_slice(format!("--{boundary}--\r\n").as_bytes());

    let body = super::upload_body::wrap(bytes, prefix.as_bytes(), &trailer);
    let origin_header = if mode == RouteMode::WebVpn {
        format!("https://{}", webvpn::GATEWAY_HOST)
    } else {
        ORIGIN.to_owned()
    };
    let mut request = HttpRequest::new(HttpMethod::Post, endpoint("CloudPrint/Upload"))
        .header(
            "Content-Type",
            &format!("multipart/form-data; boundary={boundary}"),
        )
        .header("Origin", &origin_header)
        .header("Referer", PAGE);
    request.binary_body = Some(body);
    request.response_limit = Some(MAX_JSON_LIMIT);

    let session = build_isolated_session(main, mode, Some(cookies));
    if check_owner().is_err() {
        return MutationOutcome::not_submitted("账号会话已变化，未上传");
    }
    let response = match session.send(request).await {
        Ok(resp) => resp,
        Err(err) if err.code == ErrorCode::NetworkUnreachable => {
            return MutationOutcome::not_submitted("当前网络不可达，未上传，请检查网络后重试");
        }
        Err(_) => {
            return MutationOutcome::new(
                MutationState::Uncertain,
                "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
            );
        }
    };
    if check_owner().is_err() {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "上传已发送但账号已切换，请切回原账号查看待打印列表",
        );
    }
    if check_gateway_response(&response).is_err() {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "网关登录态可能已失效，请刷新待打印列表核实后再决定是否重试",
        );
    }
    classify_upload_response(&response)
}

pub fn classify_upload_response(response: &HttpResponse) -> MutationOutcome {
    if response.status == 413 {
        return MutationOutcome::new(
            MutationState::Rejected,
            "文件超过图书馆云打印服务器大小限制，未入队",
        );
    }
    if !matches!(response.status, 302 | 303) {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
        );
    }
    let Some(location) = response.header("location") else {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
        );
    };
    let Ok(url) = resolve_target(location, &response.final_url) else {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
        );
    };
    if !https_origin(&url, HOST) || url.path() != "/client/new/cprintPc/printDoc.html" {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
        );
    }
    let mut codes = url.query_pairs().filter(|(k, _)| k == "code");
    let parsed = codes.next().and_then(|(_, v)| v.parse::<i32>().ok());
    if codes.next().is_some() {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
        );
    }
    match parsed {
        Some(0) => MutationOutcome::new(
            MutationState::Accepted,
            "文档已上传至图书馆待打印队列，请到自助文印机刷卡或扫码打印",
        ),
        Some(_) => MutationOutcome::new(
            MutationState::Rejected,
            "云打印服务器拒绝了该文件，请检查文档格式或转为 PDF 后重试",
        ),
        None => MutationOutcome::new(
            MutationState::Uncertain,
            "上传结果待核实，请刷新待打印列表确认后再决定是否重传",
        ),
    }
}

/// Single non-idempotent delete of a queued print job (`POST /api/client/PrintJob/Del`).
pub async fn delete_job<T: HttpTransport + Sync>(
    main: &Session<T>,
    mode: RouteMode,
    cookies: &SessionCookies,
    job_id: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> MutationOutcome {
    if validate_job_id(job_id).is_err() {
        return MutationOutcome::not_submitted("文档编号无效，未删除");
    }
    if check_owner().is_err() {
        return MutationOutcome::not_submitted("账号会话已变化，未删除");
    }
    let payload = json!({
        "dwJobId": job_id,
        "dwOldJobId": job_id,
    })
    .to_string();
    let mut request = HttpRequest::new(HttpMethod::Post, endpoint("PrintJob/Del"))
        .header("Content-Type", "application/json")
        .header("Referer", PAGE);
    request.body = Some(payload);
    request.response_limit = Some(MAX_JSON_LIMIT);

    let session = build_isolated_session(main, mode, Some(cookies));
    let response = match session.send(request).await {
        Ok(resp) => resp,
        Err(err) if err.code == ErrorCode::NetworkUnreachable => {
            return MutationOutcome::not_submitted("当前网络不可达，未删除");
        }
        Err(_) => {
            return MutationOutcome::new(
                MutationState::Uncertain,
                "删除结果待核实，请刷新待打印列表确认",
            );
        }
    };
    if check_owner().is_err() {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "删除已发送但账号已切换，请切回原账号核对列表",
        );
    }
    if check_gateway_response(&response).is_err() {
        return MutationOutcome::new(
            MutationState::Uncertain,
            "删除结果待核实，请刷新待打印列表确认",
        );
    }
    match codec::parse_envelope(response.status, &response.body) {
        Ok(_) => MutationOutcome::new(MutationState::Accepted, "已从待打印队列移除该文档"),
        Err(err) if err.code == ErrorCode::BusinessRejected && response.status == 200 => {
            MutationOutcome::new(MutationState::Rejected, "服务器拒绝删除该文档，请刷新列表")
        }
        Err(_) => MutationOutcome::new(
            MutationState::Uncertain,
            "删除结果待核实，请刷新待打印列表确认",
        ),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::test_support::MockTransport;
    use ginkgo_domain::features::cloud_print::{
        CloudPrintColor, CloudPrintDuplex, CloudPrintPaper,
    };

    fn bootstrap_url() -> String {
        let target = STANDARD.encode(
            "https://print.lib.buaa.edu.cn/client/new/cprintPc/cprint.html?sessionId=abc123",
        );
        format!(
            "https://print.lib.buaa.edu.cn/authcenter/toLoginPage?redirectUrl=http://print.lib.buaa.edu.cn/api/client/Auth/SSOLogin&targetPageUrl={target}"
        )
    }

    #[tokio::test]
    async fn direct_sso_login_isolates_cookies_and_upgrades_http_callback() {
        let do_auth =
            "https://print.lib.buaa.edu.cn/authcenter/doAuth/0123456789abcdef0123456789abcdef";
        let sso_redirect = "https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fprint.lib.buaa.edu.cn%2Fauthcenter%2FdoAuth%2F0123456789abcdef0123456789abcdef";
        let transport =
            MockTransport::with_responses(vec![
            HttpResponse::new(200, PAGE, "<html></html>")
                .with_set_cookie("SESSIONID=; Path=/; Secure; HttpOnly"),
            HttpResponse::new(200, endpoint("Auth/Check"), r#"{"code":4,"result":null}"#)
                .with_set_cookie("OSESSIONID=o-init; Path=/"),
            HttpResponse::new(
                200,
                endpoint("Auth/SSoPage"),
                serde_json::json!({"code":0,"result":bootstrap_url()}).to_string(),
            ),
            HttpResponse::new(302, bootstrap_url(), "").with_header("Location", sso_redirect),
            HttpResponse::new(302, sso_redirect, "")
                .with_header("Location", &format!("{do_auth}?ticket=ST-print")),
            // Upstream emits HTTP callback; adapter must upgrade to HTTPS.
            HttpResponse::new(302, format!("{do_auth}?ticket=ST-print"), "")
                .with_header("Location", "http://print.lib.buaa.edu.cn/api/client/Auth/SSOLogin"),
            HttpResponse::new(302, endpoint("Auth/SSOLogin"), "").with_header(
                "Location",
                "https://print.lib.buaa.edu.cn/api/client/Auth/UniEntry?SessionId=s1&Func=upload",
            ),
            HttpResponse::new(302, endpoint("Auth/UniEntry"), "")
                .with_header("Location", &format!("{PAGE}?sessionId=s1"))
                .with_set_cookie("SESSIONID=print-live; Path=/; Secure; HttpOnly"),
            HttpResponse::new(200, format!("{PAGE}?sessionId=s1"), "<html>ok</html>"),
            HttpResponse::new(
                200,
                endpoint("Auth/Check"),
                r#"{"code":0,"result":{"szLogonName":"sy2501001"}}"#,
            ),
        ]);
        let main = Session::new(transport.clone());
        main.set_route(RouteMode::Direct);
        let mut seeded = CookieJar::new();
        seeded.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-main; Path=/; Secure; HttpOnly",
            CookieJar::now_ms(),
        );
        main.restore_cookies(SessionCookies {
            direct: seeded,
            webvpn: CookieJar::new(),
        });

        let cookies = ensure_session(&main, RouteMode::Direct, "sy2501001", None, &|| Ok(()))
            .await
            .expect("cloud print login succeeds");

        // Print cookies stay isolated and never pollute main session.
        assert!(!main.cookie_snapshot().direct.contains("SESSIONID"));
        assert!(!main.cookie_snapshot().direct.contains("OSESSIONID"));
        assert!(cookies.direct.contains("SESSIONID"));
        assert!(!cookies.direct.contains("CASTGC"));

        let requests = transport.requests();
        // Auth/Check sends explicit Content-Length: 0.
        assert_eq!(requests[1].header_value("Content-Length"), Some("0"));
        // SSO request carried CASTGC; print requests did NOT.
        assert_eq!(requests[4].url, sso_redirect);
        assert!(requests[4]
            .header_value("Cookie")
            .is_some_and(|c| c.contains("CASTGC=TGT-main")));
        // Upgraded callback used HTTPS.
        assert_eq!(requests[6].url, endpoint("Auth/SSOLogin"));
        assert!(requests[6]
            .header_value("Cookie")
            .is_none_or(|c| !c.contains("CASTGC")));
    }

    #[tokio::test]
    async fn upload_builds_exact_multipart_and_classifies_redirect_outcomes() {
        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            302,
            endpoint("CloudPrint/Upload"),
            "",
        )
        .with_header(
            "Location",
            "https://print.lib.buaa.edu.cn/client/new/cprintPc/printDoc.html?t=123&code=0&message=",
        )]);
        let main = Session::new(transport.clone());
        main.set_route(RouteMode::Direct);
        let cookies = SessionCookies {
            direct: CookieJar::new(),
            webvpn: CookieJar::new(),
        };
        let options = CloudPrintOptions {
            color: CloudPrintColor::Color,
            paper: CloudPrintPaper::A3,
            duplex: CloudPrintDuplex::LongEdge,
            copies: 3,
            page_from: Some(2),
            page_to: Some(5),
            convert_jpeg_to_pdf: true,
        };
        let outcome = upload_file(
            &main,
            RouteMode::Direct,
            &cookies,
            "作业.pdf",
            b"%PDF-1.4\n%%EOF\n".to_vec(),
            options,
            &|| Ok(()),
        )
        .await;
        assert_eq!(outcome.state, MutationState::Accepted);

        let sent = &transport.requests()[0];
        assert_eq!(sent.url, endpoint("CloudPrint/Upload"));
        assert_eq!(sent.header_value("Origin"), Some(ORIGIN));
        assert_eq!(sent.header_value("Referer"), Some(PAGE));
        let raw = String::from_utf8_lossy(sent.binary_body.as_ref().expect("multipart body"));
        assert!(raw.contains("name=\"szPath\"; filename=\"作业.pdf\""));
        assert!(raw.contains("name=\"dwColor\"\r\n\r\n2\r\n"));
        assert!(raw.contains("name=\"dwPaperId\"\r\n\r\n8\r\n"));
        assert!(raw.contains("name=\"dwDuplex\"\r\n\r\n3\r\n"));
        assert!(raw.contains("name=\"dwFrom\"\r\n\r\n2\r\n"));
        assert!(raw.contains("name=\"dwTo\"\r\n\r\n5\r\n"));
        assert!(raw.contains("name=\"dwCopies\"\r\n\r\n3\r\n"));
        assert!(raw.contains("name=\"BackURL\"\r\n\r\nhttps://print.lib.buaa.edu.cn/client/new/cprintPc/printDoc.html?t="));

        // 413 -> Rejected, nonzero code -> Rejected, wrong redirect / 200 -> Uncertain.
        assert_eq!(
            classify_upload_response(&HttpResponse::new(413, endpoint("CloudPrint/Upload"), ""))
                .state,
            MutationState::Rejected
        );
        assert_eq!(
            classify_upload_response(
                &HttpResponse::new(302, endpoint("CloudPrint/Upload"), "").with_header(
                    "Location",
                    "https://print.lib.buaa.edu.cn/client/new/cprintPc/printDoc.html?code=7&message=secret"
                )
            )
            .state,
            MutationState::Rejected
        );
        assert_eq!(
            classify_upload_response(&HttpResponse::new(200, endpoint("CloudPrint/Upload"), ""))
                .state,
            MutationState::Uncertain
        );
        assert_eq!(
            classify_upload_response(
                &HttpResponse::new(302, endpoint("CloudPrint/Upload"), "")
                    .with_header("Location", "https://evil.example/printDoc.html?code=0")
            )
            .state,
            MutationState::Uncertain
        );
    }

    #[tokio::test]
    async fn webvpn_upload_sets_gateway_origin_and_wraps_backurl() {
        let wrapped_upload = webvpn::wrap(&endpoint("CloudPrint/Upload")).unwrap();
        let wrapped_queue = webvpn::wrap(&format!("{QUEUE_PAGE}?t=1&code=0")).unwrap();
        let transport =
            MockTransport::with_responses(vec![
                HttpResponse::new(302, &wrapped_upload, "").with_header("Location", &wrapped_queue)
            ]);
        let main = Session::new(transport.clone());
        main.set_route(RouteMode::WebVpn);
        let cookies = SessionCookies {
            direct: CookieJar::new(),
            webvpn: CookieJar::new(),
        };
        let outcome = upload_file(
            &main,
            RouteMode::WebVpn,
            &cookies,
            "notes.pdf",
            b"%PDF-1.4\n%%EOF\n".to_vec(),
            CloudPrintOptions::default(),
            &|| Ok(()),
        )
        .await;
        assert_eq!(outcome.state, MutationState::Accepted);
        let sent = &transport.requests()[0];
        assert_eq!(sent.header_value("Origin"), Some("https://d.buaa.edu.cn"));
        let raw = String::from_utf8_lossy(sent.binary_body.as_ref().unwrap());
        assert!(raw.contains("https://d.buaa.edu.cn/https/"));
    }

    #[tokio::test]
    async fn delete_job_posts_json_and_classifies_outcomes() {
        let transport = MockTransport::with_responses(vec![
            HttpResponse::new(200, endpoint("PrintJob/Del"), r#"{"code":0,"result":true}"#),
            HttpResponse::new(
                200,
                endpoint("PrintJob/Del"),
                r#"{"code":16781313,"message":"denied"}"#,
            ),
            HttpResponse::new(503, endpoint("PrintJob/Del"), "busy"),
        ]);
        let main = Session::new(transport.clone());
        main.set_route(RouteMode::Direct);
        let cookies = SessionCookies {
            direct: CookieJar::new(),
            webvpn: CookieJar::new(),
        };

        let accepted = delete_job(&main, RouteMode::Direct, &cookies, "90012", &|| Ok(())).await;
        assert_eq!(accepted.state, MutationState::Accepted);
        let sent = &transport.requests()[0];
        assert_eq!(sent.url, endpoint("PrintJob/Del"));
        assert_eq!(
            sent.body.as_deref(),
            Some(r#"{"dwJobId":"90012","dwOldJobId":"90012"}"#)
        );
        assert_eq!(sent.header_value("Content-Type"), Some("application/json"));

        let rejected = delete_job(&main, RouteMode::Direct, &cookies, "90012", &|| Ok(())).await;
        assert_eq!(rejected.state, MutationState::Rejected);
        assert!(rejected.message.contains("拒绝"));

        let uncertain = delete_job(&main, RouteMode::Direct, &cookies, "90012", &|| Ok(())).await;
        assert_eq!(uncertain.state, MutationState::Uncertain);
    }

    #[tokio::test]
    async fn load_preview_decodes_png_and_surfaces_code_one_rejection() {
        let fake_png = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR";
        let encoded = STANDARD.encode(fake_png);
        let transport = MockTransport::with_responses(vec![
            HttpResponse::new(
                200,
                endpoint("PrintJob/PreviewPage"),
                serde_json::json!({"code": 0, "result": encoded}).to_string(),
            ),
            HttpResponse::new(
                200,
                endpoint("PrintJob/PreviewPage"),
                r#"{"code":1,"message":"image preview unsupported"}"#,
            ),
        ]);
        let main = Session::new(transport.clone());
        main.set_route(RouteMode::Direct);
        let cookies = SessionCookies {
            direct: CookieJar::new(),
            webvpn: CookieJar::new(),
        };

        let preview = load_preview(
            &main,
            RouteMode::Direct,
            &cookies,
            "90012",
            "102030",
            1,
            &|| Ok(()),
        )
        .await
        .expect("preview decodes PNG");
        assert_eq!(preview.png_bytes, fake_png);
        assert!(transport.requests()[0]
            .url
            .contains("dwJobId=90012&dwCreateTime=102030&pageNo=1"));

        let err = load_preview(
            &main,
            RouteMode::Direct,
            &cookies,
            "90012",
            "102030",
            1,
            &|| Ok(()),
        )
        .await
        .unwrap_err();
        assert_eq!(err.code, ErrorCode::BusinessRejected);
        assert_eq!(err.detail.as_deref(), Some("cloud_print_code_1"));
    }
}
