use crate::AppError;
pub use ginkgo_domain::features::bykc::*;

fn details(row: &serde_json::Value) -> Result<Option<CourseDetails>, AppError> {
    use serde_json::Value;
    let keys = [
        "courseStartDate",
        "courseEndDate",
        "courseSelectStartDate",
        "courseSelectEndDate",
        "courseCancelEndDate",
        "courseMaxCount",
        "courseCurrentCount",
        "courseCampusList",
        "courseCampus",
        "courseDesc",
        "selected",
        "courseSignConfig",
    ];
    if !keys.iter().any(|key| row.get(key).is_some()) {
        return Ok(None);
    }
    let text = |key: &str| -> Result<Option<String>, AppError> {
        match row.get(key) {
            None | Some(Value::Null) => Ok(None),
            Some(Value::String(s)) => Ok(Some(s.trim().to_owned()).filter(|s| !s.is_empty())),
            _ => Err(AppError::changed()),
        }
    };
    let number = |key: &str| -> Result<Option<i64>, AppError> {
        match row.get(key) {
            None | Some(Value::Null) => Ok(None),
            Some(v) => v
                .as_i64()
                .or_else(|| v.as_str()?.parse().ok())
                .filter(|n| *n >= 0)
                .map(Some)
                .ok_or_else(AppError::changed),
        }
    };
    let mut campuses = std::collections::BTreeSet::new();
    if let Some(value) = row.get("courseCampusList").filter(|v| !v.is_null()) {
        for value in value.as_array().ok_or_else(AppError::changed)? {
            let name = value.as_str().ok_or_else(AppError::changed)?.trim();
            if !name.is_empty() {
                campuses.insert(name.to_owned());
            }
        }
    }
    if let Some(name) = text("courseCampus")? {
        campuses.insert(name);
    }
    let selected = match row.get("selected") {
        None | Some(Value::Null) => None,
        Some(Value::Bool(value)) => Some(*value),
        Some(v) => match v
            .as_str()
            .map(str::to_owned)
            .or_else(|| v.as_i64().map(|n| n.to_string()))
            .as_deref()
        {
            Some("true" | "1") => Some(true),
            Some("false" | "0") => Some(false),
            _ => return Err(AppError::changed()),
        },
    };
    let (summary, summary_images) = sanitize_course_desc(text("courseDesc")?);
    Ok(Some(CourseDetails {
        start: text("courseStartDate")?,
        end: text("courseEndDate")?,
        select_start: text("courseSelectStartDate")?,
        select_end: text("courseSelectEndDate")?,
        cancel_end: text("courseCancelEndDate")?,
        capacity: number("courseMaxCount")?,
        enrolled: number("courseCurrentCount")?,
        campuses: campuses.into_iter().collect(),
        summary,
        summary_images,
        selected,
        has_sign_config: if row.get("courseSignConfig").is_some() {
            Some(text("courseSignConfig")?.is_some())
        } else {
            None
        },
    }))
}
fn optional_integer(row: &serde_json::Value, key: &str) -> Result<Option<i64>, AppError> {
    match row.get(key) {
        None | Some(serde_json::Value::Null) => Ok(None),
        Some(value) => value
            .as_i64()
            .or_else(|| value.as_str()?.parse().ok())
            .map(Some)
            .ok_or_else(AppError::changed),
    }
}

/// BykcClient.chosenCourses / EDUCATION-DATA-MAP §2.3. Reject a partial or
/// changed response so it cannot replace the last complete account snapshot.
pub fn parse_chosen(data: &serde_json::Value) -> Result<Vec<ChosenCourse>, AppError> {
    let rows = data["courseList"]
        .as_array()
        .ok_or_else(AppError::changed)?;
    let mut ids = std::collections::BTreeSet::new();
    rows.iter()
        .map(|row| {
            let id = optional_integer(row, "id")?.ok_or_else(AppError::changed)?;
            if !ids.insert(id) {
                return Err(AppError::changed());
            }
            let mut catalog = parse_catalog(
                &serde_json::json!({"semester": []}),
                &[serde_json::json!({"content": [row["courseInfo"]]})],
            )?;
            let course = catalog.courses.pop().ok_or_else(AppError::changed)?;
            let selected_at = match row.get("selectDate") {
                None | Some(serde_json::Value::Null) => None,
                Some(serde_json::Value::String(text)) => {
                    Some(text.trim().to_owned()).filter(|v| !v.is_empty())
                }
                _ => return Err(AppError::changed()),
            };
            Ok(ChosenCourse {
                id,
                course,
                selected_at,
                checkin: optional_integer(row, "checkin")?,
                passed: optional_integer(row, "pass")?,
                score: optional_integer(row, "score")?,
            })
        })
        .collect()
}

