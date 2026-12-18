//! Pure codecs for library cloud print (`print.lib.buaa.edu.cn`, Unifound V3).
use crate::{AppError, ErrorCode};
use base64::{engine::general_purpose::STANDARD, Engine as _};
use ginkgo_domain::features::cloud_print::{
    validate_job_id, CloudPrintJob, CloudPrintPaper, CloudPrintStation, CloudPrintStationState,
};
use serde_json::Value;

pub fn parse_envelope(status: u16, body: &str) -> Result<Value, AppError> {
    if status == 401 {
        return Err(AppError::module_auth_required());
    }
    if status != 200 {
        return Err(AppError::unavailable());
    }
    let value: Value = serde_json::from_str(body).map_err(|_| AppError::changed())?;
    match integer(value.get("code")) {
        Some(0) => Ok(value),
        Some(4) => Err(AppError::module_auth_required()),
        Some(code) => Err(AppError::with_detail(
            ErrorCode::BusinessRejected,
            format!("cloud_print_code_{code}"),
        )),
        None => Err(AppError::changed()),
    }
}

pub fn parse_auth_account(envelope: &Value) -> Result<String, AppError> {
    envelope
        .get("result")
        .and_then(|result| result.get("szLogonName"))
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned)
        .ok_or_else(AppError::module_auth_required)
}

pub fn parse_jobs(envelope: &Value) -> Result<Vec<CloudPrintJob>, AppError> {
    let rows = result_rows(envelope)?;
    rows.iter().map(parse_job_row).collect()
}

fn parse_job_row(row: &Value) -> Result<CloudPrintJob, AppError> {
    let id = digit_field(row, "dwJobId")?;
    validate_job_id(&id)?;
    let name = non_empty_text(row, "szJobName")?;
    let raw_date = digit_field(row, "dwCreateDate")?;
    let raw_create_time = digit_field(row, "dwCreateTime")?;
    let copies = u32::try_from(natural_field(row, "dwCopies")?).map_err(|_| AppError::changed())?;

    let pages = match row.get("szPaperDetail") {
        None | Some(Value::Null) => None,
        Some(Value::String(raw)) if raw.trim().is_empty() => None,
        Some(Value::String(raw)) => {
            let detail: Value = serde_json::from_str(raw).map_err(|_| AppError::changed())?;
            let entries = detail.as_array().ok_or_else(AppError::changed)?;
            let mut sum: u64 = 0;
            let mut any = false;
            for paper in entries {
                if let (Some(bw), Some(color)) = (
                    natural_opt(paper.get("dwBWPages")),
                    natural_opt(paper.get("dwColorPages")),
                ) {
                    sum = sum
                        .checked_add(bw.checked_add(color).ok_or_else(AppError::changed)?)
                        .ok_or_else(AppError::changed)?;
                    any = true;
                }
            }
            if any {
                u32::try_from(sum).ok()
            } else {
                None
            }
        }
        Some(_) => return Err(AppError::changed()),
    };

    Ok(CloudPrintJob {
        id,
        name,
        date: format_yyyymmdd(&raw_date),
        time: format_hhmmss(&raw_create_time),
        raw_create_time,
        pages,
        copies,
    })
}

pub fn parse_preview_png(envelope: &Value) -> Result<Vec<u8>, AppError> {
    let encoded = envelope
        .get("result")
        .and_then(Value::as_str)
        .filter(|value| !value.is_empty())
        .ok_or_else(AppError::changed)?;
    let bytes = STANDARD.decode(encoded).map_err(|_| AppError::changed())?;
    if !bytes.starts_with(b"\x89PNG\r\n\x1a\n") {
        return Err(AppError::changed());
    }
    Ok(bytes)
}

pub fn parse_stations(
    groups_envelope: &Value,
    devices_envelope: &Value,
) -> Result<Vec<CloudPrintStation>, AppError> {
    let groups = result_rows(groups_envelope)?;
    let devices = result_rows(devices_envelope)?;
    devices
        .iter()
        .map(|row| {
            let dev_sn = integer_field(row, "dwDevSN")?;
            let group_id = dev_sn / 1000;
            let group_name = groups
                .iter()
                .find(|group| integer(group.get("dwSN")) == Some(group_id))
                .and_then(|group| non_empty_text(group, "szName").ok());
            parse_station_row(row, group_name)
        })
        .collect()
}

