//! Library cloud print domain models and pure validation rules.
//! No HTTP, school URLs, credentials or UI dependencies belong here.
use crate::AppError;
use serde::{Deserialize, Serialize};

/// Bounded per-file upload cap enforced before building multipart payloads.
pub const CLOUD_PRINT_FILE_LIMIT: usize = 32 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum CloudPrintColor {
    BlackWhite,
    Color,
}

impl CloudPrintColor {
    pub const fn wire_code(self) -> &'static str {
        match self {
            Self::BlackWhite => "1",
            Self::Color => "2",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum CloudPrintPaper {
    Auto,
    A4,
    A3,
}

impl CloudPrintPaper {
    pub const fn wire_code(self) -> i32 {
        match self {
            Self::Auto => -1,
            Self::A4 => 9,
            Self::A3 => 8,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum CloudPrintDuplex {
    Simplex,
    ShortEdge,
    LongEdge,
}

impl CloudPrintDuplex {
    pub const fn wire_code(self) -> &'static str {
        match self {
            Self::Simplex => "1",
            Self::ShortEdge => "2",
            Self::LongEdge => "3",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CloudPrintOptions {
    pub color: CloudPrintColor,
    pub paper: CloudPrintPaper,
    pub duplex: CloudPrintDuplex,
    pub copies: u32,
    pub page_from: Option<u32>,
    pub page_to: Option<u32>,
    pub convert_jpeg_to_pdf: bool,
}

impl Default for CloudPrintOptions {
    fn default() -> Self {
        Self {
            color: CloudPrintColor::BlackWhite,
            paper: CloudPrintPaper::Auto,
            duplex: CloudPrintDuplex::Simplex,
            copies: 1,
            page_from: None,
            page_to: None,
            convert_jpeg_to_pdf: true,
        }
    }
}

impl CloudPrintOptions {
    pub fn validate(&self) -> Result<(), AppError> {
        self.validate_for_file(false)
    }

    pub fn validate_for_file(&self, is_image: bool) -> Result<(), AppError> {
        if !(1..=999).contains(&self.copies) {
            return Err(AppError::invalid());
        }
        if is_image {
            return Ok(());
        }
        match (self.page_from, self.page_to) {
            (None, None) => Ok(()),
            (Some(from), Some(to)) if from >= 1 && from <= to => Ok(()),
            _ => Err(AppError::invalid()),
        }
    }

    /// Official page script forces A4 when `Auto` (`-1`) is chosen for images or plain text.
    pub const fn effective_paper(self, disables_auto_paper: bool) -> CloudPrintPaper {
        match (self.paper, disables_auto_paper) {
            (CloudPrintPaper::Auto, true) => CloudPrintPaper::A4,
            (paper, _) => paper,
        }
    }

    /// Images ignore custom page range and always send `(0, 0)`.
    pub const fn effective_page_range(self, is_image: bool) -> (u32, u32) {
        if is_image {
            return (0, 0);
        }
        match (self.page_from, self.page_to) {
            (Some(from), Some(to)) => (from, to),
            _ => (0, 0),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CloudPrintFileKind {
    pub mime: &'static str,
    pub is_image: bool,
    pub is_jpeg: bool,
    pub disables_auto_paper: bool,
}

/// Validates a candidate print file name and byte length against the documented
/// whitelist before touching any upstream connection.
pub fn validate_cloud_print_file(name: &str, size: usize) -> Result<CloudPrintFileKind, AppError> {
    if size == 0 || size > CLOUD_PRINT_FILE_LIMIT {
        return Err(AppError::invalid());
    }
    if name.is_empty()
        || name.len() > 240
        || name.trim() != name
        || name
            .chars()
            .any(|ch| ch.is_control() || matches!(ch, '/' | '\\' | '"'))
    {
        return Err(AppError::invalid());
    }
    let ext = name
        .rsplit_once('.')
        .map(|(_, ext)| ext.to_ascii_lowercase());
    match ext.as_deref() {
        Some("jpg" | "jpeg") => Ok(CloudPrintFileKind {
            mime: "image/jpeg",
            is_image: true,
            is_jpeg: true,
            disables_auto_paper: true,
        }),
        Some("png") => Ok(CloudPrintFileKind {
            mime: "image/png",
            is_image: true,
            is_jpeg: false,
            disables_auto_paper: true,
        }),
        Some("pdf") => Ok(CloudPrintFileKind {
            mime: "application/pdf",
            is_image: false,
            is_jpeg: false,
            disables_auto_paper: false,
        }),
        Some("docx") => Ok(CloudPrintFileKind {
            mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            is_image: false,
            is_jpeg: false,
            disables_auto_paper: false,
        }),
        Some("xlsx") => Ok(CloudPrintFileKind {
            mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            is_image: false,
            is_jpeg: false,
            disables_auto_paper: false,
        }),
        Some("pptx") => Ok(CloudPrintFileKind {
            mime: "application/vnd.openxmlformats-officedocument.presentationml.presentation",
            is_image: false,
            is_jpeg: false,
            disables_auto_paper: false,
        }),
        Some("txt") => Ok(CloudPrintFileKind {
            mime: "text/plain",
            is_image: false,
            is_jpeg: false,
            disables_auto_paper: true,
        }),
        Some("heic") => Ok(CloudPrintFileKind {
            mime: "application/octet-stream",
            is_image: true,
            is_jpeg: false,
            disables_auto_paper: true,
        }),
        Some(
            "doc" | "xls" | "xslx" | "ppt" | "wps" | "wpt" | "dot" | "rtf" | "dotx" | "docm"
            | "dotm" | "xml" | "mht" | "mhtml" | "html" | "htm" | "xps" | "odt" | "xlsm" | "xlsb"
            | "csv" | "xltx" | "xltm" | "xlt" | "prn" | "dif" | "slk" | "xla" | "xlam" | "ods"
            | "dps" | "dpt" | "pot" | "pps" | "pptm" | "potm" | "ppsm",
        ) => Ok(CloudPrintFileKind {
            mime: "application/octet-stream",
            is_image: false,
            is_jpeg: false,
            disables_auto_paper: false,
        }),
        _ => Err(AppError::invalid()),
    }
}

pub fn validate_job_id(id: &str) -> Result<(), AppError> {
    if id.is_empty() || id.len() > 24 || !id.bytes().all(|b| b.is_ascii_digit()) {
        return Err(AppError::invalid());
    }
    Ok(())
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CloudPrintJob {
    pub id: String,
    pub name: String,
    pub date: String,
    pub time: String,
    pub raw_create_time: String,
    pub pages: Option<u32>,
    pub copies: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum CloudPrintStationState {
    Idle,
    Busy,
    Unavailable,
    Closed,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CloudPrintStation {
    pub name: String,
    pub group: Option<String>,
    pub state: CloudPrintStationState,
    pub papers: Vec<String>,
    pub capabilities: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CloudPrintPreview {
    pub png_bytes: Vec<u8>,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn options_validate_copies_and_page_ranges() {
        assert!(CloudPrintOptions::default().validate().is_ok());

        let valid_range = CloudPrintOptions {
            page_from: Some(2),
            page_to: Some(5),
            copies: 3,
            ..Default::default()
        };
        assert!(valid_range.validate().is_ok());
        assert_eq!(valid_range.effective_page_range(false), (2, 5));
        assert_eq!(valid_range.effective_page_range(true), (0, 0));

        for invalid in [
            CloudPrintOptions {
                copies: 0,
                ..Default::default()
            },
            CloudPrintOptions {
                copies: 1000,
                ..Default::default()
            },
            CloudPrintOptions {
                page_from: Some(0),
                page_to: Some(2),
                ..Default::default()
            },
            CloudPrintOptions {
                page_from: Some(4),
                page_to: Some(2),
                ..Default::default()
            },
            CloudPrintOptions {
                page_from: Some(1),
                page_to: None,
                ..Default::default()
            },
            CloudPrintOptions {
                page_from: None,
                page_to: Some(3),
                ..Default::default()
            },
        ] {
            assert!(invalid.validate().is_err());
        }
    }

    #[test]
    fn auto_paper_downgrades_to_a4_for_images_and_text() {
        let auto = CloudPrintOptions::default();
        assert_eq!(auto.effective_paper(false), CloudPrintPaper::Auto);
        assert_eq!(auto.effective_paper(true), CloudPrintPaper::A4);

        let a3 = CloudPrintOptions {
            paper: CloudPrintPaper::A3,
            ..Default::default()
        };
        assert_eq!(a3.effective_paper(true), CloudPrintPaper::A3);
    }

    #[test]
    fn file_validation_enforces_size_name_and_extension_whitelist() {
        let pdf = validate_cloud_print_file("实验报告.pdf", 1024).unwrap();
        assert_eq!(pdf.mime, "application/pdf");
        assert!(!pdf.is_image);
        assert!(!pdf.disables_auto_paper);

        let jpg = validate_cloud_print_file("photo.JPG", 512).unwrap();
        assert!(jpg.is_image);
        assert!(jpg.is_jpeg);
        assert!(jpg.disables_auto_paper);

        for (bad_name, bad_size) in [
            ("report.pdf", 0),
            ("report.pdf", CLOUD_PRINT_FILE_LIMIT + 1),
            ("", 10),
            (" leading.pdf", 10),
            ("a/b.pdf", 10),
            ("a\\b.pdf", 10),
            ("bad\"quote.pdf", 10),
            ("bad\nline.pdf", 10),
            ("script.exe", 10),
            ("archive.zip", 10),
            ("noext", 10),
        ] {
            assert!(
                validate_cloud_print_file(bad_name, bad_size).is_err(),
                "must reject ({bad_name:?}, {bad_size})"
            );
        }
    }
}
