//! BYKC read-only catalog, API.md §7.3 / EDUCATION-DATA-MAP §2.
use crate::{
    auth::session::Session,
    codecs::bykc::{self, Catalog, ChosenCourses, LearningStatistics},
    foundation::http::{HttpRequest, HttpTransport},
    AppError, ErrorCode,
};
use aes::{
    cipher::{BlockDecrypt, BlockEncrypt, KeyInit},
    Aes128,
};
use base64::{engine::general_purpose::STANDARD, Engine};
use rand::{rngs::OsRng, Rng};
use rsa::{pkcs8::DecodePublicKey, Pkcs1v15Encrypt, RsaPublicKey};
use serde_json::{json, Value};
use sha1::{Digest, Sha1};
use std::sync::LazyLock;
const BASE: &str = "https://bykc.buaa.edu.cn/sscv";
// Same public key as BykcCrypto in BykcClient.swift. Public protocol data.
const PUBLIC_KEY: &str = "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDlHMQ3B5GsWnCe7Nlo1YiG/YmHdlOiKOST5aRm4iaqYSvhvWmwcigoyWTM+8bv2+sf6nQBRDWTY4KmNV7DBk1eDnTIQo6ENA31k5/tYCLEXgjPbEjCK9spiyB62fCT6cqOhbamJB0lcDJRO6Vo1m3dy+fD0jbxfDVBBNtyltIsDQIDAQAB";

static BYKC_PUBLIC_KEY: LazyLock<RsaPublicKey> = LazyLock::new(|| {
    let der = STANDARD.decode(PUBLIC_KEY).expect("constant BYKC DER");
    RsaPublicKey::from_public_key_der(&der).expect("constant BYKC RSA public key")
});

async fn request<T: HttpTransport>(
    session: &Session<T>,
    token: &str,
    api: &str,
    payload: Value,
) -> Result<Value, AppError> {
    let plain = serde_json::to_vec(&payload).map_err(|_| AppError::invalid())?;
    let alphabet = b"ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678";
    let mut key = [0u8; 16];
    for item in &mut key {
        *item = alphabet[OsRng.gen_range(0..alphabet.len())];
    }
    let cipher = Aes128::new((&key).into());
    let mut encrypted = plain.clone();
    let padding = 16 - encrypted.len() % 16;
    encrypted.extend(std::iter::repeat_n(padding as u8, padding));
    for block in encrypted.chunks_mut(16) {
        cipher.encrypt_block(aes::Block::from_mut_slice(block));
    }
    let public = &*BYKC_PUBLIC_KEY;
    let digest = format!("{:x}", Sha1::digest(&plain));
    let ak = STANDARD.encode(
        public
            .encrypt(&mut OsRng, Pkcs1v15Encrypt, &key)
            .map_err(|_| AppError::changed())?,
    );
    let sk = STANDARD.encode(
        public
            .encrypt(&mut OsRng, Pkcs1v15Encrypt, digest.as_bytes())
            .map_err(|_| AppError::changed())?,
    );
    let ts = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map_err(|_| AppError::changed())?
        .as_millis()
        .to_string();
    let response = session
        .send_with_fallback(
            HttpRequest::post_form(format!("{BASE}/{api}"), STANDARD.encode(encrypted))
                .header("Content-Type", "application/json; charset=UTF-8")
                .header("Accept", "application/json")
                .header("Referer", "https://bykc.buaa.edu.cn/system/course-select")
                .header("Origin", "https://bykc.buaa.edu.cn")
                .header("auth_token", token)
                .header("authtoken", token)
                .header("ak", &ak)
                .header("sk", &sk)
                .header("ts", &ts),
        )
        .await?;
    if matches!(response.status, 401 | 403)
        || crate::auth::cas::is_login_redirect(&response.final_url, &response.body)
    {
        return Err(AppError::session_expired());
    }
    if response.status != 200 {
        return Err(AppError::unavailable());
    }
    let text = serde_json::from_str::<String>(&response.body)
        .unwrap_or_else(|_| response.body.trim().to_owned());
    #[allow(clippy::collapsible_if)] // Preserves session-regression mutation anchor.
    if let Ok(envelope) = serde_json::from_str::<Value>(&text) {
        if envelope.is_object() {
            return decode_envelope(&envelope);
        }
    }
    let mut decrypted = STANDARD.decode(text).map_err(|_| AppError::changed())?;
    if decrypted.is_empty() || decrypted.len() % 16 != 0 {
        return Err(AppError::changed());
    }
    for block in decrypted.chunks_mut(16) {
        cipher.decrypt_block(aes::Block::from_mut_slice(block));
    }
    let pad = usize::from(*decrypted.last().ok_or_else(AppError::changed)?);
    if !(1..=16).contains(&pad)
        || !decrypted[decrypted.len() - pad..]
            .iter()
            .all(|b| usize::from(*b) == pad)
    {
        return Err(AppError::changed());
    }
    decrypted.truncate(decrypted.len() - pad);
    let envelope: Value = serde_json::from_slice(&decrypted).map_err(|_| AppError::changed())?;
    decode_envelope(&envelope)
}