fn parse_station_row(row: &Value, group: Option<String>) -> Result<CloudPrintStation, AppError> {
    // Official printDev.js checks decimal bitmasks 20, 200, 400, 800, 1000, 2000, 10000.
    const UNAVAILABLE_MASK: i64 = 20 | 200 | 400 | 800 | 1000 | 2000 | 10_000;
    let status = integer_field(row, "dwStatus")?;
    let state = if status & UNAVAILABLE_MASK != 0 {
        CloudPrintStationState::Unavailable
    } else if status & 2 != 0 {
        CloudPrintStationState::Busy
    } else if status & 1 != 0 {
        CloudPrintStationState::Idle
    } else if status == 0 {
        CloudPrintStationState::Closed
    } else {
        CloudPrintStationState::Unavailable
    };

    let mut papers = Vec::new();
    for key in [
        "dwTrayPaper1",
        "dwTrayPaper2",
        "dwTrayPaper3",
        "dwTrayPaper4",
    ] {
        let label = match integer(row.get(key)) {
            Some(9) => "A4",
            Some(8) => "A3",
            _ => continue,
        };
        if !papers.iter().any(|existing| existing == label) {
            papers.push(label.to_owned());
        }
    }

    let property = integer(row.get("dwProperty")).unwrap_or(0);
    let capabilities = [(1, "打印"), (2, "复印"), (4, "扫描"), (8, "彩色")]
        .into_iter()
        .filter(|(bit, _)| property & bit != 0)
        .map(|(_, label)| label.to_owned())
        .collect();

    Ok(CloudPrintStation {
        name: non_empty_text(row, "szName")?,
        group,
        state,
        papers,
        capabilities,
    })
}