/// BykcClient.statistics / EDUCATION-DATA-MAP §2.3. Counts remain exact,
/// including over-completion and zero requirements; presentation caps the bar.
pub fn parse_statistics(data: &serde_json::Value) -> Result<LearningStatistics, AppError> {
    let statistical = data["statistical"]
        .as_object()
        .ok_or_else(AppError::changed)?;
    let count = |row: &serde_json::Value, key: &str| -> Result<i64, AppError> {
        optional_integer(row, key)?
            .filter(|n| *n >= 0)
            .ok_or_else(AppError::changed)
    };
    let mut entries = Vec::new();
    for (category, subcategories) in statistical {
        let category = category
            .rsplit('|')
            .next()
            .filter(|v| !v.trim().is_empty())
            .ok_or_else(AppError::changed)?;
        for (subcategory, row) in subcategories.as_object().ok_or_else(AppError::changed)? {
            let subcategory = subcategory
                .rsplit('|')
                .next()
                .filter(|v| !v.trim().is_empty())
                .ok_or_else(AppError::changed)?;
            entries.push(StatisticsEntry {
                category: category.to_owned(),
                subcategory: subcategory.to_owned(),
                required: count(row, "assessmentCount")?,
                completed: count(row, "completeAssessmentCount")?,
            });
        }
    }
    entries.sort_by(|a, b| {
        a.category
            .cmp(&b.category)
            .then_with(|| a.subcategory.cmp(&b.subcategory))
    });
    let valid_course_count = optional_integer(data, "validCount")?;
    if valid_course_count.is_some_and(|n| n < 0) {
        return Err(AppError::changed());
    }
    Ok(LearningStatistics {
        valid_course_count,
        entries,
    })
}

pub fn parse_catalog(
    config: &serde_json::Value,
    pages: &[serde_json::Value],
) -> Result<Catalog, AppError> {
    use serde_json::Value;
    let string = |row: &Value, key: &str| {
        row.get(key).and_then(|v| {
            v.as_str()
                .map(str::to_owned)
                .or_else(|| v.as_i64().map(|n| n.to_string()))
        })
    };
    let rows = config["semester"]
        .as_array()
        .ok_or_else(AppError::changed)?;
    let mut terms = Vec::new();
    for row in rows {
        terms.push(Semester {
            id: string(row, "id").ok_or_else(AppError::changed)?,
            name: string(row, "semesterName")
                .filter(|s| !s.trim().is_empty())
                .ok_or_else(AppError::changed)?,
            start: string(row, "semesterStartDate"),
            end: string(row, "semesterEndDate"),
        });
    }
    let mut courses = Vec::new();
    let mut ids = std::collections::BTreeSet::new();
    for page in pages {
        let rows = page["content"].as_array().ok_or_else(AppError::changed)?;
        for row in rows {
            let id = string(row, "id")
                .and_then(|v| v.parse::<i64>().ok())
                .ok_or_else(AppError::changed)?;
            if !ids.insert(id) {
                return Err(AppError::changed());
            }
            courses.push(Course {
                details: details(row)?,
                id,
                name: string(row, "courseName")
                    .filter(|s| !s.trim().is_empty())
                    .ok_or_else(AppError::changed)?,
                teacher: string(row, "courseTeacher"),
                position: string(row, "coursePosition"),
                category: row["courseNewKind1"]["kindName"]
                    .as_str()
                    .map(str::to_owned)
                    .or_else(|| string(row, "courseKind1")),
                subcategory: row["courseNewKind2"]["kindName"]
                    .as_str()
                    .map(str::to_owned)
                    .or_else(|| string(row, "courseKind2")),
            });
        }
    }
    Ok(Catalog { terms, courses })
}

const MAX_SUMMARY_IMAGES: usize = 12;
const MAX_INLINE_IMAGE_BYTES: usize = 2 * 1024 * 1024;