pub fn decode_envelope(envelope: &Value) -> Result<Value, AppError> {
    let status = envelope["status"]
        .as_str()
        .map(str::to_owned)
        .or_else(|| envelope["status"].as_i64().map(|v| v.to_string()))
        .ok_or_else(AppError::changed)?;
    if status != "0" {
        return Err(AppError::new(ErrorCode::BusinessRejected));
    }
    envelope
        .get("data")
        .filter(|v| v.is_object())
        .cloned()
        .ok_or_else(AppError::changed)
}

async fn login_token<T: HttpTransport>(session: &Session<T>) -> Result<String, AppError> {
    let response = session
        .send_following_redirects(HttpRequest::get(format!("{BASE}/cas/login")))
        .await?;
    if matches!(response.status, 401 | 403)
        || crate::auth::cas::is_login_redirect(&response.final_url, &response.body)
    {
        return Err(AppError::session_expired());
    }
    if response.status != 200 {
        return Err(AppError::unavailable());
    }
    let url = url::Url::parse(&response.final_url).map_err(|_| AppError::changed())?;
    url.query_pairs()
        .find(|(k, v)| k == "token" && !v.is_empty())
        .map(|(_, v)| v.into_owned())
        .ok_or_else(AppError::session_expired)
}

pub async fn load<T: HttpTransport>(session: &Session<T>) -> Result<Catalog, AppError> {
    let token = login_token(session).await?;
    let config = request(session, &token, "getAllConfig", json!({})).await?;
    let mut pages = Vec::new();
    for page in 1..=20 {
        let data = request(
            session,
            &token,
            "queryStudentSemesterCourseByPage",
            json!({"pageNumber":page,"pageSize":100}),
        )
        .await?;
        let total = data["totalPages"]
            .as_i64()
            .or_else(|| data["totalPages"].as_str()?.parse().ok())
            .filter(|v| *v >= 0)
            .ok_or_else(AppError::changed)?;
        pages.push(data);
        if page >= total {
            return bykc::parse_catalog(&config, &pages);
        }
    }
    Err(AppError::changed())
}

/// Native BykcClient.load, queryChosenCourse; EDUCATION-DATA-MAP §2.3.
/// Catalog pagination is intentionally independent of this account-specific read.
pub async fn load_chosen<T: HttpTransport>(
    session: &Session<T>,
) -> Result<ChosenCourses, AppError> {
    let token = login_token(session).await?;
    let config = request(session, &token, "getAllConfig", json!({})).await?;
    let terms = bykc::parse_catalog(&config, &[])?.terms;
    let seconds = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map_err(|_| AppError::changed())?
        .as_secs();
    let instant = chrono::DateTime::from_timestamp(
        i64::try_from(seconds).map_err(|_| AppError::changed())?,
        0,
    )
    .ok_or_else(AppError::changed)?
    .to_rfc3339();
    let term = bykc::current_semester(&terms, &instant)?;
    let courses = match term.as_ref().and_then(bykc::semester_range) {
        Some((start, end)) => {
            let data = request(
                session,
                &token,
                "queryChosenCourse",
                json!({"startDate":start,"endDate":end}),
            )
            .await?;
            Some(bykc::parse_chosen(&data)?)
        }
        None => None,
    };
    Ok(ChosenCourses { term, courses })
}

/// Native BykcClient.statistics; independent of catalog or chosen-course errors.
pub async fn load_statistics<T: HttpTransport>(
    session: &Session<T>,
) -> Result<LearningStatistics, AppError> {
    let token = login_token(session).await?;
    let data = request(session, &token, "queryStatisticByUserId", json!({})).await?;
    bykc::parse_statistics(&data)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{foundation::http::HttpResponse, test_support::MockTransport};

    #[tokio::test]
    async fn accepts_reference_plaintext_envelopes_without_hiding_failures() {
        for (body, expected) in [
            (r#"{"status":"0","data":{"id":1}}"#, None),
            (r#""{\"status\":\"0\",\"data\":{\"id\":1}}""#, None),
            (
                r#"{"status":"1","data":{}}"#,
                Some(ErrorCode::BusinessRejected),
            ),
            (r#"{"data":{}}"#, Some(ErrorCode::ChangedResponse)),
        ] {
            let transport = MockTransport::with_responses(vec![HttpResponse::new(
                200,
                "https://bykc.buaa.edu.cn/sscv/getAllConfig",
                body,
            )]);
            let session = Session::new(transport);
            let result = request(&session, "synthetic-token", "getAllConfig", json!({})).await;
            assert_eq!(
                result.as_ref().err().map(|error| error.code.clone()),
                expected
            );
            if expected.is_none() {
                assert_eq!(result.unwrap(), json!({"id":1}));
            }
            assert_eq!(session.transport().request_count(), 1);
        }
    }
    #[test]
    fn protocol_public_key_and_ecb_roundtrip_are_valid() {
        let der = STANDARD.decode(PUBLIC_KEY).expect("public key base64");
        let key = RsaPublicKey::from_public_key_der(&der).expect("protocol public key");
        assert!(key
            .encrypt(&mut OsRng, Pkcs1v15Encrypt, b"abcdefghijklmnop")
            .is_ok());
        let aes = Aes128::new(b"abcdefghijklmnop".into());
        let mut block = aes::Block::from(*b"1234567890123456");
        let plain = block;
        aes.encrypt_block(&mut block);
        aes.decrypt_block(&mut block);
        assert_eq!(plain, block);
    }
}
