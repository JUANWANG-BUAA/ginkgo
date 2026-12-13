//! SPOC assignment pagination and detail requests (API.md §7.1).
pub use super::spoc_auth::{authenticate, SpocAuth, SPOC_BASE};
use super::{
    gateway::check_gateway_response,
    spoc_auth::{classify_refusal, decode, get, headers},
};
use crate::{
    auth::session::Session,
    codecs::homework::{self, HomeworkPage},
    foundation::http::{HttpRequest, HttpResponse, HttpTransport},
    AppError, ErrorCode,
};
use std::{
    collections::{BTreeMap, BTreeSet},
    future::{poll_fn, Future},
    pin::Pin,
    task::Poll,
};

pub const ASSIGNMENT_SQL_ID: &str = "1713252980496efac7d5d9985e81693116d3e8a52ebf2b";

pub async fn load_page<T: HttpTransport>(
    session: &Session<T>,
    auth: &SpocAuth,
    term_code: &str,
    page: i32,
) -> Result<HomeworkPage, AppError> {
    if auth.token.trim().is_empty()
        || auth.role.trim().is_empty()
        || term_code.trim().is_empty()
        || !(1..=100).contains(&page)
    {
        return Err(AppError::invalid());
    }
    let plain = page_payload(term_code, page);
    let encoded = homework::encrypt_page_param(&plain);
    let body = serde_json::json!({"param": encoded}).to_string();
    let request = headers(
        HttpRequest::post_form(format!("{SPOC_BASE}/inco/ht/queryListByPage"), body)
            .header("Content-Type", "application/json"),
        auth,
    );
    let response = session.send_with_fallback(request).await?;
    let page_data = decode_page(&response)?;
    if page_data.page_num != page {
        return Err(AppError::with_detail(
            ErrorCode::ChangedResponse,
            "spoc_page_num",
        ));
    }
    Ok(page_data)
}

pub fn page_payload(term_code: &str, page: i32) -> String {
    format!(
        r#"{{"pageSize":15,"pageNum":{page},"sqlid":"{ASSIGNMENT_SQL_ID}","xnxq":{term},"kcid":"","yzwz":""}}"#,
        term = serde_json::Value::String(term_code.to_owned())
    )
}

fn decode_page(response: &HttpResponse) -> Result<HomeworkPage, AppError> {
    check_gateway_response(response)?;
    if matches!(response.status, 401 | 403) {
        return Err(classify_refusal(response));
    }
    if !(200..300).contains(&response.status) {
        return Err(AppError::new(ErrorCode::ServiceUnavailable));
    }
    if response.body.trim_start().starts_with('<') {
        return Err(classify_refusal(response));
    }
    let value: serde_json::Value = serde_json::from_str(&response.body)
        .map_err(|_| AppError::with_detail(ErrorCode::ChangedResponse, "spoc_page_json"))?;
    homework::parse_page(homework::content(&value)?.clone())
}

