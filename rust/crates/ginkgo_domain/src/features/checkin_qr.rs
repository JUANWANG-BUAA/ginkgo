//! Sanitized check-in QR ticket value and re-exported QR matrix encoder.

pub use crate::foundation::qr::encode_qr_matrix;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CheckInQrTicket {
    pub course_id: String,
    pub fetched_at: String,
    pub refresh_seconds: u16,
    pub matrix_size: u16,
    /// Row-major dark/light modules of length `matrix_size * matrix_size` (excluding quiet zone).
    pub modules: Vec<bool>,
}
