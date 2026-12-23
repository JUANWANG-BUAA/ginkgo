//! Public news list projection, ported from CampusNoticeParser.
use crate::AppError;
pub use ginkgo_domain::features::notices::*;
use regex::Regex;
use std::sync::LazyLock;
static TITLE: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r"(?is)<h3\b[^>]*>(.*?)</h3>").expect("constant regex"));
static LINK: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r#"(?is)<a\b[^>]*href=["']([^"']+)["']"#).expect("constant regex"));
static PUBLICATION_DATE: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(r#"(?is)<div\b[^>]*class=["'][^"']*pub_date[^"']*["'][^>]*>(.*?)</div>"#)
        .expect("constant regex")
});
static DAY: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r"(?is)<b\b[^>]*>(\d{1,2})</b>").expect("constant regex"));
static YEAR_MONTH: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(r"(?is)<span\b[^>]*>(\d{4}\.\d{1,2})</span>").expect("constant regex")
});
static SUMMARY: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r"(?is)<p\b[^>]*>(.*?)</p>").expect("constant regex"));
fn capture(pattern: &Regex, text: &str) -> Option<String> {
    pattern
        .captures(text)?
        .get(1)
        .map(|m| m.as_str().to_owned())
}
fn plain(text: &str) -> String {
    crate::codecs::html::strip_tags_and_decode(text, "")
}

pub fn parse(html: &str) -> Result<Vec<Notice>, AppError> {
    let base = &*crate::endpoints::NOTICE_PAGE;
    static ROWS: LazyLock<Regex> =
        LazyLock::new(|| Regex::new(r"(?is)<li\b[^>]*>(.*?)</li>").expect("constant regex"));
    let mut result = Vec::new();
    let mut seen = std::collections::HashSet::new();
    for row in ROWS.captures_iter(html) {
        let row = &row[1];
        let Some(title) = capture(&TITLE, row) else {
            continue;
        };
        let raw = capture(&LINK, row).ok_or_else(AppError::changed)?;
        let link = base.join(&plain(&raw)).map_err(|_| AppError::changed())?;
        if link.host_str() != base.host_str() {
            continue;
        }
        if !same_origin(base, &link) {
            return Err(AppError::changed());
        }
        let date = capture(&PUBLICATION_DATE, row).ok_or_else(AppError::changed)?;
        let day = capture(&DAY, &date).ok_or_else(AppError::changed)?;
        let ym = capture(&YEAR_MONTH, &date).ok_or_else(AppError::changed)?;
        let (year, month) = ym.split_once('.').ok_or_else(AppError::changed)?;
        let parsed = chrono::NaiveDate::from_ymd_opt(
            year.parse().map_err(|_| AppError::changed())?,
            month.parse().map_err(|_| AppError::changed())?,
            day.parse().map_err(|_| AppError::changed())?,
        )
        .ok_or_else(AppError::changed)?;
        let title = plain(&title);
        if title.is_empty() || !seen.insert(link.to_string()) {
            return Err(AppError::changed());
        }
        result.push(Notice {
            title,
            summary: plain(&capture(&SUMMARY, row).unwrap_or_default()),
            published_at: parsed.to_string(),
            url: link.to_string(),
        });
    }
    // Existing source has no confirmed upstream empty marker. Fail closed on blank/drift.
    if result.is_empty() {
        return Err(AppError::changed());
    }
    result.truncate(5);
    Ok(result)
}

fn same_origin(base: &url::Url, link: &url::Url) -> bool {
    link.origin() == base.origin() && link.username().is_empty() && link.password().is_none()
}

