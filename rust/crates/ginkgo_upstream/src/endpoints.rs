//! Official browser destinations supplied by the school integration.
pub(crate) const HOMEWORK_PORTAL: &str = "https://spoc.buaa.edu.cn/spocnew/";

use std::sync::LazyLock;
pub(crate) static NOTICE_PAGE: LazyLock<url::Url> = LazyLock::new(|| {
    url::Url::parse("https://news.buaa.edu.cn/tzgg.htm").expect("constant notice URL")
});

pub(crate) fn notice_board(board: ginkgo_domain::ports::Department) -> &'static str {
    use ginkgo_domain::ports::Department::*;
    match board {
        Academic => "https://jiaowu.buaa.edu.cn/tzgg/xszq.htm",
        Graduate => "https://graduate.buaa.edu.cn/syxw/tzgg.htm",
        Students => "https://xszx.buaa.edu.cn/xwgg/tzgg.htm",
        Sports => "https://tyb.buaa.edu.cn/xwdt/gggs/tzgg.htm",
    }
}
