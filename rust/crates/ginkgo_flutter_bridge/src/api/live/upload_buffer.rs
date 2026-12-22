//! Bounded, single-use staging for picked files. Dart reads the platform
//! provider in order. Only a complete, owner-bound buffer can reach a command.
use super::{
    bhpan::{upload_bhpan_file, BhpanScopeDto},
    cloud_print::{upload_cloud_print_file, CloudPrintOptionsDto},
    homework::{upload_homework_file, HomeworkUploadResponse},
    FailureCode, MutationResponse,
};
use ginkgo_core::features::bhpan::BHPAN_SINGLE_UPLOAD_MAX_BYTES;

const MAX_CHUNK: usize = 512 * 1024;
// Spare capacity for the existing multipart header and trailer. This does
// not change the product file limit or impose a new limit on form fields.
const FORM_RESERVE: usize = 16 * 1024;

#[flutter_rust_bridge::frb(opaque)]
pub struct UploadBuffer {
    owner: String,
    size: usize,
    bytes: Option<Vec<u8>>,
}

pub fn start_upload_buffer(expected_account: String, size: u32) -> Result<UploadBuffer, String> {
    if expected_account.trim().is_empty()
        || size == 0
        || u64::from(size) > BHPAN_SINGLE_UPLOAD_MAX_BYTES
    {
        return Err("无效的上传请求".into());
    }
    let size = size as usize;
    let mut bytes = Vec::new();
    bytes
        .try_reserve_exact(size + FORM_RESERVE)
        .map_err(|_| "可用内存不足")?;
    Ok(UploadBuffer {
        owner: expected_account,
        size,
        bytes: Some(bytes),
    })
}

/// Invalid or repeated chunks invalidate the whole buffer. No replays.
pub fn append_upload_chunk(buffer: &mut UploadBuffer, offset: u32, chunk: Vec<u8>) -> bool {
    let Some(bytes) = buffer.bytes.as_mut() else {
        return false;
    };
    if bytes.len() != offset as usize
        || chunk.is_empty()
        || chunk.len() > MAX_CHUNK
        || chunk.len() > buffer.size - bytes.len()
    {
        buffer.bytes = None;
        return false;
    }
    bytes.extend_from_slice(&chunk);
    true
}

fn finish(buffer: UploadBuffer, owner: &str) -> Option<Vec<u8>> {
    buffer
        .bytes
        .filter(|b| buffer.owner == owner && b.len() == buffer.size)
}

fn invalid() -> MutationResponse {
    MutationResponse {
        state: "notSubmitted".into(),
        message: "文件不完整或账号已变化，请重新选择".into(),
    }
}

pub async fn upload_buffer_to_bhpan(
    expected_account: String,
    parent_id: String,
    scope: BhpanScopeDto,
    name: String,
    buffer: UploadBuffer,
) -> MutationResponse {
    let Some(bytes) = finish(buffer, &expected_account) else {
        return invalid();
    };
    upload_bhpan_file(expected_account, parent_id, scope, name, bytes).await
}

pub async fn upload_buffer_to_cloud_print(
    expected_account: String,
    name: String,
    buffer: UploadBuffer,
    options: CloudPrintOptionsDto,
) -> MutationResponse {
    let Some(bytes) = finish(buffer, &expected_account) else {
        return invalid();
    };
    upload_cloud_print_file(expected_account, name, bytes, options).await
}

pub async fn upload_buffer_to_homework(
    expected_account: String,
    assignment_id: String,
    name: String,
    buffer: UploadBuffer,
) -> HomeworkUploadResponse {
    let Some(bytes) = finish(buffer, &expected_account) else {
        return HomeworkUploadResponse {
            data: None,
            failure: Some(FailureCode::InvalidRequest),
        };
    };
    upload_homework_file(expected_account, assignment_id, name, bytes).await
}

#[cfg(test)]
mod tests {
    use super::*;

    fn new_buffer() -> UploadBuffer {
        start_upload_buffer("A".into(), 5).expect("valid test buffer")
    }

    #[test]
    fn complete_buffer_moves_without_a_file_copy() {
        let mut buffer = new_buffer();
        let original = buffer.bytes.as_ref().expect("allocated").as_ptr();
        assert!(append_upload_chunk(&mut buffer, 0, vec![0, 255, 1]));
        assert!(append_upload_chunk(&mut buffer, 3, vec![2, 3]));
        let bytes = finish(buffer, "A").expect("complete file");
        assert_eq!(bytes, [0, 255, 1, 2, 3]);
        assert_eq!(bytes.as_ptr(), original);
        assert!(bytes.capacity() >= bytes.len() + FORM_RESERVE);
    }

    #[test]
    fn mismatched_owner_length_and_out_of_order_data_cannot_be_sent() {
        assert!(start_upload_buffer(" ".into(), 5).is_err());
        assert!(start_upload_buffer("A".into(), 0).is_err());
        assert!(start_upload_buffer("A".into(), 100 * 1024 * 1024 + 1).is_err());
        assert!(finish(new_buffer(), "A").is_none());
        let mut b = new_buffer();
        assert!(append_upload_chunk(&mut b, 0, vec![0; 5]));
        assert!(finish(b, "B").is_none());
        for (offset, n) in [(0, 1), (2, 1), (1, 0), (1, 5)] {
            let mut b = new_buffer();
            assert!(append_upload_chunk(&mut b, 0, vec![0]));
            assert!(!append_upload_chunk(&mut b, offset, vec![1; n]));
            assert!(!append_upload_chunk(&mut b, 1, vec![2; 4]));
            assert!(finish(b, "A").is_none());
        }
        let mut b = start_upload_buffer("A".into(), (MAX_CHUNK + 1) as u32).expect("valid size");
        assert!(!append_upload_chunk(&mut b, 0, vec![0; MAX_CHUNK + 1]));
    }
}
