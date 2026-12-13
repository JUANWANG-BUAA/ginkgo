//! Production HTTP transport. Redirects stay manual so the authentication
//! chain can inspect every hop; cookies are injected by `auth::session`.
use crate::foundation::http::{
    HttpMethod, HttpRequest, HttpResponse, HttpTransport, TransportError,
};
use reqwest::{redirect::Policy, Client, Method};
use std::{collections::BTreeMap, future::Future, time::Duration};
use tokio::runtime::{Builder, Runtime};

// Captured from pinned UBAA's original factory + Android's OkHttp on JVM.
// Modules with a documented browser UA (e.g. library) override this value.
const USER_AGENT: &str = "ktor-client";

/// Both public library hosts answer with an **incomplete chain**: they send only
/// `CN=*.lib.buaa.edu.cn` and omit the issuing intermediate, which macOS and
/// browsers repair through AIA but a strict rustls client cannot (API §6.1).
///
/// The documented GlobalSign intermediate is therefore added **only to these
/// hosts' own client**. No other origin is verified against it, the built-in
/// trust store is untouched, and deleting this constant plus the certificate
/// asset reverts the behaviour completely.
const INCOMPLETE_CHAIN_HOSTS: [&str; 2] = ["space.lib.buaa.edu.cn", "lib.buaa.edu.cn"];
const INCOMPLETE_CHAIN_INTERMEDIATE: &[u8] =
    include_bytes!("../../../../certs/globalsign_gcc_r3_dv_tls_ca_2020.pem");

fn requires_incomplete_chain_anchor(url: &str) -> bool {
    url::Url::parse(url)
        .ok()
        .and_then(|parsed| parsed.host_str().map(str::to_owned))
        .is_some_and(|host| {
            INCOMPLETE_CHAIN_HOSTS
                .iter()
                .any(|candidate| host.eq_ignore_ascii_case(candidate))
        })
}

fn builder() -> reqwest::ClientBuilder {
    let mut defaults = reqwest::header::HeaderMap::new();
    defaults.insert(
        reqwest::header::CONNECTION,
        reqwest::header::HeaderValue::from_static("Keep-Alive"),
    );
    Client::builder()
        .default_headers(defaults)
        .redirect(Policy::none())
        // Bound unreachable DNS/TCP/TLS before a safe read can route-fallback.
        .connect_timeout(Duration::from_secs(10))
        .timeout(Duration::from_secs(30))
        .read_timeout(Duration::from_secs(30))
        .tcp_keepalive(Duration::from_secs(20))
        .pool_idle_timeout(Duration::from_secs(30))
        // Android OkHttp adds gzip negotiation at engine level, even though
        // the shared Ktor factory has no ContentEncoding plugin. CIO differs.
        .gzip(true)
        // Authentication and writes remain a single transport submission.
        .retry(reqwest::retry::never())
        .user_agent(USER_AGENT)
}

pub struct ReqwestTransport {
    client: Client,
    /// Only used for [`INCOMPLETE_CHAIN_HOSTS`]; every other host uses `client`.
    scoped_client: Option<Client>,
    runtime: Option<Runtime>,
}

impl Drop for ReqwestTransport {
    fn drop(&mut self) {
        if let Some(runtime) = self.runtime.take() {
            runtime.shutdown_background();
        }
    }
}

impl ReqwestTransport {
    pub fn new() -> Result<Self, TransportError> {
        let client = builder().build().map_err(|_| TransportError::Unavailable)?;
        let anchor = reqwest::Certificate::from_pem(INCOMPLETE_CHAIN_INTERMEDIATE)
            .map_err(|_| TransportError::Unavailable)?;
        let scoped_client = Some(
            builder()
                .add_root_certificate(anchor)
                .build()
                .map_err(|_| TransportError::Unavailable)?,
        );
        let runtime = Builder::new_multi_thread()
            .worker_threads(2)
            .enable_all()
            .build()
            .map_err(|_| TransportError::Unavailable)?;
        Ok(Self {
            client,
            scoped_client,
            runtime: Some(runtime),
        })
    }