pub async fn load<T: HttpTransport>(
    session: &Session<T>,
) -> Result<homework::HomeworkData, AppError> {
    let auth = authenticate(session).await?;
    let param =
        "YHrxtTavu6raCwC0/qdgYffB9evWHBkTng/XS4W6j3f/TPo02iEPSoegscDTRNzIPRG49o3RHl4JiFCXAiBkkA==";
    let response = session
        .send_with_fallback(headers(
            HttpRequest::post_form(
                format!("{SPOC_BASE}/inco/ht/queryOne"),
                serde_json::json!({"param":param}).to_string(),
            )
            .header("Content-Type", "application/json"),
            &auth,
        ))
        .await?;
    let value = decode(&response)?;
    let term = homework::content(&value)?;
    let code = term["mrxq"]
        .as_str()
        .filter(|s| !s.is_empty())
        .ok_or_else(|| AppError::with_detail(ErrorCode::ChangedResponse, "spoc_term_mrxq"))?;
    let query = url::form_urlencoded::Serializer::new(String::new())
        .append_pair("kcmc", "")
        .append_pair("xnxq", code)
        .finish();
    let courses = get(session, &auth, &format!("/jxkj/queryKclb?{query}")).await?;
    homework::apply_course_context(&mut [], &courses)?;
    let mut items = Vec::new();
    let mut ids = BTreeSet::new();
    for number in 1..=100 {
        let mut page = load_page(session, &auth, code, number).await?;
        homework::apply_course_context(&mut page.items, &courses)?;
        let has_next = page
            .has_next
            .unwrap_or_else(|| page.pages.is_some_and(|pages| number < pages));
        for item in page.items {
            if !ids.insert(item.id.clone()) {
                return Err(AppError::with_detail(
                    ErrorCode::ChangedResponse,
                    "spoc_dup_item",
                ));
            }
            items.push(item);
        }
        if !has_next {
            // Combine all three SPOC course-role signals without letting a
            // student-scoped `queryKclb` `juese` skip TA verification:
            // 1. `/kc/queryXskcListPage` + `/kc/queryZjkcListPage` (mycourse/index)
            // 2. `/kc/queryYhSflx?kcid=...` (coursecenter/index canonical ACL:
            //    "1"/"6"=teacher, "3"=assistant, "2"=student)
            // 3. `/jxkj/queryKclb` `juese` ("1"=teacher, "2"=assistant, "3"=student)
            // Classification is optional: errors never erase assignments.
            let unique_course_ids: Vec<String> = items
                .iter()
                .filter_map(|item| item.course_id.clone())
                .collect::<BTreeSet<_>>()
                .into_iter()
                .take(30)
                .collect();
            let (lists_complete, students, assistants, sflx_roles) =
                match tokio::time::timeout(std::time::Duration::from_secs(12), async {
                    tokio::join!(
                        course_ids(session, &auth, "/kc/queryXskcListPage"),
                        course_ids(session, &auth, "/kc/queryZjkcListPage"),
                        query_course_sflx_roles(session, &auth, &unique_course_ids),
                    )
                })
                .await
                {
                    Ok((Ok(students), Ok(assistants), sflx)) => (true, students, assistants, sflx),
                    Ok((Ok(students), Err(_), sflx)) => (false, students, BTreeSet::new(), sflx),
                    Ok((Err(_), Ok(assistants), sflx)) => {
                        (false, BTreeSet::new(), assistants, sflx)
                    }
                    Ok((Err(_), Err(_), sflx)) => (false, BTreeSet::new(), BTreeSet::new(), sflx),
                    Err(_) => (false, BTreeSet::new(), BTreeSet::new(), BTreeMap::new()),
                };
            apply_course_roles_with_sflx(&mut items, &students, &assistants, &sflx_roles);
            let sflx_complete = !unique_course_ids.is_empty()
                && unique_course_ids
                    .iter()
                    .all(|id| sflx_roles.contains_key(id));
            let roles_complete = lists_complete || sflx_complete;
            return Ok(homework::HomeworkData {
                term_code: code.to_owned(),
                term_name: term["dqxq"].as_str().unwrap_or("").to_owned(),
                items,
                roles_complete,
            });
        }
    }
    Err(AppError::changed())
}

async fn query_course_sflx<T: HttpTransport>(
    session: &Session<T>,
    auth: &SpocAuth,
    course_id: &str,
) -> Option<&'static str> {
    let query = url::form_urlencoded::Serializer::new(String::new())
        .append_pair("kcid", course_id)
        .finish();
    let value = get(session, auth, &format!("/kc/queryYhSflx?{query}"))
        .await
        .ok()?;
    let raw = match &value {
        serde_json::Value::String(s) => s.trim().to_owned(),
        serde_json::Value::Number(n) => n.to_string(),
        _ => return None,
    };
    match raw.as_str() {
        "1" | "6" => Some("teacher"),
        "3" => Some("assistant"),
        "2" => Some("student"),
        _ => None,
    }
}

