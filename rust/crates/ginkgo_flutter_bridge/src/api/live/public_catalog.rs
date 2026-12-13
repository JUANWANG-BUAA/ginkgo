//! Anonymous public catalog & campus shuttle timetable queries.
use super::*;

/// Public OPAC search (read-only, anonymous). Payload is the projected page.
pub struct BookHitDto {
    pub bib_id: String,
    pub title: String,
    pub author: String,
    pub publisher: String,
    pub year: String,
    pub callno: String,
    pub isbn: String,
    /// Reported copy availability, or `None` when the source stays silent.
    pub items_available: Option<i64>,
    pub item_count: Option<i64>,
}

pub struct BookPageDto {
    pub page: i64,
    pub page_size: i64,
    pub total: i64,
    pub actual_total: i64,
    pub items: Vec<BookHitDto>,
    /// True when the school reported more matches than this page returned.
    pub has_more: bool,
}

pub struct BookPageResponse {
    pub data: Option<BookPageDto>,
    pub failure: Option<FailureCode>,
}

pub struct ShuttleRunDto {
    pub index: String,
    pub time: String,
    pub capacity: String,
}

pub struct ShuttleSectionDto {
    pub label: String,
    pub left: Vec<ShuttleRunDto>,
    pub right: Vec<ShuttleRunDto>,
}

pub struct ShuttleTableDto {
    pub left: String,
    pub right: String,
    pub sections: Vec<ShuttleSectionDto>,
}

pub struct ShuttleTimetableDto {
    pub tables: Vec<ShuttleTableDto>,
    pub source: String,
    pub live_source: String,
}

pub struct ShuttleTimetableResponse {
    pub data: Option<ShuttleTimetableDto>,
    pub failure: Option<FailureCode>,
}

pub struct BookHoldingDto {
    pub call_no: String,
    pub bar_code: String,
    pub library: String,
    pub location: String,
    /// The school's own status text; never a local available/unavailable flag.
    pub status: String,
}

pub struct BookHoldingsResponse {
    pub data: Option<Vec<BookHoldingDto>>,
    pub failure: Option<FailureCode>,
}

/// Public OPAC search. Read-only, anonymous and bounded by the public service.
pub async fn load_library_books(
    query: String,
    page: i64,
    sort: String,
    descending: bool,
) -> BookPageResponse {
    let result =
        with_public_read(|public| public.search_library_books(query, page, sort, descending)).await;
    library_books_response(result)
}

