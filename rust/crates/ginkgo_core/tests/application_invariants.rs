//! Application-layer command contracts and write-safety invariants for Workspace<U>.
//! Compiles and executes without any HTTP, vault, or frozen upstream dependency.
use ginkgo_core::{
    application::{
        BhpanMutationSource, BhpanSource, CloudPrintMutationSource, CloudPrintSource, Workspace,
    },
    features::{
        bhpan::{
            BhpanDirListing, BhpanDirSize, BhpanDownloadBytes, BhpanItem, BhpanItemKind,
            BhpanQuota, BhpanReceivedShare, BhpanRootKind, BhpanScope, BhpanSearchResult,
        },
        cloud_print::{
            CloudPrintJob, CloudPrintOptions, CloudPrintPreview, CloudPrintStation,
            CLOUD_PRINT_FILE_LIMIT,
        },
        mutation::{MutationOutcome, MutationState},
    },
    AppError, ErrorCode,
};
use std::sync::{
    atomic::{AtomicUsize, Ordering},
    Arc,
};

struct RecordingCloudPrintPort {
    preview_calls: Arc<AtomicUsize>,
    upload_calls: Arc<AtomicUsize>,
    delete_calls: Arc<AtomicUsize>,
    upload_outcome: MutationState,
}

impl CloudPrintSource for RecordingCloudPrintPort {
    async fn load_cloud_print_jobs(&self) -> Result<Vec<CloudPrintJob>, AppError> {
        Ok(vec![])
    }

    async fn load_cloud_print_preview(
        &self,
        _job_id: &str,
        _raw_create_time: &str,
        _page: u32,
    ) -> Result<CloudPrintPreview, AppError> {
        self.preview_calls.fetch_add(1, Ordering::SeqCst);
        Ok(CloudPrintPreview {
            png_bytes: vec![0x89, 0x50, 0x4E, 0x47],
        })
    }

    async fn load_cloud_print_stations(&self) -> Result<Vec<CloudPrintStation>, AppError> {
        Ok(vec![])
    }
}

impl CloudPrintMutationSource for RecordingCloudPrintPort {
    async fn upload_cloud_print_file(
        &self,
        _name: &str,
        _bytes: Vec<u8>,
        _options: CloudPrintOptions,
    ) -> MutationOutcome {
        self.upload_calls.fetch_add(1, Ordering::SeqCst);
        match self.upload_outcome {
            MutationState::Accepted => {
                MutationOutcome::new(MutationState::Accepted, "合成上传成功")
            }
            MutationState::Uncertain => MutationOutcome::uncertain(),
            MutationState::Rejected => MutationOutcome::new(MutationState::Rejected, "合成拒绝"),
            MutationState::NotSubmitted => MutationOutcome::not_submitted("合成未提交"),
        }
    }

    async fn delete_cloud_print_job(&self, _job_id: &str) -> MutationOutcome {
        self.delete_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(MutationState::Accepted, "合成删除成功")
    }
}

fn new_port(
    upload_outcome: MutationState,
) -> (
    Workspace<RecordingCloudPrintPort>,
    Arc<AtomicUsize>,
    Arc<AtomicUsize>,
    Arc<AtomicUsize>,
) {
    let preview_calls = Arc::new(AtomicUsize::new(0));
    let upload_calls = Arc::new(AtomicUsize::new(0));
    let delete_calls = Arc::new(AtomicUsize::new(0));
    let workspace = Workspace::new(RecordingCloudPrintPort {
        preview_calls: preview_calls.clone(),
        upload_calls: upload_calls.clone(),
        delete_calls: delete_calls.clone(),
        upload_outcome,
    });
    (workspace, preview_calls, upload_calls, delete_calls)
}

#[tokio::test]
async fn cloud_print_upload_rejects_invalid_inputs_before_touching_upstream() {
    let (app, _, upload_calls, _) = new_port(MutationState::Accepted);

    // Empty file -> NotSubmitted, 0 upstream calls.
    let empty = app
        .upload_cloud_print_file("empty.pdf", vec![], CloudPrintOptions::default())
        .await;
    assert_eq!(empty.state, MutationState::NotSubmitted);

    // Oversized file (> 32 MiB) -> NotSubmitted, 0 upstream calls.
    let huge = app
        .upload_cloud_print_file(
            "huge.pdf",
            vec![0u8; CLOUD_PRINT_FILE_LIMIT + 1],
            CloudPrintOptions::default(),
        )
        .await;
    assert_eq!(huge.state, MutationState::NotSubmitted);

    // Disallowed file type -> NotSubmitted, 0 upstream calls.
    let exe = app
        .upload_cloud_print_file("bad.exe", vec![1, 2, 3], CloudPrintOptions::default())
        .await;
    assert_eq!(exe.state, MutationState::NotSubmitted);

    // Invalid custom page range for PDF -> NotSubmitted, 0 upstream calls.
    let bad_range = CloudPrintOptions {
        page_from: Some(5),
        page_to: Some(2),
        ..CloudPrintOptions::default()
    };
    let rejected_pdf = app
        .upload_cloud_print_file("doc.pdf", vec![1, 2, 3], bad_range)
        .await;
    assert_eq!(rejected_pdf.state, MutationState::NotSubmitted);
    assert_eq!(upload_calls.load(Ordering::SeqCst), 0);

    // Same stale page range is ignored for images, allowing single submission.
    let ok_image = app
        .upload_cloud_print_file("photo.jpg", vec![0xFF, 0xD8, 0xFF], bad_range)
        .await;
    assert_eq!(ok_image.state, MutationState::Accepted);
    assert_eq!(upload_calls.load(Ordering::SeqCst), 1);
}