/// Drive borrowed futures with a sliding bounded concurrency window of `limit`.
async fn run_bounded<'a, I, O, F>(
    items: &'a [I],
    limit: usize,
    mut make_future: impl FnMut(&'a I) -> F,
) -> Vec<(&'a I, O)>
where
    F: Future<Output = O> + 'a,
{
    let limit = limit.max(1);
    let mut pending = items.iter();
    let mut active: Vec<(&'a I, Pin<Box<F>>)> = Vec::with_capacity(limit);
    let mut results = Vec::with_capacity(items.len());
    poll_fn(|cx| {
        while active.len() < limit {
            let Some(item) = pending.next() else {
                break;
            };
            active.push((item, Box::pin(make_future(item))));
        }
        let mut idx = 0;
        let mut progressed = false;
        while idx < active.len() {
            match active[idx].1.as_mut().poll(cx) {
                Poll::Ready(out) => {
                    let (item, _) = active.swap_remove(idx);
                    results.push((item, out));
                    progressed = true;
                }
                Poll::Pending => idx += 1,
            }
        }
        if active.is_empty() && pending.len() == 0 {
            Poll::Ready(())
        } else if progressed {
            cx.waker().wake_by_ref();
            Poll::Pending
        } else {
            Poll::Pending
        }
    })
    .await;
    results
}

async fn query_course_sflx_roles<T: HttpTransport>(
    session: &Session<T>,
    auth: &SpocAuth,
    course_ids: &[String],
) -> BTreeMap<String, &'static str> {
    let mut roles = BTreeMap::new();
    for (id, role) in run_bounded(course_ids, 4, |id| query_course_sflx(session, auth, id)).await {
        if let Some(role) = role {
            roles.insert(id.clone(), role);
        }
    }
    roles
}

#[cfg(test)]
fn apply_course_roles(
    items: &mut [homework::HomeworkItem],
    students: &BTreeSet<String>,
    assistants: &BTreeSet<String>,
) {
    apply_course_roles_with_sflx(items, students, assistants, &BTreeMap::new());
}

fn apply_course_roles_with_sflx(
    items: &mut [homework::HomeworkItem],
    students: &BTreeSet<String>,
    assistants: &BTreeSet<String>,
    sflx_roles: &BTreeMap<String, &'static str>,
) {
    for item in items {
        let Some(id) = item.course_id.as_deref() else {
            continue;
        };
        if let Some(role) = sflx_roles.get(id) {
            item.course_role = Some((*role).into());
            continue;
        }
        if matches!(item.course_role.as_deref(), Some("assistant" | "teacher")) {
            continue;
        }
        if assistants.contains(id) && !students.contains(id) {
            item.course_role = Some("assistant".into());
        } else if students.contains(id) {
            item.course_role = Some("student".into());
        }
    }
}

pub(crate) async fn course_ids<T: HttpTransport>(
    session: &Session<T>,
    auth: &SpocAuth,
    path: &str,
) -> Result<BTreeSet<String>, AppError> {
    let mut ids = BTreeSet::new();
    for page in 1..=100 {
        let value = get(
            session,
            auth,
            &format!("{path}?pageSize=100&pageNum={page}"),
        )
        .await?;
        let empty = Vec::new();
        let rows = match value.get("list") {
            Some(serde_json::Value::Array(list)) => list,
            Some(serde_json::Value::Null) => &empty,
            _ => return Err(AppError::changed()),
        };
        for row in rows {
            let id = match row.get("kcid") {
                Some(serde_json::Value::String(id)) if !id.trim().is_empty() => id.clone(),
                Some(serde_json::Value::Number(num)) => num.to_string(),
                _ => return Err(AppError::changed()),
            };
            ids.insert(id);
        }
        let has_next = match value.get("hasNextPage") {
            Some(serde_json::Value::Bool(next)) => *next,
            None | Some(serde_json::Value::Null) => rows.len() >= 100,
            _ => return Err(AppError::changed()),
        };
        if !has_next {
            return Ok(ids);
        }
    }
    Err(AppError::changed())
}

pub async fn load_detail<T: HttpTransport>(
    session: &Session<T>,
    id: &str,
) -> Result<homework::HomeworkDetail, AppError> {
    if id.trim().is_empty() {
        return Err(AppError::invalid());
    }
    let auth = authenticate(session).await?;
    let query = url::form_urlencoded::Serializer::new(String::new())
        .append_pair("id", id)
        .finish();
    let assignment = get(session, &auth, &format!("/kczy/queryKczyInfoByid?{query}")).await?;
    let query = url::form_urlencoded::Serializer::new(String::new())
        .append_pair("kczyid", id)
        .finish();
    let submission = get(
        session,
        &auth,
        &format!("/kczy/queryXsSubmitKczyInfo?{query}"),
    )
    .await?;
    homework::parse_detail(
        &serde_json::json!({"assignment":{"code":200,"content":assignment},"submission":{"code":200,"content":submission}}),
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        foundation::http::{HttpMethod, HttpResponse},
        test_support::MockTransport,
    };
    use serde_json::{json, Value};

    fn content(name: &str) -> Value {
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../../../fixtures/homework")
            .join(name);
        let fixture: Value =
            serde_json::from_str(&std::fs::read_to_string(path).expect("fixture")).expect("json");
        fixture["input"]["body"].clone()
    }

    fn auth() -> SpocAuth {
        SpocAuth {
            token: "fixture-token".into(),
            role: "01".into(),
        }
    }

    #[test]
    fn per_course_membership_preserves_students_unknown_and_missing_ids() {
        let mut page = content("spoc-page-v1.json");
        page["list"] = json!([
            {"zyid":"student","zymc":"学生作业","sskcid":"student-course","kcmc":"合成课程"},
            {"zyid":"assistant","zymc":"助教作业","sskcid":"assistant-course","kcmc":"另一合成课程"},
            {"zyid":"unknown","zymc":"未知课程作业","sskcid":"unknown-course"},
            {"zyid":"missing","zymc":"缺少课程归属"}
        ]);
        let mut items = homework::parse_page(page).unwrap().items;
        let students = ["student-course".to_owned()].into();
        let assistants = ["student-course".to_owned(), "assistant-course".to_owned()].into();
        apply_course_roles(&mut items, &students, &assistants);
        assert_eq!(items[0].course_role.as_deref(), Some("student"));
        assert_eq!(items[1].course_role.as_deref(), Some("assistant"));
        assert_eq!(items[2].course_role, None);
        assert_eq!(items[3].course_role, None);

        // Authoritative role already assigned from `/jxkj/queryKclb` `juese`
        // must never be overwritten by fallback membership lists.
        items[1].course_role = Some("assistant".into());
        let all_students = ["student-course".to_owned(), "assistant-course".to_owned()].into();
        apply_course_roles(&mut items, &all_students, &BTreeSet::new());
        assert_eq!(items[1].course_role.as_deref(), Some("assistant"));
    }

    #[tokio::test]
    async fn course_membership_paginates_and_rejects_ambiguous_shapes() {
        let transport = MockTransport::with_responses(vec![
            HttpResponse::new(
                200,
                "page-one",
                json!({"code":200,"content":{
                    "list":[{"kcid":"student-one"}], "hasNextPage":true
                }})
                .to_string(),
            ),
            HttpResponse::new(
                200,
                "page-two",
                json!({"code":200,"content":{
                    "list":[{"kcid":"student-two"}], "hasNextPage":false
                }})
                .to_string(),
            ),
            HttpResponse::new(
                200,
                "changed",
                json!({"code":200,"content":{
                    "list":[{"unexpected":"course-id"}]
                }})
                .to_string(),
            ),
        ]);
        let session = Session::new(transport.clone());
        let ids = course_ids(&session, &auth(), "/kc/queryXskcListPage")
            .await
            .unwrap();
        assert_eq!(ids.len(), 2);
        assert!(transport.requests()[1]
            .url
            .ends_with("pageSize=100&pageNum=2"));
        assert_eq!(
            course_ids(&session, &auth(), "/kc/queryZjkcListPage")
                .await
                .unwrap_err()
                .code,
            ErrorCode::ChangedResponse
        );
    }

    #[tokio::test]
    async fn posts_encrypted_page_with_token_headers() {
        let envelope = json!({"code": 200, "content": content("spoc-page-v1.json")});
        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            200,
            format!("{SPOC_BASE}/inco/ht/queryListByPage"),
            envelope.to_string(),
        )]);
        let session = Session::new(transport);
        let page = load_page(&session, &auth(), "2025-20262", 1)
            .await
            .expect("page");
        assert_eq!(page.items.len(), 2);

        let requests = session.transport().requests();
        let request = &requests[0];
        assert_eq!(request.method, HttpMethod::Post);
        assert_eq!(request.header_value("Token"), Some("Inco-fixture-token"));
        assert_eq!(request.header_value("RoleCode"), Some("01"));
        let body: Value =
            serde_json::from_str(request.body.as_deref().expect("body")).expect("json body");
        assert_eq!(
            body["param"],
            "hkJ9jAFVEMFUgJEjbOLv4eRZqXHIsmF+WbYaG1ipT1L1N+BbxRXtBj6Gcjri4Mo+y6q22/FkNm/isiC2+B+/hNejBx2cQJfNp9zoxorVJBa86sID0ROtPQ/2V07JCmVC3qsgIWBokL7EYyiPfilw+0ryJ6e61jRnLn90sQFosew="
        );
    }

    #[tokio::test]
    async fn unauthorized_envelope_demands_module_authentication() {
        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            200,
            format!("{SPOC_BASE}/inco/ht/queryListByPage"),
            r#"{"code":401,"content":null}"#,
        )]);
        assert_eq!(
            load_page(&Session::new(transport), &auth(), "2025-20262", 1)
                .await
                .expect_err("auth")
                .code,
            ErrorCode::ModuleAuthRequired
        );
    }

    #[tokio::test]
    async fn a_cas_login_page_is_still_a_global_session_expiry() {
        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            200,
            "https://sso.buaa.edu.cn/login",
            r#"<html><input name="execution" value="token"></html>"#,
        )]);
        assert_eq!(
            load_page(&Session::new(transport), &auth(), "2025-20262", 1)
                .await
                .expect_err("auth")
                .code,
            ErrorCode::SessionExpired
        );
    }

    #[tokio::test]
    async fn a_spoc_login_page_demands_module_authentication() {
        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            200,
            format!("{SPOC_BASE}/inco/ht/queryListByPage"),
            "<html><body>请先登录 SPOC</body></html>",
        )]);
        assert_eq!(
            load_page(&Session::new(transport), &auth(), "2025-20262", 1)
                .await
                .expect_err("auth")
                .code,
            ErrorCode::ModuleAuthRequired
        );
    }

    #[tokio::test]
    async fn page_response_structure_change_is_reported() {
        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            200,
            format!("{SPOC_BASE}/inco/ht/queryListByPage"),
            r#"{"code":200,"content":{"pageNum":1,"list":[{"zyid":"a"}]}}"#,
        )]);
        assert_eq!(
            load_page(&Session::new(transport), &auth(), "2025-20262", 1)
                .await
                .expect_err("changed")
                .code,
            ErrorCode::ChangedResponse
        );
    }

    #[tokio::test]
    async fn detail_ids_are_encoded_once_and_valid_absent_body_is_not_a_protocol_error() {
        let envelope = |content: Value| json!({"code": 200, "content": content}).to_string();
        let transport = MockTransport::with_responses(vec![
            HttpResponse::new(200, "https://spoc.buaa.edu.cn/spocnew/", "spa"),
            HttpResponse::new(
                404,
                "https://spoc.buaa.edu.cn/spocnew/cas?token=fixture",
                "callback",
            ),
            HttpResponse::new(200, "role", envelope(json!({"rolecode": "01"}))),
            HttpResponse::new(
                200,
                "detail",
                envelope(
                    json!({"id": "synthetic", "zymc": "合成作业", "zykssj": "2026-10-01 08:00:00", "zyjzsj": "2026-10-08 23:59:00", "zyfs": "100"}),
                ),
            ),
            HttpResponse::new(
                200,
                "submission",
                envelope(json!({"tjzt": "1", "tjsj": "2026-10-02 09:00:00"})),
            ),
        ]);
        let detail = load_detail(&Session::new(transport.clone()), "synthetic+a/b%2F")
            .await
            .expect("metadata with optional absent body");
        assert!(detail.content.is_none());
        assert_eq!(detail.due_at.as_deref(), Some("2026-10-08 23:59:00"));
        assert_eq!(detail.score.as_deref(), Some("100"));
        assert_eq!(detail.status, homework::HomeworkStatus::Submitted);
        assert!(detail.submitted_at.is_some());
        let requests = transport.requests();
        for (index, key) in [(3, "id"), (4, "kczyid")] {
            let url = url::Url::parse(&requests[index].url).expect("detail url");
            assert_eq!(
                url.query_pairs().collect::<Vec<_>>(),
                [(key.into(), "synthetic+a/b%2F".into())]
            );
            assert!(requests[index].url.ends_with("synthetic%2Ba%2Fb%252F"));
        }
    }
}
