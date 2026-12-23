use crate::{
    auth::session::Session,
    codecs::notices::{self, Notice},
    foundation::http::{HttpRequest, HttpTransport},
    AppError,
};
use ginkgo_domain::ports::Department;

async fn page<T: HttpTransport + Sync>(
    session: &Session<T>,
    url: &str,
) -> Result<String, AppError> {
    let mut request = HttpRequest::get(url).header("Accept", "text/html,application/xhtml+xml");
    request.response_limit = Some(1024 * 1024);
    let response = session.send_anonymous(request, session.route()).await?;
    if response.status != 200 || response.final_url != url {
        return Err(AppError::unavailable());
    }
    Ok(response.body)
}

pub async fn load<T: HttpTransport + Sync>(session: &Session<T>) -> Result<Vec<Notice>, AppError> {
    notices::parse(&page(session, crate::endpoints::NOTICE_PAGE.as_str()).await?)
}

pub async fn department<T: HttpTransport + Sync>(
    session: &Session<T>,
    board: Department,
) -> Result<Vec<Notice>, AppError> {
    let html = page(session, crate::endpoints::notice_board(board)).await?;
    notices::parse_department(board, &html)
}