#[tokio::test]
async fn cloud_print_uncertain_upload_never_auto_replays() {
    let (app, _, upload_calls, _) = new_port(MutationState::Uncertain);
    let outcome = app
        .upload_cloud_print_file(
            "paper.pdf",
            vec![0x25, 0x50, 0x44, 0x46],
            CloudPrintOptions::default(),
        )
        .await;
    assert_eq!(outcome.state, MutationState::Uncertain);
    assert_eq!(upload_calls.load(Ordering::SeqCst), 1);
}

#[tokio::test]
async fn cloud_print_preview_and_delete_reject_invalid_ids_and_zero_page() {
    let (app, preview_calls, _, delete_calls) = new_port(MutationState::Accepted);

    let bad_page = app.load_cloud_print_preview("1001", "20261217", 0).await;
    assert_eq!(bad_page.unwrap_err().code, ErrorCode::InvalidRequest);

    let bad_id = app.load_cloud_print_preview("../1001", "20261217", 1).await;
    assert_eq!(bad_id.unwrap_err().code, ErrorCode::InvalidRequest);
    assert_eq!(preview_calls.load(Ordering::SeqCst), 0);

    let ok_preview = app
        .load_cloud_print_preview("1001", "20261217", 1)
        .await
        .expect("valid preview");
    assert_eq!(ok_preview.png_bytes, vec![0x89, 0x50, 0x4E, 0x47]);
    assert_eq!(preview_calls.load(Ordering::SeqCst), 1);

    let bad_delete = app.delete_cloud_print_job("abc").await;
    assert_eq!(bad_delete.state, MutationState::NotSubmitted);
    assert_eq!(delete_calls.load(Ordering::SeqCst), 0);

    let ok_delete = app.delete_cloud_print_job("1001").await;
    assert_eq!(ok_delete.state, MutationState::Accepted);
    assert_eq!(delete_calls.load(Ordering::SeqCst), 1);
}

struct RecordingBhpanPort {
    read_calls: Arc<AtomicUsize>,
    write_calls: Arc<AtomicUsize>,
    write_outcome: MutationState,
}

impl BhpanSource for RecordingBhpanPort {
    async fn load_bhpan_quota(&self) -> Result<BhpanQuota, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(BhpanQuota {
            allocated_bytes: 200 * 1024 * 1024 * 1024,
            used_bytes: 40 * 1024 * 1024 * 1024,
        })
    }

    async fn load_bhpan_roots(&self, _kind: BhpanRootKind) -> Result<Vec<BhpanItem>, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(vec![])
    }

    async fn list_bhpan_dir(
        &self,
        _folder_id: &str,
        _scope: BhpanScope,
    ) -> Result<BhpanDirListing, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(BhpanDirListing {
            items: vec![],
            complete: true,
            total_hint: Some(0),
        })
    }

    async fn stat_bhpan_dir(
        &self,
        _folder_id: &str,
        _scope: BhpanScope,
    ) -> Result<BhpanDirSize, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(BhpanDirSize {
            folders: 0,
            files: 0,
            total_bytes: 0,
        })
    }

    async fn search_bhpan_files(
        &self,
        _query: &str,
        _scope_folder_id: Option<&str>,
    ) -> Result<BhpanSearchResult, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(BhpanSearchResult {
            hits: vec![],
            total: 0,
            has_more: false,
        })
    }

    async fn suggest_bhpan_name(&self, _parent_id: &str, name: &str) -> Result<String, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(format!("{name} (1)"))
    }

    async fn open_bhpan_share(
        &self,
        share_id: &str,
        _password: Option<&str>,
    ) -> Result<BhpanReceivedShare, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(BhpanReceivedShare {
            share_id: share_id.to_owned(),
            title: "合成分享".into(),
            root: BhpanItem {
                id: "gns://share-root".into(),
                name: "合成分享".into(),
                kind: BhpanItemKind::Folder,
                size_bytes: None,
                created_at: None,
                modified_at: None,
                scope: BhpanScope::ReceivedShare,
                parent_path: None,
                rev: None,
            },
            password_required: false,
            can_download: true,
            can_save: true,
            can_upload: false,
            expires_at: None,
        })
    }

    async fn download_bhpan_file(
        &self,
        _item_id: &str,
        _scope: BhpanScope,
    ) -> Result<BhpanDownloadBytes, AppError> {
        self.read_calls.fetch_add(1, Ordering::SeqCst);
        Ok(BhpanDownloadBytes {
            name: "sample.pdf".into(),
            bytes: b"%PDF-1.4".to_vec(),
        })
    }
}