/// Wraps a standard 8-bit RGB or grayscale JPEG into a single-page PDF 1.4
/// document using `/Filter /DCTDecode` with zero external crates, so uploaded
/// photos remain previewable via `PrintJob/PreviewPage`.
/// Returns `None` for non-JPEG, CMYK, oversized, or mirrored-EXIF images so
/// callers can safely fall back to uploading the raw JPEG.
pub fn wrap_jpeg_as_single_page_pdf(jpeg: &[u8], paper: CloudPrintPaper) -> Option<Vec<u8>> {
    let info = inspect_jpeg(jpeg)?;
    let (mut page_w, mut page_h) = match paper {
        CloudPrintPaper::A3 => (841.89_f64, 1190.55_f64),
        CloudPrintPaper::A4 | CloudPrintPaper::Auto => (595.28_f64, 841.89_f64),
    };
    let (visual_w, visual_h) = if matches!(info.rotate_deg, 90 | 270) {
        (info.height, info.width)
    } else {
        (info.width, info.height)
    };
    if visual_w > visual_h {
        std::mem::swap(&mut page_w, &mut page_h);
    }

    // Account for /Rotate on the PDF page: MediaBox is in unrotated space,
    // so when rotating 90/270 we lay out in swapped MediaBox and set /Rotate.
    let (box_w, box_h) = if matches!(info.rotate_deg, 90 | 270) {
        (page_h, page_w)
    } else {
        (page_w, page_h)
    };
    let iw = f64::from(info.width);
    let ih = f64::from(info.height);
    let scale = (box_w / iw).min(box_h / ih);
    let draw_w = iw * scale;
    let draw_h = ih * scale;
    let offset_x = (box_w - draw_w) / 2.0;
    let offset_y = (box_h - draw_h) / 2.0;

    let color_space = match info.components {
        1 => "/DeviceGray",
        3 => "/DeviceRGB",
        _ => return None,
    };

    let content =
        format!("q\n{draw_w:.2} 0 0 {draw_h:.2} {offset_x:.2} {offset_y:.2} cm\n/Im0 Do\nQ\n");
    let rotate_entry = if info.rotate_deg == 0 {
        String::new()
    } else {
        format!(" /Rotate {}", info.rotate_deg)
    };

    let mut out = Vec::with_capacity(jpeg.len() + 1024);
    out.extend_from_slice(b"%PDF-1.4\n%\xE2\xE3\xCF\xD3\n");
    let mut offsets = [0usize; 6];

    offsets[1] = out.len();
    out.extend_from_slice(b"1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

    offsets[2] = out.len();
    out.extend_from_slice(b"2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n");

    offsets[3] = out.len();
    out.extend_from_slice(
        format!(
            "3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {box_w:.2} {box_h:.2}]{rotate_entry} /Resources << /XObject << /Im0 4 0 R >> >> /Contents 5 0 R >>\nendobj\n"
        )
        .as_bytes(),
    );

    offsets[4] = out.len();
    out.extend_from_slice(
        format!(
            "4 0 obj\n<< /Type /XObject /Subtype /Image /Width {} /Height {} /ColorSpace {color_space} /BitsPerComponent 8 /Filter /DCTDecode /Length {} >>\nstream\n",
            info.width,
            info.height,
            jpeg.len()
        )
        .as_bytes(),
    );
    out.extend_from_slice(jpeg);
    out.extend_from_slice(b"\nendstream\nendobj\n");

    offsets[5] = out.len();
    out.extend_from_slice(
        format!(
            "5 0 obj\n<< /Length {} >>\nstream\n{content}endstream\nendobj\n",
            content.len()
        )
        .as_bytes(),
    );

    let xref_offset = out.len();
    out.extend_from_slice(b"xref\n0 6\n0000000000 65535 f \n");
    for offset in &offsets[1..] {
        out.extend_from_slice(format!("{offset:010} 00000 n \n").as_bytes());
    }
    out.extend_from_slice(
        format!("trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n{xref_offset}\n%%EOF\n").as_bytes(),
    );
    Some(out)
}

struct JpegInfo {
    width: u32,
    height: u32,
    components: u8,
    rotate_deg: u16,
}

fn inspect_jpeg(bytes: &[u8]) -> Option<JpegInfo> {
    if bytes.len() < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8 {
        return None;
    }
    let mut i = 2usize;
    let mut rotate_deg = 0u16;
    while i + 1 < bytes.len() {
        while i < bytes.len() && bytes[i] == 0xFF {
            i += 1;
        }
        if i >= bytes.len() {
            return None;
        }
        let marker = bytes[i];
        i += 1;
        if marker == 0xD9 || marker == 0xDA {
            break;
        }
        if matches!(marker, 0x01 | 0xD0..=0xD7) {
            continue;
        }
        if i + 2 > bytes.len() {
            return None;
        }
        let seg_len = usize::from(u16::from_be_bytes([bytes[i], bytes[i + 1]]));
        if seg_len < 2 || i + seg_len > bytes.len() {
            return None;
        }
        let payload = &bytes[i + 2..i + seg_len];
        if marker == 0xE1
            && let Some(orientation) = parse_exif_orientation(payload)
        {
            rotate_deg = match orientation {
                1 => 0,
                3 => 180,
                6 => 90,
                8 => 270,
                // Mirrored orientations are rare; let caller upload original JPEG.
                _ => return None,
            };
        }
        if matches!(marker, 0xC0..=0xC2) {
            if payload.len() < 6 {
                return None;
            }
            let precision = payload[0];
            let height = u32::from(u16::from_be_bytes([payload[1], payload[2]]));
            let width = u32::from(u16::from_be_bytes([payload[3], payload[4]]));
            let components = payload[5];
            if precision != 8
                || !matches!(components, 1 | 3)
                || width == 0
                || height == 0
                || width > 12_000
                || height > 12_000
                || u64::from(width) * u64::from(height) > 24_000_000
            {
                return None;
            }
            return Some(JpegInfo {
                width,
                height,
                components,
                rotate_deg,
            });
        }
        i += seg_len;
    }
    None
}

fn parse_exif_orientation(payload: &[u8]) -> Option<u16> {
    let tiff = payload.strip_prefix(b"Exif\0\0")?;
    if tiff.len() < 8 {
        return None;
    }
    let little = match &tiff[0..2] {
        b"II" => true,
        b"MM" => false,
        _ => return None,
    };
    let read_u16 = |off: usize| -> Option<u16> {
        let slice = tiff.get(off..off + 2)?;
        Some(if little {
            u16::from_le_bytes([slice[0], slice[1]])
        } else {
            u16::from_be_bytes([slice[0], slice[1]])
        })
    };
    let read_u32 = |off: usize| -> Option<u32> {
        let slice = tiff.get(off..off + 4)?;
        Some(if little {
            u32::from_le_bytes([slice[0], slice[1], slice[2], slice[3]])
        } else {
            u32::from_be_bytes([slice[0], slice[1], slice[2], slice[3]])
        })
    };
    if read_u16(2)? != 42 {
        return None;
    }
    let ifd = usize::try_from(read_u32(4)?).ok()?;
    let count = usize::from(read_u16(ifd)?);
    for idx in 0..count.min(128) {
        let entry = ifd.checked_add(2)?.checked_add(idx.checked_mul(12)?)?;
        if read_u16(entry)? == 0x0112 {
            let field_type = read_u16(entry + 2)?;
            let value_count = read_u32(entry + 4)?;
            if field_type == 3 && value_count == 1 {
                return read_u16(entry + 8);
            }
        }
    }
    None
}

fn result_rows(envelope: &Value) -> Result<&[Value], AppError> {
    match envelope.get("result") {
        Some(Value::Array(rows)) => Ok(rows),
        Some(Value::Null) => Ok(&[]),
        _ => Err(AppError::changed()),
    }
}

fn integer(value: Option<&Value>) -> Option<i64> {
    let value = value?;
    value
        .as_i64()
        .or_else(|| value.as_str().and_then(|s| s.trim().parse().ok()))
}

fn integer_field(row: &Value, key: &str) -> Result<i64, AppError> {
    integer(row.get(key)).ok_or_else(AppError::changed)
}

fn natural_opt(value: Option<&Value>) -> Option<u64> {
    u64::try_from(integer(value)?).ok()
}

fn natural_field(row: &Value, key: &str) -> Result<u64, AppError> {
    natural_opt(row.get(key)).ok_or_else(AppError::changed)
}

fn non_empty_text(row: &Value, key: &str) -> Result<String, AppError> {
    row.get(key)
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_owned)
        .ok_or_else(AppError::changed)
}