/// Extracts whitelisted `<img>` sources from BYKC `courseDesc` HTML and
/// sanitizes markup into readable plain text. Plain-text descriptions without
/// HTML markup pass through unchanged.
pub fn sanitize_course_desc(raw: Option<String>) -> (Option<String>, Vec<String>) {
    let Some(raw) = raw else {
        return (None, Vec::new());
    };
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return (None, Vec::new());
    }
    if !trimmed.contains('<') && !trimmed.contains('&') {
        return (Some(trimmed.to_owned()), Vec::new());
    }

    let stripped_blocks = strip_ignored_blocks(trimmed);
    let images = extract_whitelisted_images(&stripped_blocks);
    let cleaned = strip_html_to_text(&stripped_blocks);
    let summary = if cleaned.is_empty() {
        None
    } else {
        Some(cleaned)
    };
    (summary, images)
}

fn extract_whitelisted_images(html: &str) -> Vec<String> {
    let mut out = Vec::new();
    let lower = html.to_ascii_lowercase();
    let mut cursor = 0usize;
    while let Some(rel) = lower[cursor..].find("<img") {
        let start = cursor + rel;
        let after_name = start + 4;
        if let Some(ch) = html[after_name..].chars().next() {
            if !ch.is_ascii_whitespace() && ch != '>' && ch != '/' {
                cursor = after_name;
                continue;
            }
        }
        let Some(end_rel) = html[after_name..].find('>') else {
            break;
        };
        let tag = &html[after_name..after_name + end_rel];
        if let Some(src) =
            extract_img_attr(tag, "src").or_else(|| extract_img_attr(tag, "data-src"))
        {
            if let Some(safe) = normalize_whitelisted_image(&src) {
                if !out.contains(&safe) {
                    out.push(safe);
                    if out.len() >= MAX_SUMMARY_IMAGES {
                        break;
                    }
                }
            }
        }
        cursor = after_name + end_rel + 1;
    }
    out
}

fn extract_img_attr(tag: &str, attr_name: &str) -> Option<String> {
    let bytes = tag.as_bytes();
    let needle = attr_name.as_bytes();
    let mut i = 0usize;
    while i + needle.len() < bytes.len() {
        let boundary_ok = i == 0 || bytes[i - 1].is_ascii_whitespace();
        if boundary_ok && bytes[i..i + needle.len()].eq_ignore_ascii_case(needle) {
            let mut j = i + needle.len();
            while j < bytes.len() && bytes[j].is_ascii_whitespace() {
                j += 1;
            }
            if j < bytes.len() && bytes[j] == b'=' {
                j += 1;
                while j < bytes.len() && bytes[j].is_ascii_whitespace() {
                    j += 1;
                }
                if j >= bytes.len() {
                    return None;
                }
                let quote = bytes[j];
                if quote == b'"' || quote == b'\'' {
                    let value_start = j + 1;
                    let value_end = tag[value_start..].find(quote as char)?;
                    return Some(decode_basic_entities(
                        tag[value_start..value_start + value_end].trim(),
                    ));
                }
                let value_start = j;
                let value_end = tag[value_start..]
                    .find(|c: char| c.is_ascii_whitespace() || c == '/')
                    .unwrap_or(tag.len() - value_start);
                return Some(decode_basic_entities(
                    tag[value_start..value_start + value_end].trim(),
                ));
            }
        }
        i += 1;
    }
    None
}

fn normalize_whitelisted_image(raw: &str) -> Option<String> {
    let trimmed = raw.trim();
    if trimmed.is_empty()
        || trimmed
            .bytes()
            .any(|b| b.is_ascii_control() || b == b'<' || b == b'>' || b == b'"')
    {
        return None;
    }
    let lower = trimmed.to_ascii_lowercase();
    if lower.starts_with("https://") {
        if trimmed.contains(char::is_whitespace) {
            return None;
        }
        return Some(trimmed.to_owned());
    }
    if lower.starts_with("http://bykc.buaa.edu.cn/") {
        if trimmed.contains(char::is_whitespace) {
            return None;
        }
        return Some(format!("https://{}", &trimmed["http://".len()..]));
    }
    if trimmed.starts_with('/') && !trimmed.starts_with("//") {
        if trimmed.contains(char::is_whitespace) {
            return None;
        }
        return Some(format!("https://bykc.buaa.edu.cn{trimmed}"));
    }
    if lower.starts_with("data:image/") && trimmed.len() <= MAX_INLINE_IMAGE_BYTES {
        const ALLOWED_PREFIXES: [&str; 5] = [
            "data:image/png;base64,",
            "data:image/jpeg;base64,",
            "data:image/jpg;base64,",
            "data:image/gif;base64,",
            "data:image/webp;base64,",
        ];
        if ALLOWED_PREFIXES
            .iter()
            .any(|prefix| lower.starts_with(prefix))
        {
            let compact: String = trimmed
                .chars()
                .filter(|c| !c.is_ascii_whitespace())
                .collect();
            return Some(compact);
        }
    }
    None
}