fn library_books_response(
    result: Result<ginkgo_core::features::library_books::BookPage, AppError>,
) -> BookPageResponse {
    match result {
        Ok(page) => BookPageResponse {
            data: Some(BookPageDto {
                page: page.page,
                page_size: page.page_size,
                total: page.total,
                actual_total: page.actual_total,
                has_more: page.has_more,
                items: page
                    .items
                    .into_iter()
                    .map(|hit| BookHitDto {
                        bib_id: hit.bib_id,
                        title: hit.title,
                        author: hit.author,
                        publisher: hit.publisher,
                        year: hit.year,
                        callno: hit.callno,
                        isbn: hit.isbn,
                        items_available: hit.items_available,
                        item_count: hit.item_count,
                    })
                    .collect(),
            }),
            failure: None,
        },
        Err(error) => BookPageResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

/// Published shuttle timetable. Public page, no identity, no ticketing.
pub async fn load_shuttle_timetable() -> ShuttleTimetableResponse {
    let result = with_public_read(|public| public.load_shuttle_timetable()).await;
    shuttle_timetable_response(result)
}

fn shuttle_timetable_response(
    result: Result<ginkgo_core::features::shuttle::ShuttleTimetable, AppError>,
) -> ShuttleTimetableResponse {
    match result {
        Ok(timetable) => ShuttleTimetableResponse {
            data: Some(ShuttleTimetableDto {
                source: timetable.source,
                live_source: timetable.live_source,
                tables: timetable
                    .tables
                    .into_iter()
                    .map(|table| ShuttleTableDto {
                        left: table.left,
                        right: table.right,
                        sections: table
                            .sections
                            .into_iter()
                            .map(|section| ShuttleSectionDto {
                                label: section.label,
                                left: section.left.into_iter().map(shuttle_run_dto).collect(),
                                right: section.right.into_iter().map(shuttle_run_dto).collect(),
                            })
                            .collect(),
                    })
                    .collect(),
            }),
            failure: None,
        },
        Err(error) => ShuttleTimetableResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

fn shuttle_run_dto(run: ginkgo_core::features::shuttle::ShuttleRun) -> ShuttleRunDto {
    ShuttleRunDto {
        index: run.index,
        time: run.time,
        capacity: run.capacity,
    }
}

/// Public holdings for one bib id. The nested JSON string is decoded in Rust.
pub async fn load_library_holdings(bib_id: String) -> BookHoldingsResponse {
    let result = with_public_read(|public| public.load_book_holdings(bib_id)).await;
    book_holdings_response(result)
}

fn book_holdings_response(
    result: Result<Vec<ginkgo_core::features::library_books::BookHolding>, AppError>,
) -> BookHoldingsResponse {
    match result {
        Ok(rows) => BookHoldingsResponse {
            data: Some(
                rows.into_iter()
                    .map(|row| BookHoldingDto {
                        call_no: row.call_no,
                        bar_code: row.bar_code,
                        library: row.library,
                        location: row.location,
                        status: row.status,
                    })
                    .collect(),
            ),
            failure: None,
        },
        Err(error) => BookHoldingsResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn shuttle_timetable_crosses_as_a_typed_dto_with_both_directions() {
        use ginkgo_core::features::shuttle::{
            ShuttleRun, ShuttleSection, ShuttleTable, ShuttleTimetable,
        };
        let run = |index: &str, time: &str| ShuttleRun {
            index: index.into(),
            time: time.into(),
            capacity: "45".into(),
        };
        let timetable = ShuttleTimetable {
            source: "https://shuttle.example.invalid/synthetic".into(),
            live_source: "https://shuttle.example.invalid/live".into(),
            tables: vec![ShuttleTable {
                left: "去往沙河".into(),
                right: "去往学院路".into(),
                sections: vec![ShuttleSection {
                    label: "星期一至星期五".into(),
                    left: vec![run("1", "07:30")],
                    right: vec![run("1", "18:00")],
                }],
            }],
        };

        let response = shuttle_timetable_response(Ok(timetable));
        assert!(response.failure.is_none());
        let data = response.data.expect("timetable");
        assert_eq!(data.source, "https://shuttle.example.invalid/synthetic");
        assert_eq!(data.live_source, "https://shuttle.example.invalid/live");
        let table = &data.tables[0];
        assert_eq!((&*table.left, &*table.right), ("去往沙河", "去往学院路"));
        let section = &table.sections[0];
        assert_eq!(section.label, "星期一至星期五");
        // Both directions and the printed sequence number survive the crossing.
        assert_eq!(
            (&*section.left[0].index, &*section.left[0].time),
            ("1", "07:30")
        );
        assert_eq!(
            (&*section.right[0].time, &*section.right[0].capacity),
            ("18:00", "45")
        );

        let failed = shuttle_timetable_response(Err(AppError::unavailable()));
        assert!(failed.data.is_none());
        assert!(matches!(
            failed.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
    }

    #[test]
    fn holdings_keep_the_school_status_wording_and_a_typed_failure() {
        use ginkgo_core::features::library_books::BookHolding;
        let read = book_holdings_response(Ok(vec![BookHolding {
            call_no: "I247.5/1".into(),
            bar_code: "synthetic-barcode".into(),
            library: "学院路馆".into(),
            location: "三层".into(),
            status: "在架".into(),
        }]));
        let row = &read.data.expect("holdings")[0];
        assert_eq!(
            (&*row.call_no, &*row.bar_code),
            ("I247.5/1", "synthetic-barcode")
        );
        // The school's own wording crosses verbatim; no local availability flag.
        assert_eq!(
            (&*row.library, &*row.location, &*row.status),
            ("学院路馆", "三层", "在架")
        );

        let empty = book_holdings_response(Ok(vec![]));
        assert!(empty.data.expect("holdings").is_empty());

        let failed = book_holdings_response(Err(AppError::session_expired()));
        assert!(failed.data.is_none());
        assert!(matches!(failed.failure, Some(FailureCode::SessionExpired)));
    }

    #[test]
    fn book_page_keeps_absent_copy_counts_absent() {
        use ginkgo_core::features::library_books::{BookHit, BookPage};
        let page = library_books_response(Ok(BookPage {
            page: 1,
            page_size: 20,
            total: 1,
            actual_total: 1,
            has_more: false,
            items: vec![BookHit {
                bib_id: "syn-1".into(),
                title: "合成书目".into(),
                author: String::new(),
                publisher: "合成出版社".into(),
                year: "2026".into(),
                callno: "TP1/1".into(),
                isbn: String::new(),
                items_available: None,
                item_count: Some(2),
            }],
        }))
        .data
        .expect("page");
        assert_eq!(
            (page.page, page.page_size, page.total, page.has_more),
            (1, 20, 1, false)
        );
        let hit = &page.items[0];
        assert_eq!((&*hit.bib_id, &*hit.title), ("syn-1", "合成书目"));
        // The school stayed silent on availability, so it must not read as zero.
        assert!(hit.items_available.is_none());
        assert_eq!(hit.item_count, Some(2));
    }
}