    /// Extra trust never leaks: an unrelated host always gets the default client.
    fn client_for(&self, url: &str) -> Client {
        let is_scoped = requires_incomplete_chain_anchor(url);
        match (is_scoped, self.scoped_client.as_ref()) {
            (true, Some(scoped)) => scoped.clone(),
            _ => self.client.clone(),
        }
    }
}

impl HttpTransport for ReqwestTransport {
    fn send(
        &self,
        request: HttpRequest,
    ) -> impl Future<Output = Result<HttpResponse, TransportError>> + Send {
        let client = self.client_for(&request.url);
        let handle = self
            .runtime
            .as_ref()
            .expect("ReqwestTransport runtime exists until drop")
            .handle()
            .clone();
        async move {
            let task = handle.spawn(execute(client, request));
            // Dropping a timed-out read must also stop its HTTP task, otherwise
            // repeated refreshes accumulate orphan work on the private runtime.
            let _abort = AbortOnDrop(task.abort_handle());
            task.await.map_err(|_| TransportError::Unavailable)?
        }
    }
}

struct AbortOnDrop(tokio::task::AbortHandle);
impl Drop for AbortOnDrop {
    fn drop(&mut self) {
        self.0.abort();
    }
}

#[cfg(test)]
mod lifecycle_tests;

/// A failure before any response arrived is a network-path problem, not a
/// school outage: DNS, TCP connect, TLS handshake or a GET request deadline.
/// For POST requests, a timeout after connection establishment (header wait)
/// means the body may already have been received by the server and must be
/// surfaced as `Unavailable` (uncertain), never `Unreachable`.
fn classify(method: HttpMethod, error: &reqwest::Error) -> TransportError {
    if error.is_connect() {
        return TransportError::Unreachable;
    }
    if error.is_timeout() {
        return match method {
            HttpMethod::Get => TransportError::Unreachable,
            HttpMethod::Post => TransportError::Unavailable,
        };
    }
    TransportError::Unavailable
}

async fn execute(client: Client, request: HttpRequest) -> Result<HttpResponse, TransportError> {
    let request_method = request.method;
    let method = match request_method {
        HttpMethod::Get => Method::GET,
        HttpMethod::Post => Method::POST,
    };
    if request.body.is_some() && request.binary_body.is_some() {
        return Err(TransportError::Unavailable);
    }
    let mut header_map = reqwest::header::HeaderMap::new();
    for (name, value) in &request.headers {
        let header_name = reqwest::header::HeaderName::from_bytes(name.as_bytes())
            .map_err(|_| TransportError::Unavailable)?;
        let header_value = reqwest::header::HeaderValue::from_str(value)
            .map_err(|_| TransportError::Unavailable)?;
        // `HeaderMap::insert` deduplicates case-insensitively so mixed-case keys
        // in `HttpRequest::headers` never append duplicate wire headers.
        header_map.insert(header_name, header_value);
    }
    let mut builder = client.request(method, &request.url).headers(header_map);
    if let Some(body) = request.body {
        builder = builder.body(body);
    }
    if let Some(body) = request.binary_body {
        builder = builder.body(body);
    }
    let mut response = builder
        .send()
        .await
        .map_err(|error| classify(request_method, &error))?;
    let status = response.status().as_u16();
    let final_url = response.url().to_string();
    let mut headers = BTreeMap::new();
    let mut set_cookies = Vec::new();
    for (name, value) in response.headers() {
        let name = name.as_str().to_ascii_lowercase();
        let Some(value) = decode_header_value(value) else {
            continue;
        };
        if name == "set-cookie" {
            set_cookies.push(value);
        } else {
            headers.insert(name, value);
        }
    }
    let limit = request.response_limit.unwrap_or(16 * 1024 * 1024);
    if response.content_length().is_some_and(|n| n > limit as u64) {
        return Err(TransportError::Unavailable);
    }
    let mut body = Vec::new();
    while let Some(chunk) = response
        .chunk()
        .await
        .map_err(|_| TransportError::Unavailable)?
    {
        if body.len().saturating_add(chunk.len()) > limit {
            return Err(TransportError::Unavailable);
        }
        body.extend_from_slice(&chunk);
    }
    Ok(HttpResponse {
        status,
        final_url,
        headers,
        set_cookies,
        body: if request.binary_response {
            String::new()
        } else {
            String::from_utf8_lossy(&body).into_owned()
        },
        bytes: request.binary_response.then_some(body),
    })
}

