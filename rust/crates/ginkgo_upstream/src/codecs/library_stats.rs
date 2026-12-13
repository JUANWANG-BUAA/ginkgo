//! Public library occupancy and facility counts, API.md §5.5.
use crate::{codecs::html, AppError};
pub use ginkgo_domain::features::library_stats::*;
use regex::Regex;
use std::sync::LazyLock;

static CAMPUSES: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(
        r#"(?is)<img\b[^>]*\bsrc=["'][^"']*/more/custom/t_(xylxq|shxq)\.png[^"']*["'][^>]*>"#,
    )
    .expect("constant regex")
});
static LIST: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r"(?is)<li\b[^>]*>(.*?)</li>").expect("constant regex"));
static PEOPLE: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r"图书馆\s*(\d+)\s*人").expect("constant regex"));
static ROOMS: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r"(特色阅览室.*?)\s*(\d+)\s*人").expect("constant regex"));
static SEATS: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(r"预约座位\s*空闲\s*(\d+)\s*座\s*/\s*总计\s*(\d+)\s*座").expect("constant regex")
});
static STUDY_ROOMS: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(r"研讨间\s*空闲\s*(\d+)\s*间\s*/\s*总计\s*(\d+)\s*间").expect("constant regex")
});
static LOCKERS: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(r"寄存柜\s*空闲\s*(\d+)\s*个\s*/\s*总计\s*(\d+)\s*个").expect("constant regex")
});

fn integer(value: &str) -> Result<i32, AppError> {
    value.parse().map_err(|_| AppError::changed())
}
fn pair(name: &str, pattern: &Regex, items: &[String]) -> Result<Option<CountPair>, AppError> {
    let relevant: Vec<_> = items.iter().filter(|item| item.contains(name)).collect();
    if relevant.is_empty() {
        return Ok(None);
    }
    for item in relevant {
        if let Some(captures) = pattern.captures(item) {
            let available = integer(&captures[1])?;
            let total = integer(&captures[2])?;
            if available > total {
                return Err(AppError::changed());
            }
            return Ok(Some(CountPair { available, total }));
        }
    }
    Err(AppError::changed())
}
pub fn parse(html_doc: &str) -> Result<Vec<CampusStats>, AppError> {
    let headings: Vec<_> = CAMPUSES.captures_iter(html_doc).collect();
    if headings.len() != 2 {
        return Err(AppError::changed());
    }
    let mut result = Vec::new();
    for (index, heading) in headings.iter().enumerate() {
        let id = &heading[1];
        if result.iter().any(|campus: &CampusStats| campus.id == id) {
            return Err(AppError::changed());
        }
        let begin = heading.get(0).ok_or_else(AppError::changed)?.start();
        let end = headings
            .get(index + 1)
            .and_then(|h| h.get(0))
            .map_or(html_doc.len(), |m| m.start());
        let items: Vec<String> = LIST
            .captures_iter(&html_doc[begin..end])
            .map(|m| html::strip_tags_and_decode(&m[1], ""))
            .collect();
        let people = items
            .iter()
            .find_map(|item| PEOPLE.captures(item))
            .ok_or_else(AppError::changed)?;
        let reading_rooms = items
            .iter()
            .filter(|item| item.starts_with("特色阅览室"))
            .map(|item| {
                let captures = ROOMS.captures(item).ok_or_else(AppError::changed)?;
                Ok(ReadingRoom {
                    name: captures[1].trim().to_owned(),
                    people: integer(&captures[2])?,
                })
            })
            .collect::<Result<Vec<_>, AppError>>()?;
        result.push(CampusStats {
            id: id.to_owned(),
            name: if id == "xylxq" {
                "学院路校区"
            } else {
                "沙河校区"
            }
            .into(),
            people: integer(&people[1])?,
            reading_rooms,
            seats: pair("预约座位", &SEATS, &items)?,
            study_rooms: pair("研讨间", &STUDY_ROOMS, &items)?,
            lockers: pair("寄存柜", &LOCKERS, &items)?,
        });
    }
    Ok(result)
}
