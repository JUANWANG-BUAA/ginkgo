//! Account-bound learning snapshot archive export and import.
use super::*;

pub(super) async fn export_learning_snapshots(expected: String) -> LearningSnapshotResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected)?;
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

pub(super) async fn import_learning_snapshots(
    expected: String,
    bytes: Vec<u8>,
) -> SnapshotImportResponse {
    // Import must not race a network command or session/cache invalidation.
    let result = with_session_write(|| async {
        let s = bound_service(&expected)?;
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