fn decode_header_value(value: &reqwest::header::HeaderValue) -> Option<String> {
    if let Ok(text) = value.to_str() {
        return Some(text.to_string());
    }
    let bytes = value.as_bytes();
    if bytes
        .iter()
        .any(|&byte| (byte < 0x20 && byte != b'\t') || byte == 0x7f)
    {
        return None;
    }
    if let Ok(text) = std::str::from_utf8(bytes) {
        return Some(text.to_string());
    }
    // RFC 7230 obs-text / legacy campus server headers (e.g. non-UTF-8
    // Content-Disposition filenames): preserve bytes losslessly as Latin-1
    // instead of silently dropping the header.
    Some(bytes.iter().map(|&byte| byte as char).collect())
}

#[cfg(test)]
mod homework_file_transport_tests {
    use super::*;
    use std::{
        io::{Read, Write},
        net::TcpListener,
    };
    #[test]
    fn homework_file_socket_upload_and_download_preserve_bytes() {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = listener.local_addr().unwrap();
        let server = std::thread::spawn(move || {
            let (mut socket, _) = listener.accept().unwrap();
            socket
                .set_read_timeout(Some(Duration::from_secs(5)))
                .unwrap();
            let mut input = Vec::new();
            let mut buffer = [0u8; 4096];
            loop {
                let n = socket.read(&mut buffer).unwrap();
                if n == 0 {
                    break;
                }
                input.extend_from_slice(&buffer[..n]);
                if let Some(end) = input.windows(4).position(|w| w == b"\r\n\r\n") {
                    let header = String::from_utf8_lossy(&input[..end]);
                    let length: usize = header
                        .lines()
                        .find_map(|line| {
                            line.to_ascii_lowercase()
                                .strip_prefix("content-length:")
                                .map(|s| s.trim().parse().unwrap())
                        })
                        .unwrap();
                    if input.len() >= end + 4 + length {
                        break;
                    }
                }
            }
            socket.write_all(b"HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\nContent-Length: 4\r\nConnection: close\r\n\r\n\x00\xff\r\n").unwrap();
            input
        });
        let transport = ReqwestTransport::new().unwrap();
        let runtime = tokio::runtime::Runtime::new().unwrap();
        let mut request = HttpRequest::new(HttpMethod::Post, format!("http://{address}/upload"));
        request.binary_body = Some(vec![0, 255, 13, 10]);
        request.binary_response = true;
        request.response_limit = Some(4);
        let response = runtime.block_on(transport.send(request)).unwrap();
        assert_eq!(response.bytes, Some(vec![0, 255, 13, 10]));
        assert!(response.body.is_empty());
        let observed = server.join().unwrap();
        assert!(observed.ends_with(&[0, 255, 13, 10]));
    }
}

#[cfg(test)]
mod incomplete_chain_tests {
    #[test]
    fn only_the_two_library_hosts_use_the_scoped_intermediate() {
        for url in [
            "https://space.lib.buaa.edu.cn/mspace/reader/lendList",
            "https://lib.buaa.edu.cn/engine2/buaa/more/1082575",
        ] {
            assert!(super::requires_incomplete_chain_anchor(url), "{url}");
        }
        for url in [
            "https://sso.buaa.edu.cn/login",
            "https://lib.buaa.edu.cn.evil.example/",
            "https://space.lib.buaa.edu.cn.evil.example/",
        ] {
            assert!(!super::requires_incomplete_chain_anchor(url), "{url}");
        }
        let transport = super::ReqwestTransport::new().expect("transport with scoped client");
        assert!(
            transport.scoped_client.is_some(),
            "incomplete-chain anchor client must always be initialized"
        );
    }
}