/// The student centre pins older items first. Read the full first page,
/// leaving chronology and cross-board presentation to the client.
pub fn parse_department(
    board: ginkgo_domain::ports::Department,
    html: &str,
) -> Result<Vec<Notice>, AppError> {
    use ginkgo_domain::ports::Department::*;
    static ROW: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"(?is)<li\b[^>]*>(.*?)</li>").expect("constant notice pattern")
    });
    static ACADEMIC: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"(?is)<h5\b[^>]*>(.*?)</h5>").expect("constant notice pattern")
    });
    static GRADUATE: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"(?is)<font\b[^>]*>(.*?)</font>").expect("constant notice pattern")
    });
    static STUDENTS: LazyLock<Regex> =
        LazyLock::new(|| Regex::new(r"(?is)<a\b[^>]*>(.*?)</a>").expect("constant notice pattern"));
    static DATE: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"(?is)<(?:i|span)\b[^>]*>\s*([0-9]{4}[.-][0-9]{2}[.-][0-9]{2})\s*</(?:i|span)>")
            .expect("constant notice pattern")
    });
    static ARTICLE: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"^/info/[0-9]+/[0-9]+\.htm$").expect("constant notice pattern")
    });
    static JSP: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"^urltype=news\.NewsContentUrl&wbtreeid=[0-9]+&wbnewsid=[0-9]+$")
            .expect("constant notice pattern")
    });
    let title_pattern = match board {
        Academic => &*ACADEMIC,
        Graduate => &*GRADUATE,
        Students => &*STUDENTS,
        Sports => &*TITLE,
    };
    let base = url::Url::parse(crate::endpoints::notice_board(board)).expect("fixed board");
    let mut seen = std::collections::HashSet::new();
    let mut items = Vec::new();
    for row in ROW.captures_iter(html) {
        let row = &row[1];
        let Some(date) = capture(&DATE, row) else {
            continue;
        };
        let stamp = date.replace('.', "-");
        let published = chrono::NaiveDate::parse_from_str(&stamp, "%Y-%m-%d")
            .map_err(|_| AppError::changed())?;
        let title = plain(&capture(title_pattern, row).ok_or_else(AppError::changed)?);
        let raw = capture(&LINK, row).ok_or_else(AppError::changed)?;
        let link = base.join(&plain(&raw)).map_err(|_| AppError::changed())?;
        let article = ARTICLE.is_match(link.path()) && link.query().is_none();
        let detail = matches!(board, Graduate)
            && link.path() == "/content.jsp"
            && link.query().is_some_and(|q| JSP.is_match(q));
        if title.is_empty()
            || !same_origin(&base, &link)
            || link.fragment().is_some()
            || !(article || detail)
        {
            return Err(AppError::changed());
        }
        if seen.insert(link.to_string()) {
            items.push(Notice {
                title,
                summary: plain(&capture(&SUMMARY, row).unwrap_or_default()),
                published_at: published.to_string(),
                url: link.into(),
            });
        }
    }
    if items.is_empty() {
        return Err(AppError::changed());
    }
    Ok(items)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_validated_official_https_destinations_leave_the_provider() {
        let html = |link: &str| {
            format!(
                r#"<li><a href="{link}"><h3>合成通知</h3></a><div class="pub_date"><b>22</b><span>2026.10</span></div><p>合成摘要</p></li>"#
            )
        };
        let result = parse(&html("/info/1001/123.htm")).expect("official destination");
        assert_eq!(result[0].url, "https://news.buaa.edu.cn/info/1001/123.htm");
        assert!(parse(&html("https://other.invalid/info/123.htm")).is_err());
        assert!(parse(&html("http://news.buaa.edu.cn/info/1001/123.htm")).is_err());
    }
}

#[cfg(test)]
mod board_tests {
    use super::*;
    use ginkgo_domain::ports::Department::*;
    #[test]
    fn department_notices_validate_origin_date_and_board_layout() {
        for (board, row) in [
            (
                Academic,
                r#"<a href="../info/1016/1.htm"><h5>选课 &amp; 考试</h5><i>2026.12.18</i></a>"#,
            ),
            (
                Graduate,
                r#"<a href="../content.jsp?urltype=news.NewsContentUrl&amp;wbtreeid=1058&amp;wbnewsid=1"><font>英语测试</font><i>2026-12-18</i></a>"#,
            ),
            (
                Students,
                r#"<a href="../info/1029/1.htm">绿色通道</a><span>2026-12-18</span>"#,
            ),
            (
                Sports,
                r#"<a href="../../info/1116/1.htm"><span>2026.12.18</span><h3>体育课</h3><p>摘要</p></a>"#,
            ),
        ] {
            let html = format!("<li>{row}</li>");
            let rows = parse_department(board, &html.repeat(2)).unwrap();
            assert_eq!(rows.len(), 1);
            assert_eq!(rows[0].published_at, "2026-12-18");
            assert!(rows[0].url.starts_with("https://"));
            assert!(
                parse_department(board, &html.replace("2026", "0000").replace("18", "45")).is_err()
            );
            assert!(parse_department(board, "<html>login</html>").is_err());
        }
        for url in [
            "https://evil.invalid/info/1/2.htm",
            "https://x@tyb.buaa.edu.cn/info/1/2.htm",
            "/info/1/2.htm?token=secret",
            "//tyb.buaa.edu.cn:8443/info/1/2.htm",
            "/login",
        ] {
            let html =
                format!(r#"<li><a href="{url}"><span>2026.12.18</span><h3>体育课</h3></a></li>"#);
            assert!(parse_department(Sports, &html).is_err());
        }
    }
}
