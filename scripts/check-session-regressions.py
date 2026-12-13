#!/usr/bin/env python3
"""Offline mutation checks for known session regressions, in a temporary copy.

Never edits the working tree. A killed mutant must compile and fail a test;
compiler errors, missing tests and unavailable dependencies are NOT passes.
"""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CRATE = "crates/ginkgo_upstream/src/"
MUTATIONS = [
    ("reject-bykc-plaintext-envelope", "adapters/bykc_http.rs",
     "if envelope.is_object() {", "if false && envelope.is_object() {",
     "accepts_reference_plaintext_envelopes"),
    ("drop-redirect-negotiation", "auth/session.rs",
     "current.headers.extend(negotiation);", "drop(negotiation);",
     "session_protocol_redirect_keeps_negotiation"),
    ("omit-auth-default-accept", "auth/session.rs",
     'if request.header_value("Accept").is_none() {',
     'if false && request.header_value("Accept").is_none() {', "session_protocol"),
    ("omit-auth-form-charset", "auth/mod.rs",
     '"application/x-www-form-urlencoded; charset=UTF-8"',
     '"application/x-www-form-urlencoded"', "session_protocol"),
    ("skip-service-ticket", "auth/login.rs",
     "let target = redirect::resolve_navigation_get(location, &current_url)?;",
     'let target = redirect::resolve_navigation_get(location, &current_url)?; if !target.starts_with("https://sso.buaa.edu.cn/") { return Ok(()); }',
     "session_protocol"),
    ("fake-uc-identity", "auth/mod.rs", "let user = validate_session(session).await?;",
     'let user = UserProfile { school_id: credentials.username.trim().into(), name: "invented".into() };',
     "session_protocol"),
    ("unpin-authenticated-route", "auth/session.rs", "*route = RouteMode::Direct;",
     "*route = RouteMode::Automatic;", "session_protocol"),
    ("persist-preference-as-route", "services/session_service.rs",
     """    let mut record = PersistedSession::new(
        user.account.clone(),
        user.profile.name.clone(),
        active_route,
        cookies,
    );""",
     """    let mut record = PersistedSession::new(
        user.account.clone(),
        user.profile.name.clone(),
        RouteMode::Automatic,
        cookies,
    );""",
     "session_protocol"),
    ("lose-captcha-route", "services/session_service/session_source.rs",
     "self.session.set_route(page.route);", "self.session.set_route(self.preference().into());",
     "session_protocol"),
    ("password-before-uc-proof", "services/session_service.rs",
     "auth::validate_session(&self.session).await",
     "Err::<UserProfile, AppError>(AppError::session_expired())", "session_protocol"),
    ("drop-valued-form-input", "auth/cas.rs",
     'input_type == "hidden" || !value.trim().is_empty()', 'input_type == "hidden"',
     "ubaa_cas_oracle"),
    ("omit-ktor-json-accept", "adapters/schedule_http.rs",
     '"application/json, text/javascript, */*; q=0.01, application/json"',
     '"application/json, text/javascript, */*; q=0.01"', "reference_business_wire_capture"),
    ("normalize-empty-webvpn-path", "foundation/webvpn.rs",
     'format!("https://{GATEWAY_HOST}/{protocol}/{encoded_host}{path}")',
     'format!("https://{GATEWAY_HOST}/{protocol}/{encoded_host}{}", url.path())', "reference_business_wire_capture"),
    ("optional-password-blocks-cookie-restore", "services/session_service/session_source.rs",
     """                            // Cookie authentication already succeeded. The
                            // optional password entry cannot invalidate it.
                            let remembered = self.is_account_remembered(&account).await;""",
     """                            // Cookie authentication already succeeded. The
                            // optional password entry cannot invalidate it.
                            let vault = Arc::clone(&self.vault);
                            let lookup = account.clone();
                            let remembered = tokio::task::spawn_blocking(move || vault.load(&lookup))
                                .await
                                .map_err(|_| AppError::credential_store())??
                                .is_some();""",
     "session_protocol_valid_cookies_do_not_depend_on_optional_password_storage"),
    ("accept-unverified-gateway-identity", "auth/session/automatic_route.rs",
     ".and_then(uc::validate_response)",
     '.and_then(|_| Ok(UserProfile { school_id: "sy2501001".into(), name: "invented".into() }))',
     "session_protocol_automatic_route_failure"),
    ("replay-old-module-credentials-after-route-change", "auth/session/automatic_route.rs",
     "if has_module_credentials(&request) {", "if false && has_module_credentials(&request) {",
     "session_protocol_automatic_route_rebuilds_checkin_at_every_read_stage"),
    ("caller-cookie-case-leak", "auth/session.rs",
     '.retain(|name, _| !name.eq_ignore_ascii_case("cookie"));', '.retain(|name, _| name != "Cookie");',
     "session_protocol_cookie_headers_are_owned_case_insensitively"),
    ("request-time-cookie-expiry", "auth/session.rs",
     "jar.store(&request_url, header, received_at);", "jar.store(&request_url, header, now);",
     "network:actual_cookie_max_age_starts_at_response_arrival"),
    ("foreign-domain-cookie-return", "foundation/cookie.rs",
     """                    } else if !candidate.is_empty() {
                        // An invalid or public-suffix Domain rejects the cookie.
                        // Treating it as host-only sends a foreign cookie back to origin.
                        return;
                    }""",
     "                    }", "network:transport_loopback_reference_capture"),
    ("default-user-agent-drift", "adapters/reqwest_transport.rs",
     'const USER_AGENT: &str = "ktor-client";', 'const USER_AGENT: &str = "synthetic-regression";',
     "network:transport_loopback_reference_capture"),
    ("implicit-compression-drift", "adapters/reqwest_transport.rs",
     ".gzip(true)", ".gzip(false)", "network:transport_loopback_reference_capture"),
    ("orphan-http-task-after-cancel", "adapters/reqwest_transport.rs",
     "self.0.abort();", "let _ = &self.0;",
     "network:actual_request_deadline_and_future_cancellation_close_the_socket"),
    ("auth-redirect-host-allowlist", "auth/redirect.rs",
     "if !is_allowed_redirect_host(&target, None) {",
     "if false && !is_allowed_redirect_host(&target, None) {",
     "auth_login_and_uc_activation_reject_untrusted_external_https_redirects"),
    ("restore-drains-pending-purge", "services/session_service/session_source.rs",
     """        // Complete any pending sign-out credential purge before reading vault
        // state so a lagging logout purge can never race and resurrect a user.
        if self.pending_purge.lock().is_some() {
            self.purge_credentials().await;
        }""",
     """        // Complete any pending sign-out credential purge before reading vault
        // state so a lagging logout purge can never race and resurrect a user.
        if false && self.pending_purge.lock().is_some() {
            self.purge_credentials().await;
        }""",
     "restore_and_saved_credential_drain_pending_purge_and_cancellation_preserves_purge"),
    ("silent-login-clears-cookies-after-sign-out", "services/session_service.rs",
     """                if let Some(signed_out) = stale_signed_out {
                    if signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }""",
     """                if let Some(signed_out) = stale_signed_out {
                    if false && signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }""",
     "concurrent_sign_out_during_in_flight_sign_in_and_silent_login_never_resurrects_or_leaks"),
    ("sign-in-generation-check-after-vault", "services/session_service/session_source.rs",
     """                    let stale_after_vault = {
                        let identity = self.identity.lock();
                        (identity.generation != generation)
                            .then_some(identity.authenticated.is_none())
                    };""",
     """                    let stale_after_vault: Option<bool> = None;""",
     "concurrent_sign_out_during_in_flight_sign_in_and_silent_login_never_resurrects_or_leaks"),
    ("fresh-sign-in-clears-stale-cookies", "services/session_service/session_source.rs",
     """                // Discard any stale unauthenticated cookies left behind by a
                // failed cold restore before fetching a fresh CAS login page.
                self.session.clear_cookies();""",
     """                // Discard any stale unauthenticated cookies left behind by a
                // failed cold restore before fetching a fresh CAS login page.""",
     "failed_cold_restore_does_not_pollute_subsequent_sign_in_with_stale_cookies"),
    ("restore-propagates-vault-errors", "services/session_service/session_source.rs",
     """        let accounts = {
            let _vault_gate = self.credential_vault_gate.lock().await;
            let vault = Arc::clone(&self.vault);
            tokio::task::spawn_blocking(move || vault.accounts())
                .await
                .map_err(|_| AppError::credential_store())??
        };""",
     """        let accounts = {
            let _vault_gate = self.credential_vault_gate.lock().await;
            let vault = Arc::clone(&self.vault);
            tokio::task::spawn_blocking(move || vault.accounts())
                .await
                .ok()
                .and_then(Result::ok)
                .unwrap_or_default()
        };""",
     "restore_propagates_password_vault_errors_instead_of_silently_signing_out"),
    ("webvpn-gateway-relative-login", "auth/session.rs",
     "if is_gateway(&raw_final_url) && is_gateway_owned_relative_location(&location) {",
     "if false && is_gateway(&raw_final_url) && is_gateway_owned_relative_location(&location) {",
     "webvpn_proxied_relative_login_redirect_is_classified_as_session_expired"),
    ("automatic-fallback-unhealthy-gateway-no-pin", "auth/session.rs",
     """        if matches!(
            &fallback,
            Ok(resp)
                if resp.status != 483
                    && !(500..600).contains(&resp.status)
                    && !cas::is_access_policy_denied(&resp.body)
        ) {
            self.activate_automatic_webvpn_fallback();
        }""",
     """        if fallback.is_ok() {
            self.activate_automatic_webvpn_fallback();
        }""",
     "automatic_fallback_does_not_pin_webvpn_when_gateway_answers_503_or_483"),
    ("wrong-gateway-captcha-no-lockout", "services/session_service.rs",
     """        *self.gateway_login_failure.lock() = result
            .as_ref()
            .err()
            .filter(|error| error.code != ErrorCode::CaptchaRequired)
            .map(|error| (Instant::now(), error.clone()));""",
     """        *self.gateway_login_failure.lock() = result
            .as_ref()
            .err()
            .map(|error| (Instant::now(), error.clone()));""",
     "wrong_gateway_captcha_answer_allows_immediate_retry_without_60s_lockout"),
    ("cookie-ipv4-suffix-guard", "foundation/cookie_domain.rs",
     """    if is_ip_literal(host) || is_ip_literal(domain) {
        return false;
    }""",
     """    if false && (is_ip_literal(host) || is_ip_literal(domain)) {
        return false;
    }""",
     "ipv4_suffix_domain_dot_only_domain_and_persisted_public_suffix_are_rejected"),
    ("post-header-timeout-unavailable", "adapters/reqwest_transport.rs",
     """    if error.is_timeout() {
        return match method {
            HttpMethod::Get => TransportError::Unreachable,
            HttpMethod::Post => TransportError::Unavailable,
        };
    }""",
     """    if error.is_timeout() {
        let _ = method;
        return TransportError::Unreachable;
    }""",
     "network:post_header_wait_timeout_is_unavailable_not_unreachable"),
    ("restore-generation-check-before-commit", "services/session_service/session_source.rs",
     """    fn abort_if_restore_generation_changed(&self, expected: u64) -> Result<(), AppError> {
        let stale_signed_out = {
            let identity = self.identity.lock();
            (identity.generation != expected).then_some(identity.authenticated.is_none())
        };""",
     """    fn abort_if_restore_generation_changed(&self, expected: u64) -> Result<(), AppError> {
        let _ = expected;
        let stale_signed_out: Option<bool> = None;""",
     "concurrent_sign_out_during_restore_never_resurrects_or_plants_pending_login"),
]