fn digit_field(row: &Value, key: &str) -> Result<String, AppError> {
    if let Some(text) = row
        .get(key)
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty() && s.len() <= 24 && s.bytes().all(|b| b.is_ascii_digit()))
    {
        return Ok(text.to_owned());
    }
    Ok(natural_field(row, key)?.to_string())
}

fn format_yyyymmdd(raw: &str) -> String {
    if raw.len() == 8 && raw.bytes().all(|b| b.is_ascii_digit()) {
        format!("{}-{}-{}", &raw[0..4], &raw[4..6], &raw[6..8])
    } else {
        raw.to_owned()
    }
}

fn format_hhmmss(raw: &str) -> String {
    if !raw.is_empty() && raw.len() <= 6 && raw.bytes().all(|b| b.is_ascii_digit()) {
        let padded = format!("{raw:0>6}");
        format!("{}:{}:{}", &padded[0..2], &padded[2..4], &padded[4..6])
    } else {
        raw.to_owned()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn envelope_classifies_auth_business_rejection_and_drift() {
        assert_eq!(
            parse_envelope(401, "").unwrap_err().code,
            ErrorCode::ModuleAuthRequired
        );
        assert_eq!(
            parse_envelope(200, r#"{"code":4,"message":"未登录","result":null}"#)
                .unwrap_err()
                .code,
            ErrorCode::ModuleAuthRequired
        );
        let rejected = parse_envelope(
            200,
            r#"{"code":16781313,"message":"private-db-error-text","result":null}"#,
        )
        .unwrap_err();
        assert_eq!(rejected.code, ErrorCode::BusinessRejected);
        assert_eq!(
            rejected.detail.as_deref(),
            Some("cloud_print_code_16781313")
        );
        assert!(!format!("{rejected:?}").contains("private-db-error-text"));
        assert_eq!(
            parse_envelope(200, r#"{"result":[]}"#).unwrap_err().code,
            ErrorCode::ChangedResponse
        );
    }

    #[test]
    fn parses_jobs_stations_and_preview_png() {
        let jobs_json = parse_envelope(
            200,
            r#"{"code":0,"result":[{"dwJobId":1024,"szJobName":"实验报告.pdf","dwCreateDate":20261217,"dwCreateTime":90530,"dwCopies":2,"szPaperDetail":"[{\"dwBWPages\":3,\"dwColorPages\":1}]"}]}"#,
        )
        .unwrap();
        let jobs = parse_jobs(&jobs_json).unwrap();
        assert_eq!(jobs.len(), 1);
        assert_eq!(jobs[0].id, "1024");
        assert_eq!(jobs[0].date, "2026-12-17");
        assert_eq!(jobs[0].time, "09:05:30");
        assert_eq!(jobs[0].raw_create_time, "90530");
        assert_eq!(jobs[0].pages, Some(4));
        assert_eq!(jobs[0].copies, 2);

        let groups = parse_envelope(
            200,
            r#"{"code":0,"result":[{"dwSN":1,"szName":"学院路图书馆"}]}"#,
        )
        .unwrap();
        let devices = parse_envelope(
            200,
            r#"{"code":0,"result":[{"dwDevSN":1002,"szName":"二层大厅1号机","dwStatus":1,"dwTrayPaper1":9,"dwTrayPaper2":8,"dwProperty":15},{"dwDevSN":1003,"szName":"三层2号机","dwStatus":20,"dwTrayPaper1":9,"dwProperty":1}]}"#,
        )
        .unwrap();
        let stations = parse_stations(&groups, &devices).unwrap();
        assert_eq!(stations.len(), 2);
        assert_eq!(stations[0].group.as_deref(), Some("学院路图书馆"));
        assert_eq!(stations[0].state, CloudPrintStationState::Idle);
        assert_eq!(stations[0].papers, vec!["A4", "A3"]);
        assert_eq!(
            stations[0].capabilities,
            vec!["打印", "复印", "扫描", "彩色"]
        );
        assert_eq!(stations[1].state, CloudPrintStationState::Unavailable);

        let png = [b"\x89PNG\r\n\x1a\n".as_slice(), b"fixture"].concat();
        let preview_env = parse_envelope(
            200,
            &serde_json::json!({"code":0,"result":STANDARD.encode(&png)}).to_string(),
        )
        .unwrap();
        assert_eq!(parse_preview_png(&preview_env).unwrap(), png);
    }

    #[test]
    fn wraps_minimal_jpeg_into_valid_single_page_pdf() {
        // Minimal valid JPEG header containing SOI + SOF0 (8-bit, 800x400, 3 components) + EOI.
        let jpeg: Vec<u8> = vec![
            0xFF, 0xD8, // SOI
            0xFF, 0xC0, 0x00, 0x11, 0x08, 0x01, 0x90, 0x03, 0x20,
            0x03, // SOF0 400h x 800w RGB
            0x01, 0x11, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01, 0xFF, 0xD9, // EOI
        ];
        let pdf = wrap_jpeg_as_single_page_pdf(&jpeg, CloudPrintPaper::A4).expect("wraps jpeg");
        let text = String::from_utf8_lossy(&pdf);
        assert!(pdf.starts_with(b"%PDF-1.4\n"));
        assert!(text.contains("/Filter /DCTDecode"));
        assert!(text.contains("/Width 800 /Height 400"));
        // Landscape image flips A4 to landscape (841.89 x 595.28).
        assert!(text.contains("/MediaBox [0 0 841.89 595.28]"));
        assert!(text.ends_with("%%EOF\n"));
        assert!(wrap_jpeg_as_single_page_pdf(b"not a jpeg", CloudPrintPaper::A4).is_none());
    }

    #[test]
    fn handles_empty_null_and_multi_entry_paper_detail() {
        let env = parse_envelope(
            200,
            r#"{"code":0,"result":[
                {"dwJobId":1,"szJobName":"converting.pdf","dwCreateDate":20261217,"dwCreateTime":80000,"dwCopies":1,"szPaperDetail":""},
                {"dwJobId":2,"szJobName":"photo.jpg","dwCreateDate":20261217,"dwCreateTime":80001,"dwCopies":1,"szPaperDetail":null},
                {"dwJobId":3,"szJobName":"mixed.pdf","dwCreateDate":20261217,"dwCreateTime":80002,"dwCopies":1,"szPaperDetail":"[{\"dwBWPages\":2,\"dwColorPages\":1},{\"dwBWPages\":4,\"dwColorPages\":0}]"}
            ]}"#,
        )
        .unwrap();
        let jobs = parse_jobs(&env).unwrap();
        assert_eq!(jobs[0].pages, None);
        assert_eq!(jobs[1].pages, None);
        assert_eq!(jobs[2].pages, Some(7));

        let malformed = parse_envelope(
            200,
            r#"{"code":0,"result":[{"dwJobId":4,"szJobName":"bad.pdf","dwCreateDate":20261217,"dwCreateTime":80003,"dwCopies":1,"szPaperDetail":"{not-json"}]}"#,
        )
        .unwrap();
        assert_eq!(
            parse_jobs(&malformed).unwrap_err().code,
            ErrorCode::ChangedResponse
        );
    }
}
