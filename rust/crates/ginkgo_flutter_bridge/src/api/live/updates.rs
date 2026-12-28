//! Cross-platform release update check independent of school sessions.
use super::*;

pub struct UpdateDownloadDto {
    pub version: String,
    pub name: String,
    pub url: String,
    pub api_url: String,
    /// Upstream only ever publishes a verified asset inside
    /// `1..=268_435_456`, so widening to a signed 64-bit count is lossless.
    pub size: i64,
    pub sha256: String,
    pub signature: Option<String>,
}

pub struct UpdateSummaryDto {
    pub current: String,
    pub latest: Option<String>,
    pub available: bool,
    pub page_url: Option<String>,
    pub notes: Option<String>,
    pub apk_available: bool,
    pub download: Option<UpdateDownloadDto>,
}

pub struct UpdateResponse {
    pub data: Option<UpdateSummaryDto>,
    pub failure: Option<FailureCode>,
}

/// Deliberately independent from login, school routes and account caches.
pub async fn check_android_update(current: String) -> UpdateResponse {
    update_response(ginkgo_runtime::check_update(&current).await)
}

pub enum UpdatePlatform {
    Android,
    Macos,
    WindowsInstaller,
    WindowsPortable,
}

pub async fn check_platform_update(current: String, platform: UpdatePlatform) -> UpdateResponse {
    use ginkgo_core::features::updates::UpdateTarget;
    let target = match platform {
        UpdatePlatform::Android => UpdateTarget::Android,
        UpdatePlatform::Macos => UpdateTarget::Macos,
        UpdatePlatform::WindowsInstaller => UpdateTarget::WindowsInstaller,
        UpdatePlatform::WindowsPortable => UpdateTarget::WindowsPortable,
    };
    update_response(ginkgo_runtime::check_platform_update(&current, target).await)
}

pub fn verify_update_signature(digest: Vec<u8>, signature: String) -> bool {
    ginkgo_runtime::verify_update_signature(&digest, &signature)
}

pub fn update_resume_offset(
    size: i32,
    offset: i32,
    status: i32,
    length: i32,
    range: Option<String>,
) -> Option<i32> {
    ginkgo_core::features::updates::resume_offset(
        size.into(),
        offset.into(),
        status,
        length.into(),
        range.as_deref(),
    )
    .and_then(|n| i32::try_from(n).ok())
}

fn update_response(
    result: Result<ginkgo_core::features::updates::UpdateSummary, AppError>,
) -> UpdateResponse {
    match result {
        Ok(summary) => UpdateResponse {
            data: Some(UpdateSummaryDto {
                current: summary.current,
                latest: summary.latest,
                available: summary.available,
                page_url: summary.page_url,
                notes: summary.notes,
                apk_available: summary.apk_available,
                download: summary.download.map(|asset| UpdateDownloadDto {
                    version: asset.version,
                    name: asset.name,
                    url: asset.url,
                    api_url: asset.api_url,
                    size: asset.size as i64,
                    sha256: asset.sha256,
                    signature: asset.signature,
                }),
            }),
            failure: None,
        },
        Err(error) => UpdateResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn update_summary_crosses_as_a_typed_dto_and_keeps_the_verified_asset() {
        use ginkgo_core::features::updates::{UpdateDownload, UpdateSummary};
        let summary = |download: Option<UpdateDownload>| UpdateSummary {
            current: "0.1.0-beta.2".into(),
            latest: Some("0.1.0-beta.3".into()),
            available: true,
            page_url: Some(
                "https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.3".into(),
            ),
            notes: Some("- 合成说明".into()),
            apk_available: download.is_some(),
            download,
        };
        let asset = UpdateDownload {
            version: "0.1.0-beta.3".into(),
            name: "Ginkgo-0.1.0-beta.3-android-arm64.apk".into(),
            url: "https://github.com/JUANWANG-BUAA/ginkgo/releases/download/android-v0.1.0-beta.3/Ginkgo-0.1.0-beta.3-android-arm64.apk".into(),
            api_url: "https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases/assets/7".into(),
            size: 43_851_525,
            sha256: "a".repeat(64),
            signature:None,
        };

        let with_asset = update_response(Ok(summary(Some(asset))));
        let data = with_asset.data.expect("summary");
        assert!(with_asset.failure.is_none());
        assert_eq!(
            (&*data.current, data.available, data.apk_available),
            ("0.1.0-beta.2", true, true)
        );
        assert_eq!(data.notes.as_deref(), Some("- 合成说明"));
        let download = data.download.expect("asset");
        // The size widens to a signed count without losing the byte total.
        assert_eq!(download.size, 43_851_525);
        assert_eq!(download.sha256.len(), 64);
        assert_eq!(download.name, "Ginkgo-0.1.0-beta.3-android-arm64.apk");

        // A release without a verified arm64 asset must stay downloadable=no
        // rather than surfacing a partial asset the installer would reject.
        let without = update_response(Ok(summary(None))).data.expect("summary");
        assert!(without.download.is_none());
        assert!(!without.apk_available);

        let failed = update_response(Err(AppError::network_unreachable()));
        assert!(failed.data.is_none());
        assert!(matches!(
            failed.failure,
            Some(FailureCode::NetworkUnreachable)
        ));
    }
}
