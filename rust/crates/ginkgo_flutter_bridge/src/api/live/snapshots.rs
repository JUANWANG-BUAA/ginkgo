//! Account-bound learning snapshot archive export and import.
use super::*;

/// Transient archive bytes. Hosts must use explicitly opted-in encrypted storage.
pub struct LearningSnapshotResponse {
    pub bytes: Option<Vec<u8>>,
    pub failure: Option<FailureCode>,
}

pub struct SnapshotImportResponse {
    /// Count of snapshots actually merged, not the number offered.
    pub imported: Option<u32>,
    pub failure: Option<FailureCode>,
}

pub async fn export_learning_snapshots(expected_account: String) -> LearningSnapshotResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.export_learning_snapshots()
    })
    .await;
    match result {
        Ok(bytes) => LearningSnapshotResponse {
            bytes: Some(bytes),
            failure: None,
        },
        Err(e) => LearningSnapshotResponse {
            bytes: None,
            failure: Some(e.code.into()),
        },
    }
}

pub async fn import_learning_snapshots(
    expected_account: String,
    bytes: Vec<u8>,
) -> SnapshotImportResponse {
    // Import must not race a network command or session/cache invalidation.
    let result = with_session_write(|| async {
        let s = bound_service(&expected_account)?;
        s.import_learning_snapshots(&bytes)
    })
    .await;
    match result {
        Ok(imported) => SnapshotImportResponse {
            imported: Some(imported),
            failure: None,
        },
        Err(error) => SnapshotImportResponse {
            imported: None,
            failure: Some(error.code.into()),
        },
    }
}
