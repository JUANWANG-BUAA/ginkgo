use serde::Serialize;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct UpdateSummary {
    pub current: String,
    pub latest: Option<String>,
    pub available: bool,
    pub page_url: Option<String>,
    pub notes: Option<String>,
    pub apk_available: bool,
    /// Present only when GitHub supplies a complete asset descriptor.
    pub download: Option<UpdateDownload>,
}
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct UpdateDownload {
    pub version: String,
    pub name: String,
    pub url: String,
    pub api_url: String,
    pub size: u64,
    pub sha256: String,
    #[serde(skip)]
    pub signature: Option<String>,
}

/// Select the artifact for the installed distribution, never from a URL supplied by a feed.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum UpdateTarget {
    Android,
    Macos,
    WindowsInstaller,
    WindowsPortable,
}

impl UpdateTarget {
    pub fn tag_prefix(self) -> &'static str {
        if self == Self::Android {
            "android-v"
        } else {
            "desktop-v"
        }
    }
    pub fn suffix(self) -> &'static str {
        match self {
            Self::Android => "android-arm64.apk",
            Self::Macos => "macos-universal.dmg",
            Self::WindowsInstaller => "windows-x64-setup.exe",
            Self::WindowsPortable => "windows-x64.zip",
        }
    }
}

/// Decide where to write a response. A full 200 replaces any partial file.
pub fn resume_offset(
    size: i64,
    offset: i64,
    status: i32,
    length: i64,
    range: Option<&str>,
) -> Option<i64> {
    if !(1..=268_435_456).contains(&size) || !(0..size).contains(&offset) {
        return None;
    }
    let start = match status {
        200 if range.is_none() => 0,
        206 if range == Some(format!("bytes {offset}-{}/{size}", size - 1).as_str()) => offset,
        _ => return None,
    };
    (length == -1 || length == size - start).then_some(start)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn ranges_are_exact_and_bounded() {
        assert_eq!(
            resume_offset(20, 5, 206, 15, Some("bytes 5-19/20")),
            Some(5)
        );
        assert_eq!(resume_offset(20, 5, 200, 20, None), Some(0));
        for bad in [
            resume_offset(20, 5, 206, 15, None),
            resume_offset(20, 5, 206, 16, Some("bytes 5-19/20")),
            resume_offset(20, 5, 206, -1, Some("bytes 4-19/20")),
            resume_offset(20, 5, 416, -1, None),
            resume_offset(20, 20, 200, 20, None),
            resume_offset(20, 5, 200, 15, None),
            resume_offset(i64::MAX, 0, 200, -1, None),
        ] {
            assert_eq!(bad, None);
        }
    }
}
