pub(crate) mod gateway;
pub(crate) mod headers;
pub(crate) mod redirect_chain;
pub mod spoc_auth;

pub mod bhpan_http;
pub mod bykc_http;
pub mod campus_activities_http;
pub mod campus_card_http;
pub mod career_http;
pub mod checkin_http;
pub mod classroom_http;
pub mod cloud_print_http;
pub mod grades_http;
pub mod graduate_schedule_http;
pub mod homework_http;
pub mod library_http;
#[cfg(feature = "network")]
pub mod reqwest_transport;
pub mod schedule_http;
mod upload_body;

pub mod graduate_http;

pub mod cgyy_http;
pub mod notices_http;
pub mod student_services;

pub mod library_books_http;
pub mod library_loans_http;
pub mod library_stats_http;
pub mod shuttle_http;

pub mod updates_http;

pub mod homework_files_http;

pub mod evaluation_http;
pub mod exercise_http;
pub mod finance_http;
pub mod learning;
pub mod network_account_http;
