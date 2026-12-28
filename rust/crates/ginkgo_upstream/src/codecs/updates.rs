//! Select a platform-specific asset from the existing anonymous release feed.
use crate::AppError;
pub use ginkgo_domain::features::updates::*;
use semver::Version;
use serde::Deserialize;

pub const REPOSITORY: &str = "https://github.com/JUANWANG-BUAA/ginkgo";
#[derive(Deserialize)]
struct Release {
    tag_name: String,
    html_url: String,
    draft: bool,
    prerelease: bool,
    body: Option<String>,
    assets: Vec<Asset>,
}
#[derive(Deserialize)]
struct Asset {
    name: String,
    browser_download_url: String,
    size: u64,
    id: Option<u64>,
    digest: Option<String>,
}
pub fn parse(body: &str, current: &str) -> Result<UpdateSummary, AppError> {
    parse_for(body, current, UpdateTarget::Android)
}

pub fn parse_for(
    body: &str,
    current: &str,
    target: UpdateTarget,
) -> Result<UpdateSummary, AppError> {
    let prefix = target.tag_prefix();
    let current_version = Version::parse(current).map_err(|_| AppError::invalid())?;
    let releases: Vec<Release> = serde_json::from_str(body).map_err(|_| AppError::changed())?;
    let mut candidates = Vec::new();
    for release in releases {
        if release.draft {
            continue;
        }
        let Some(tag) = release.tag_name.strip_prefix(prefix) else {
            continue;
        };
        let version = Version::parse(tag).map_err(|_| AppError::changed())?;
        if !version.build.is_empty() || tag.len() > 80 {
            continue;
        }
        if current_version.pre.is_empty() && (release.prerelease || !version.pre.is_empty()) {
            continue;
        }
        if release.html_url != format!("{REPOSITORY}/releases/tag/{prefix}{version}") {
            return Err(AppError::changed());
        }
        candidates.push((version, release));
    }
    candidates.sort_by(|a, b| b.0.cmp_precedence(&a.0));
    let mut summary = UpdateSummary {
        current: current.into(),
        latest: None,
        available: false,
        page_url: None,
        notes: None,
        apk_available: false,
        download: None,
    };
    if let Some((version, release)) = candidates.into_iter().next() {
        summary.available = version.cmp_precedence(&current_version).is_gt();
        summary.latest = Some(version.to_string());
        let expected_name = format!("Ginkgo-{version}-{}", target.suffix());
        let expected_url =
            format!("{REPOSITORY}/releases/download/{prefix}{version}/{expected_name}");
        let mut matching = release.assets.iter().filter(|a| {
            a.name == expected_name
                && a.browser_download_url == expected_url
                && (1..=268_435_456).contains(&a.size)
        });
        let asset = matching.next();
        if matching.next().is_some() {
            return Err(AppError::changed());
        }
        // Preserve the historic Android fixture field name on the wire.
        summary.apk_available = asset.is_some();
        let marker = format!("<!-- ginkgo-v1 {expected_name} ");
        let mut signatures = release
            .body
            .as_deref()
            .unwrap_or_default()
            .lines()
            .filter_map(|l| l.strip_prefix(&marker)?.strip_suffix(" -->"));
        let signature = signatures
            .next()
            .filter(|s| s.len() <= 700)
            .map(String::from);
        if signatures.next().is_some() {
            return Err(AppError::changed());
        }
        summary.download = asset.and_then(|asset| {
            let digest = asset.digest.as_deref()?.strip_prefix("sha256:")?;
            let id = asset.id.filter(|id| *id > 0)?;
            if asset.name != expected_name
                || asset.browser_download_url != expected_url
                || !(1..=268_435_456).contains(&asset.size)
                || digest.len() != 64
                || !digest.bytes().all(|byte| byte.is_ascii_hexdigit())
            {
                return None;
            }
            Some(UpdateDownload {
                signature,
                version: version.to_string(),
                name: asset.name.clone(),
                url: expected_url.clone(),
                api_url: format!(
                    "https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases/assets/{id}"
                ),
                size: asset.size,
                sha256: digest.to_ascii_lowercase(),
            })
        });
        summary.page_url = Some(release.html_url);
        summary.notes = release.body.map(|body| {
            body.lines()
                .filter(|l| !l.starts_with("<!-- ginkgo-v1 "))
                .collect::<Vec<_>>()
                .join("\n")
                .trim_end()
                .to_owned()
        });
    }
    Ok(summary)
}
/// The host streams SHA-256. Only the pinned release key may authorize the
/// canonical (filename including version and target, length, SHA-256) tuple.
pub fn verify_update_signature(digest: &[u8], signature: &str) -> bool {
    verify_with_key(include_str!("update-public.pem"), digest, signature)
}