def run(workspace, selection):
    env = dict(os.environ, CARGO_NET_OFFLINE="true", CARGO_TARGET_DIR=str(ROOT / "rust/target"))
    command = ["cargo", "test", "--offline", "--locked", "-p", "ginkgo_upstream"]
    if selection.startswith("network:"):
        selection = selection.removeprefix("network:")
        command += ["--features", "network"]
        command += ["--test", "transport_loopback"] if selection == "transport_loopback_reference_capture" else ["--lib"]
    else:
        command += ["--no-default-features", "--lib"]
    result = subprocess.run(command + [selection],
                            cwd=workspace, env=env, text=True, capture_output=True, timeout=180)
    return result, result.stdout + result.stderr


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()
    results = []
    with tempfile.TemporaryDirectory(prefix="ginkgo-session-mutants-") as temporary:
        scratch = Path(temporary)
        shutil.copytree(ROOT / "rust", scratch / "rust", ignore=shutil.ignore_patterns("target"))
        shutil.copytree(ROOT / "fixtures", scratch / "fixtures")
        for selection in [
            "session_protocol",
            "ubaa_cas_oracle",
            "reference_business_wire_capture",
            "accepts_reference_plaintext_envelopes",
            "auth::tests",
            "foundation::cookie",
            "services::tests::session",
            "services::session_service::gateway",
            "network:transport_loopback_reference_capture",
            "network:lifecycle_tests",
        ]:
            result, output = run(scratch / "rust", selection)
            if result.returncode or not re.search(r"test result: ok\. [1-9]\d* passed", output):
                raise SystemExit(f"Baseline {selection} failed; no mutation result claimed\n{output}")
        print("Temporary-copy baseline passed", flush=True)
        for name, filename, old, new, selection in MUTATIONS:
            path = scratch / "rust" / CRATE / filename
            original = path.read_text()
            if original.count(old) != 1:
                raise SystemExit(f"Mutation anchor changed: {name}; review before updating")
            try:
                path.write_text(original.replace(old, new))
                result, output = run(scratch / "rust", selection)
            finally:
                path.write_text(original)
            detected = result.returncode != 0 and "test result: FAILED" in output
            failures = re.findall(r"^test (\S+) \.\.\. FAILED$", output, re.MULTILINE)
            results.append({"mutation": name, "detected_by_test": detected, "failures": failures})
            print(f"{name}: {'caught by test' if detected else 'FAILED TO DETECT'}", flush=True)
            if not detected:
                raise SystemExit(output)
    if args.report:
        args.report.write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n")
    print(f"{len(results)}/{len(results)} compiling regressions detected; working sources unchanged")


if __name__ == "__main__":
    main()
