//! Account-bound private library loan queries.
use super::*;

/// Public website metadata only. Does not initialize an authenticated session.
#[flutter_rust_bridge::frb(sync)]
pub fn library_loans_portal_url() -> String {
    ginkgo_runtime::library_loans_portal_url()
}

/// Explicit private read, scoped to the caller's account. No disk cache or writes.
pub struct LibraryLoanDto {
    pub id: String,
    pub title: Option<String>,
    pub author: Option<String>,
    pub call_number: Option<String>,
    pub borrowed_at: Option<String>,
    pub due_at: Option<String>,
}

pub struct LibraryLoanPageDto {
    pub items: Vec<LibraryLoanDto>,
    pub page: u32,
    pub total: u32,
    pub has_more: bool,
}

pub struct LibraryLoansResponse {
    pub data: Option<LibraryLoanPageDto>,
    pub failure: Option<FailureCode>,
}

pub async fn load_library_loans(expected_account: String, page: u32) -> LibraryLoansResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_library_loans(page).await
    })
    .await;
    library_loans_response(result)
}

fn library_loans_response(
    result: Result<ginkgo_core::features::library_loans::LibraryLoanPage, AppError>,
) -> LibraryLoansResponse {
    match result {
        Ok(page) => LibraryLoansResponse {
            data: Some(LibraryLoanPageDto {
                page: page.page,
                total: page.total,
                has_more: page.has_more,
                items: page
                    .items
                    .into_iter()
                    .map(|loan| LibraryLoanDto {
                        id: loan.id,
                        title: loan.title,
                        author: loan.author,
                        call_number: loan.call_number,
                        borrowed_at: loan.borrowed_at,
                        due_at: loan.due_at,
                    })
                    .collect(),
            }),
            failure: None,
        },
        Err(error) => LibraryLoansResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn loans_keep_optional_school_fields_and_paging_flags() {
        use ginkgo_core::features::library_loans::{LibraryLoan, LibraryLoanPage};
        let page = library_loans_response(Ok(LibraryLoanPage {
            items: vec![LibraryLoan {
                id: "loan-1".into(),
                title: Some("合成书名".into()),
                author: None,
                call_number: Some("TP1/1".into()),
                borrowed_at: Some("2026-10-01".into()),
                due_at: None,
            }],
            page: 2,
            total: 7,
            has_more: true,
        }))
        .data
        .expect("loans");
        assert_eq!((page.page, page.total, page.has_more), (2, 7, true));
        let loan = &page.items[0];
        assert_eq!(
            (&*loan.id, loan.title.as_deref()),
            ("loan-1", Some("合成书名"))
        );
        // A field the school did not disclose stays absent, never guessed.
        assert!(loan.author.is_none());
        assert!(loan.due_at.is_none());
        assert_eq!(loan.call_number.as_deref(), Some("TP1/1"));
    }
}