fn verify_with_key(pem: &str, digest: &[u8], signature: &str) -> bool {
    use base64::{engine::general_purpose::STANDARD, Engine};
    use rsa::{pkcs8::DecodePublicKey, traits::PublicKeyParts, Pkcs1v15Sign, RsaPublicKey};
    if digest.len() != 32 || signature.len() != 512 {
        return false;
    }
    let (Ok(key), Ok(sig)) = (
        RsaPublicKey::from_public_key_pem(pem),
        STANDARD.decode(signature),
    ) else {
        return false;
    };
    // RFC 8017 §9.2 SHA-256 DigestInfo prefix for the prehashed verifier.
    let padding = Pkcs1v15Sign {
        hash_len: Some(32),
        prefix: Box::new([
            0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02,
            0x01, 0x05, 0x00, 0x04, 0x20,
        ]),
    };
    key.n().bits() == 3072 && key.verify(padding, digest, &sig).is_ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn external_rsa_vector_rejects_tamper_and_wrong_key() {
        let public = "-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAoEjAsi/JvrBVo8v6A2mt
Wj1yGhsQKHJV5jDhuFwfl7WiIJ0MdqlRG+06vv5G5IuW2h6yb+kaNmViW1Vsr4yC
62b6GHqkO3Pi9XuaqaHEEWInyKriHStDzz7mHPTusp58FPp8/7tUPv9eVjpU6bMe
QQLmjjvh87Yti0IgYKENYZ5nSIOR/GjAOIWtDZiAevy5FgvPKFtInxslxcPAwf6j
UT2wBjX03PxWXhorSHLQh/QilVDtbtnPHeO8r/1R506/mC8Xd4FyHNjqVIXYcBU7
ukUNMq3xeHnwcYWXd6IBNlpi0jyf1PWOSREJW+je4et3WGnJI+d89YW5knhXZ9xG
9qVtuqEMX87NUphDs0WC5+NviF55w1nvTBUPawMbnnYbR6b7NxLSbqfrXv1eqTzf
rW2mW/KkWFUdTggiDyyWud0cqgtqi48Bx0lWnhE8twfuZm0hmgMbRvcwDZs5vt5e
gUlp87feOXHuOZmgOLl/3kVFcbRcGZQYTdSsW6xptEfRAgMBAAE=
-----END PUBLIC KEY-----
";
        let signature="hO7d1RI97CEXg1Y5/xlIJ3XxU32ryEjz3k2yEdbiWLS0TTyixSsYlepcnrj3hEGpWg9aojiNfhhBF6go0gMjAsdJlgX4ylJzYJMhVJ9qDIE/NGpTKJ/5Z+CnDumviSYT3/Oh0KG/nnCLdj/sinkgnf7DXpUViSYZqY3o3FxrWTnakYpsxlZ2i5eZPJ2nn/gTiYLXloN6/33GCSwT8lCQxnUj14SY/zGK9+sdAyJZu6+hTCvb4qI6jidACXhISRC3RwsGftJbxpZmn0rDVOqghQQTSbU4xIFyZnLfBRMxbU0aB5ysdCuB+yNxBJgZIXBy41rEgPw/+NNCIDHC7pYkiPt0SKe0OfRsaVIl1P2RUV8uuWv2PqH/2ijs/D/D4qr64Uyp29nfK/Fz1enLZbr5pWbGRic9mORK83tR5EiGTJ8TSRzPvXE2bbqVxthY3M76ggOi2SRUDmJvsl9X4Lxs4SJ7VSHFK3fTU31u7DFFVKaQOvG304w5KVH1k6BJIZA1";
        let mut digest = [
            201, 223, 125, 95, 102, 107, 16, 68, 155, 211, 60, 121, 127, 123, 75, 252, 133, 51,
            112, 0, 127, 25, 171, 231, 231, 158, 142, 83, 238, 95, 233, 128,
        ];
        assert!(verify_with_key(public, &digest, signature));
        assert!(!verify_update_signature(&digest, signature));
        assert!(!verify_with_key(public, &digest, &signature[1..]));
        digest[1] ^= 1;
        assert!(!verify_with_key(public, &digest, signature));
    }
    #[test]
    fn desktop_targets_use_exact_signed_asset_and_respect_channels() {
        let version = "0.1.0-beta.18";
        let tag = format!("desktop-v{version}");
        for target in [
            UpdateTarget::Macos,
            UpdateTarget::WindowsInstaller,
            UpdateTarget::WindowsPortable,
        ] {
            let name = format!("Ginkgo-{version}-{}", target.suffix());
            let release=serde_json::json!([{"tag_name":tag,"html_url":format!("{REPOSITORY}/releases/tag/{tag}"),"draft":false,"prerelease":true,
                "body":format!("notes\n\n<!-- ginkgo-v1 {name} test -->"),"assets":[{"name":name,"size":123,"id":4,"digest":format!("sha256:{}","a".repeat(64)),
                    "browser_download_url":format!("{REPOSITORY}/releases/download/{tag}/{name}")}]}]).to_string();
            let get = |current| parse_for(&release, current, target).unwrap();
            let found = get("0.1.0-beta.9");
            assert!(found.available);
            assert_eq!(found.notes.as_deref(), Some("notes"));
            assert_eq!(found.download.unwrap().signature.as_deref(), Some("test"));
            assert!(!get(version).available);
            assert!(!get("0.1.0-beta.19").available);
            assert!(get("0.1.0").latest.is_none());
            assert!(parse(&release, "0.1.0-beta.9").unwrap().latest.is_none());
            assert!(parse_for(
                &release.replace("/download/", "/other/"),
                "0.1.0-beta.9",
                target
            )
            .unwrap()
            .download
            .is_none());
        }
    }

    #[test]
    fn android_versions_assets_and_channels_are_independent() {
        let fixture: serde_json::Value = serde_json::from_str(include_str!(
            "../../../../../fixtures/updates/releases-v1.json"
        ))
        .unwrap();
        let json = fixture["input"]["releases"].to_string();
        let body = json.as_str();
        let result = parse(body, "0.1.0-alpha.2").unwrap();
        assert_eq!(result.latest.as_deref(), Some("0.1.0-alpha.10"));
        assert!(result.available && result.apk_available);
        assert!(!parse(body, "0.1.0-alpha.10+999").unwrap().available);
        assert!(parse(body, "0.1.0").unwrap().latest.is_none());
        assert!(parse("[]", "0.1.0").unwrap().latest.is_none());
        assert!(parse("{}", "0.1.0").is_err());
        assert!(parse(body, "wrong").is_err());
        let spoof = body.replace("https://github.com/", "https://github.com.evil.example/");
        assert!(parse(&spoof, "0.1.0-alpha.1").is_err());
        let missing = body.replace("-android-arm64.apk", ".dmg");
        assert!(!parse(&missing, "0.1.0-alpha.1").unwrap().apk_available);
    }

    #[test]
    fn in_app_download_requires_exact_release_asset_and_digest() {
        let fixture: serde_json::Value = serde_json::from_str(include_str!(
            "../../../../../fixtures/updates/releases-v1.json"
        ))
        .unwrap();
        let mut releases = fixture["input"]["releases"].clone();
        let asset = &mut releases[2]["assets"][0];
        asset["id"] = serde_json::json!(123);
        asset["digest"] = serde_json::json!(format!("sha256:{}", "a".repeat(64)));
        let result = parse(&releases.to_string(), "0.1.0-alpha.1").unwrap();
        assert_eq!(result.download.unwrap().sha256, "a".repeat(64));
        for (key, value) in [
            ("digest", serde_json::json!("sha256:123")),
            ("id", serde_json::json!(0)),
            ("size", serde_json::json!(268_435_457)),
            ("name", serde_json::json!("unrelated-android-arm64.apk")),
            ("browser_download_url", serde_json::json!(
                "https://github.com/JUANWANG-BUAA/ginkgo/releases/download/android-v0.1.0-alpha.2/Ginkgo-0.1.0-alpha.10-android-arm64.apk"
            )),
        ] {
            let mut invalid = releases.clone();
            invalid[2]["assets"][0][key] = value;
            assert!(parse(&invalid.to_string(), "0.1.0-alpha.1").unwrap().download.is_none());
        }
    }
}