fn strip_html_to_text(without_blocks: &str) -> String {
    let mut out = String::with_capacity(without_blocks.len());
    let mut in_tag = false;
    let mut tag_buf = String::new();
    for ch in without_blocks.chars() {
        if in_tag {
            if ch == '>' {
                in_tag = false;
                let tag = tag_buf.trim().to_ascii_lowercase();
                if is_line_break_tag(&tag) && !out.ends_with('\n') {
                    out.push('\n');
                }
                tag_buf.clear();
            } else {
                tag_buf.push(ch);
            }
        } else if ch == '<' {
            in_tag = true;
            tag_buf.clear();
        } else {
            out.push(ch);
        }
    }
    let decoded = decode_basic_entities(&out);
    let mut lines = Vec::new();
    let mut blank_run = 0usize;
    for raw_line in decoded.lines() {
        let line = raw_line.trim();
        if line.is_empty() {
            blank_run += 1;
            if blank_run == 1 && !lines.is_empty() {
                lines.push(String::new());
            }
        } else {
            blank_run = 0;
            lines.push(line.to_owned());
        }
    }
    while lines.last().is_some_and(String::is_empty) {
        lines.pop();
    }
    lines.join("\n")
}

fn strip_ignored_blocks(html: &str) -> String {
    let mut result = html.to_owned();
    while let Some(start) = result.find("<!--") {
        let end = result[start..]
            .find("-->")
            .map(|rel| start + rel + 3)
            .unwrap_or(result.len());
        result.replace_range(start..end, "");
    }
    for tag in ["script", "style"] {
        loop {
            let lower = result.to_ascii_lowercase();
            let open = format!("<{tag}");
            let close = format!("</{tag}>");
            let Some(start) = lower.find(&open) else {
                break;
            };
            let end = lower[start..]
                .find(&close)
                .map(|rel| start + rel + close.len())
                .unwrap_or(result.len());
            result.replace_range(start..end, "");
        }
    }
    result
}

fn is_line_break_tag(tag: &str) -> bool {
    let name = tag
        .trim_start_matches('/')
        .split(|c: char| c.is_ascii_whitespace() || c == '/')
        .next()
        .unwrap_or("");
    matches!(
        name,
        "br" | "p" | "div" | "li" | "tr" | "h1" | "h2" | "h3" | "h4" | "h5" | "h6"
    )
}

fn decode_basic_entities(input: &str) -> String {
    input
        .replace("&nbsp;", " ")
        .replace("&amp;", "&")
        .replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&#39;", "'")
        .replace("&apos;", "'")
}

#[cfg(test)]
mod course_desc_tests {
    use super::sanitize_course_desc;

    #[test]
    fn plain_text_passes_through_unchanged() {
        let (summary, images) = sanitize_course_desc(Some("合成课程简介：讨论艺术与生活。".into()));
        assert_eq!(summary.as_deref(), Some("合成课程简介：讨论艺术与生活。"));
        assert!(images.is_empty());
    }

    #[test]
    fn extracts_whitelisted_images_and_strips_unsafe_markup() {
        let html = r#"
            <p>请扫码加入课程通知群&amp;查看海报：</p>
            <script>var hidden = '<img src="https://evil.example/script.png">';</script>
            <!-- <img src="https://evil.example/comment.png" /> -->
            <img src="https://bykc.buaa.edu.cn/files/qr.png" />
            <img src="/files/poster.jpg" />
            <img src="http://bykc.buaa.edu.cn/files/map.png" />
            <img data-src="data:image/png;base64,iVBORw0KGgo=" />
            <img src="javascript:alert(1)" />
            <img src="http://untrusted.example/a.png" />
            <img src="data:text/html;base64,PHNjcmlwdD4=" />
            <p>迟到十分钟视为缺席。</p>
        "#;
        let (summary, images) = sanitize_course_desc(Some(html.into()));
        assert_eq!(
            summary.as_deref(),
            Some("请扫码加入课程通知群&查看海报：\n\n迟到十分钟视为缺席。")
        );
        assert_eq!(
            images,
            vec![
                "https://bykc.buaa.edu.cn/files/qr.png",
                "https://bykc.buaa.edu.cn/files/poster.jpg",
                "https://bykc.buaa.edu.cn/files/map.png",
                "data:image/png;base64,iVBORw0KGgo=",
            ]
        );
    }
}