impl BhpanMutationSource for RecordingBhpanPort {
    async fn create_bhpan_dir(&self, _parent_id: &str, _name: &str) -> MutationOutcome {
        self.write_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(self.write_outcome, "合成目录操作")
    }

    async fn rename_bhpan_item(
        &self,
        _item_id: &str,
        _kind: BhpanItemKind,
        _new_name: &str,
    ) -> MutationOutcome {
        self.write_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(self.write_outcome, "合成重命名")
    }

    async fn move_bhpan_item(
        &self,
        _item_id: &str,
        _kind: BhpanItemKind,
        _dest_parent_id: &str,
    ) -> MutationOutcome {
        self.write_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(self.write_outcome, "合成移动")
    }

    async fn copy_bhpan_item(
        &self,
        _item_id: &str,
        _kind: BhpanItemKind,
        _dest_parent_id: &str,
        _from_share: bool,
    ) -> MutationOutcome {
        self.write_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(self.write_outcome, "合成复制")
    }

    async fn delete_bhpan_item(&self, _item_id: &str, _kind: BhpanItemKind) -> MutationOutcome {
        self.write_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(self.write_outcome, "合成删除")
    }

    async fn upload_bhpan_file(
        &self,
        _parent_id: &str,
        _scope: BhpanScope,
        _name: &str,
        _bytes: Vec<u8>,
    ) -> MutationOutcome {
        self.write_calls.fetch_add(1, Ordering::SeqCst);
        MutationOutcome::new(self.write_outcome, "合成上传")
    }
}

#[tokio::test]
async fn bhpan_commands_short_circuit_invalid_inputs_and_never_replay_uncertain_writes() {
    let read_calls = Arc::new(AtomicUsize::new(0));
    let write_calls = Arc::new(AtomicUsize::new(0));
    let app = Workspace::new(RecordingBhpanPort {
        read_calls: read_calls.clone(),
        write_calls: write_calls.clone(),
        write_outcome: MutationState::Uncertain,
    });

    // Invalid reads fail locally with zero upstream calls.
    assert_eq!(
        app.list_bhpan_dir("bad id", BhpanScope::Personal)
            .await
            .unwrap_err()
            .code,
        ErrorCode::InvalidRequest
    );
    assert_eq!(
        app.search_bhpan_files("   ", None).await.unwrap_err().code,
        ErrorCode::InvalidRequest
    );
    assert_eq!(
        app.open_bhpan_share("../bad", None).await.unwrap_err().code,
        ErrorCode::InvalidRequest
    );
    assert_eq!(
        app.download_bhpan_file("gns://rec/1", BhpanScope::Recycle)
            .await
            .unwrap_err()
            .code,
        ErrorCode::InvalidRequest
    );
    assert_eq!(read_calls.load(Ordering::SeqCst), 0);

    // Invalid writes (bad names, self-move/copy, recycle upload) short-circuit locally.
    assert_eq!(
        app.create_bhpan_dir("gns://root", "a/b").await.state,
        MutationState::NotSubmitted
    );
    assert_eq!(
        app.rename_bhpan_item("gns://f1", BhpanItemKind::File, "..")
            .await
            .state,
        MutationState::NotSubmitted
    );
    assert_eq!(
        app.move_bhpan_item("gns://same", BhpanItemKind::Folder, "gns://same")
            .await
            .state,
        MutationState::NotSubmitted
    );
    assert_eq!(
        app.copy_bhpan_item("gns://same", BhpanItemKind::Folder, "gns://same", false)
            .await
            .state,
        MutationState::NotSubmitted
    );
    assert_eq!(
        app.upload_bhpan_file("gns://rec", BhpanScope::Recycle, "ok.pdf", vec![1, 2])
            .await
            .state,
        MutationState::NotSubmitted
    );
    assert_eq!(write_calls.load(Ordering::SeqCst), 0);

    // Valid upload returning Uncertain runs exactly once (no auto-retry).
    let uncertain = app
        .upload_bhpan_file("gns://root", BhpanScope::Personal, "notes.pdf", vec![1, 2])
        .await;
    assert_eq!(uncertain.state, MutationState::Uncertain);
    assert_eq!(write_calls.load(Ordering::SeqCst), 1);

    // Valid search trims whitespace and hits upstream once.
    assert!(app.search_bhpan_files("  讲义  ", None).await.is_ok());
    assert_eq!(read_calls.load(Ordering::SeqCst), 1);
}
