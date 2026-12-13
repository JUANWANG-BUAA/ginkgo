//! Feature implementation behind the stable live API.
use super::*;

static HOMEWORK_READ_GATE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

pub(super) async fn load_homework(force_refresh: bool) -> crate::api::mirror::HomeworkResponse {
    let result = with_session_read_service(|service| async move {
        let _coalesce = if !force_refresh {
            try_coalesce(&HOMEWORK_READ_GATE).await
        } else {
            None
        };
        service.load_homework(force_refresh).await
    })
    .await;
    homework_response(result)
}

pub(super) fn homework_response(
    result: Result<ginkgo_core::application::HomeworkOutcome, AppError>,
) -> crate::api::mirror::HomeworkResponse {
    use crate::api::mirror::HomeworkResponse;
    match result {
        Ok(outcome) => HomeworkResponse {
            fetched_at: Some(outcome.fetched_at),
            roles_complete: Some(outcome.data.roles_complete),
            term_name: outcome.data.term_name,
            term_code: outcome.data.term_code,
            items: outcome
                .data
                .items
                .into_iter()
                .map(crate::api::dto_mappers::homework_item)
                .collect(),
            failure_detail: outcome.failure.as_ref().and_then(|e| e.detail.clone()),
            failure: outcome.failure.map(|e| e.code.into()),
        },
        Err(error) => crate::api::dto_mappers::homework_failure(&error),
    }
}

pub(super) async fn load_homework_detail(
    assignment_id: String,
    force_refresh: bool,
) -> HomeworkDetailResponse {
    let result = with_session_read_service(|service| {
        service.load_homework_detail(&assignment_id, force_refresh)
    })
    .await;
    homework_detail_response(result)
}

fn homework_detail_response(
    result: Result<ginkgo_core::application::HomeworkDetailOutcome, AppError>,
) -> HomeworkDetailResponse {
    match result {
        Ok(outcome) => HomeworkDetailResponse {
            source_url: outcome.data.source_url,
            content: outcome.data.content,
            published_at: outcome.data.published_at,
            due_at: outcome.data.due_at,
            score: outcome.data.score,
            submitted_at: outcome.data.submitted_at,
            status: match outcome.data.status {
                ginkgo_core::features::homework::HomeworkStatus::Pending => "待完成".into(),
                ginkgo_core::features::homework::HomeworkStatus::Submitted => "已提交".into(),
                ginkgo_core::features::homework::HomeworkStatus::Unknown => "待确认".into(),
            },
            stale: outcome.stale,
            failure: outcome.failure.map(|e| e.code.into()),
        },
        Err(error) => HomeworkDetailResponse {
            source_url: None,
            content: None,
            published_at: None,
            due_at: None,
            score: None,
            submitted_at: None,
            status: "待确认".into(),
            stale: false,
            failure: Some(error.code.into()),
        },
    }
}

static FILE_WRITE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

fn workspace_dto(workspace: ginkgo_core::application::HomeworkWorkspace) -> HomeworkWorkspaceDto {
    HomeworkWorkspaceDto {
        assignment_id: workspace.assignment_id,
        allowed_methods: workspace.allowed_methods,
        allowed_extensions: workspace.allowed_extensions,
        submission_limit: workspace.submission_limit,
        submitted_count: workspace.submitted_count,
        returned: workspace.returned,
        submitted_text: workspace.submitted_text,
        feedback: workspace.feedback,
        attachments: workspace
            .attachments
            .into_iter()
            .map(|a| HomeworkAttachmentDto {
                id: a.id,
                name: a.name,
                kind: a.kind,
            })
            .collect(),
        can_submit_file: workspace.can_submit_file,
        blocked_reason: workspace.blocked_reason,
        // The 20 MB cap upstream guarantees the widening is lossless.
        file_limit_bytes: i64::try_from(workspace.file_limit_bytes).unwrap_or(i64::MAX),
    }
}

fn capability_dto(
    evidence: ginkgo_core::application::HomeworkCapabilityEvidence,
) -> HomeworkCapabilityEvidenceDto {
    HomeworkCapabilityEvidenceDto {
        capability: evidence.capability,
        state: match evidence.state {
            ginkgo_core::application::HomeworkCapabilityState::Available => {
                HomeworkCapabilityStateDto::Available
            }
            ginkgo_core::application::HomeworkCapabilityState::Unknown => {
                HomeworkCapabilityStateDto::Unknown
            }
            ginkgo_core::application::HomeworkCapabilityState::Unsupported => {
                HomeworkCapabilityStateDto::Unsupported
            }
            ginkgo_core::application::HomeworkCapabilityState::ProtocolChanged => {
                HomeworkCapabilityStateDto::ProtocolChanged
            }
            ginkgo_core::application::HomeworkCapabilityState::TempUnavailable => {
                HomeworkCapabilityStateDto::TempUnavailable
            }
            ginkgo_core::application::HomeworkCapabilityState::AuthRequired => {
                HomeworkCapabilityStateDto::AuthRequired
            }
        },
        reason: evidence.reason,
        evidence: evidence.evidence,
    }
}
pub(super) async fn file_workspace(expected: String, id: String) -> HomeworkFileWorkspaceResponse {
    file_workspace_response(
        with_session_read(|| async {
            let s = bound_service(&expected)?;
            s.homework_workspace(&id).await
        })
        .await,
    )
}

fn file_workspace_response(
    result: Result<ginkgo_core::application::HomeworkWorkspace, AppError>,
) -> HomeworkFileWorkspaceResponse {
    let (data, failure) = split_result(result);
    HomeworkFileWorkspaceResponse {
        data: data.map(workspace_dto),
        failure,
    }
}
pub(super) async fn upload_file(
    expected: String,
    id: String,
    name: String,
    bytes: Vec<u8>,
) -> HomeworkUploadResponse {
    let Ok(_write) = FILE_WRITE.try_lock() else {
        // A second upload while one is in flight is a local backstop.
        return HomeworkUploadResponse {
            data: None,
            failure: Some(FailureCode::InvalidRequest),
        };
    };
    upload_response(
        with_session_read_in(std::time::Duration::from_secs(180), || async {
            let s = bound_service(&expected)?;
            s.upload_homework_file(&id, &name, bytes).await
        })
        .await,
    )
}

fn upload_response(
    result: Result<ginkgo_core::application::HomeworkUploadReceipt, AppError>,
) -> HomeworkUploadResponse {
    let (data, failure) = split_result(result);
    HomeworkUploadResponse {
        data: data.map(|receipt| HomeworkUploadReceiptDto {
            handle: receipt.handle,
            file_name: receipt.file_name,
            // The 20 MB cap upstream guarantees the widening is lossless.
            size: i64::try_from(receipt.size).unwrap_or(i64::MAX),
        }),
        failure,
    }
}

fn map_submit_outcome(
    outcome: SubmitOutcome<ginkgo_core::features::mutation::MutationOutcome>,
) -> ginkgo_core::features::mutation::MutationOutcome {
    use ginkgo_core::features::mutation::MutationOutcome;
    match outcome {
        SubmitOutcome::Completed(outcome) => outcome,
        SubmitOutcome::GateTimeout => {
            MutationOutcome::not_submitted("当前会话忙，未提交作业，请稍后重试")
        }
        SubmitOutcome::InFlightTimeout => MutationOutcome::uncertain(),
    }
}

pub(super) async fn submit_file(
    expected: String,
    handle: String,
    confirmed: bool,
    reconcile: bool,
) -> MutationResponse {
    let Ok(_write) = FILE_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "作业操作处理中，请勿重复提交".into(),
        };
    };
    let outcome = with_session_submit(|| async {
        match bound_service(&expected) {
            Ok(s) => {
                if reconcile {
                    s.reconcile_homework_file(&handle).await
                } else {
                    s.submit_homework_file(&handle, confirmed).await
                }
            }
            Err(_) => ginkgo_core::features::mutation::MutationOutcome::not_submitted(
                "账号已变化，未提交",
            ),
        }
    })
    .await;
    mutation_response(map_submit_outcome(outcome))
}
pub(super) async fn download_file(
    expected: String,
    id: String,
    attachment: String,
) -> HomeworkFileDownloadResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected)?;
        s.download_homework_file(&id, &attachment).await
    })
    .await;
    match result {
        Ok(file) => HomeworkFileDownloadResponse {
            name: Some(file.name),
            bytes: Some(file.bytes),
            failure: None,
        },
        Err(e) => HomeworkFileDownloadResponse {
            name: None,
            bytes: None,
            failure: Some(e.code.into()),
        },
    }
}

pub(super) async fn configure_recovery(expected: String, root: String) -> HomeworkRecoveryResponse {
    let Ok(_write) = tokio::time::timeout(GATE_BUDGET, FILE_WRITE.lock()).await else {
        return HomeworkRecoveryResponse {
            configured: None,
            failure: Some(FailureCode::ServiceUnavailable),
        };
    };
    let (data, failure) = split_result(
        with_session_read(|| async {
            let s = bound_service(&expected)?;
            tokio::task::spawn_blocking(move || s.configure_homework_recovery(&root))
                .await
                .map_err(|_| AppError::unavailable())?
        })
        .await,
    );
    HomeworkRecoveryResponse {
        configured: data.map(|()| true),
        failure,
    }
}
pub(super) async fn pending_submissions(
    expected: String,
    assignment: Option<String>,
) -> HomeworkPendingResponse {
    let (data, failure) = split_result(
        with_session_read(|| async {
            let s = bound_service(&expected)?;
            let mut items = s.pending_homework_submissions().await?;
            if let Some(id) = assignment {
                items.retain(|item| item.assignment_id == id);
            }
            Ok(items)
        })
        .await,
    );
    HomeworkPendingResponse {
        data: data.map(|items| {
            items
                .into_iter()
                .map(|item| HomeworkPendingSubmissionDto {
                    handle: item.handle,
                    assignment_id: item.assignment_id,
                    file_name: item.file_name,
                    size: i64::try_from(item.size).unwrap_or(i64::MAX),
                })
                .collect()
        }),
        failure,
    }
}
pub(super) async fn capabilities(expected: String, id: String) -> HomeworkCapabilitiesResponse {
    capabilities_response(
        with_session_read(|| async {
            let s = bound_service(&expected)?;
            Ok(s.homework_capabilities(&id).await)
        })
        .await,
    )
}

fn capabilities_response(
    result: Result<Vec<ginkgo_core::application::HomeworkCapabilityEvidence>, AppError>,
) -> HomeworkCapabilitiesResponse {
    let (data, failure) = split_result(result);
    HomeworkCapabilitiesResponse {
        data: data.map(|rows| rows.into_iter().map(capability_dto).collect()),
        failure,
    }
}

#[cfg(test)]
mod homework_file_tests {
    use super::*;

    #[test]
    fn workspace_keeps_undisclosed_counts_absent_and_attachments_typed() {
        use ginkgo_core::application::{
            HomeworkAttachment, HomeworkCapabilityEvidence, HomeworkCapabilityState,
            HomeworkWorkspace,
        };
        let response = file_workspace_response(Ok(HomeworkWorkspace {
            assignment_id: "syn-1".into(),
            allowed_methods: vec!["file".into()],
            allowed_extensions: vec!["pdf".into()],
            submission_limit: None,
            submitted_count: None,
            returned: false,
            submitted_text: None,
            feedback: None,
            attachments: vec![HomeworkAttachment {
                id: "teacher".into(),
                name: "合成作业要求.txt".into(),
                kind: "teacher".into(),
            }],
            can_submit_file: true,
            blocked_reason: None,
            file_limit_bytes: 20 * 1024 * 1024,
        }))
        .data
        .expect("workspace");
        assert_eq!(response.assignment_id, "syn-1");
        assert_eq!(response.allowed_methods, vec!["file".to_string()]);
        // The school stayed silent on limits and counts: absent, not zero.
        assert!(response.submission_limit.is_none());
        assert!(response.submitted_count.is_none());
        assert_eq!(response.attachments[0].name, "合成作业要求.txt");
        assert!(response.can_submit_file);

        // Capability evidence keeps its diagnostic wording verbatim.
        let capabilities = capabilities_response(Ok(vec![HomeworkCapabilityEvidence {
            capability: "fileSubmit".into(),
            state: HomeworkCapabilityState::Unknown,
            reason: "此适配器未提供作业能力诊断".into(),
            evidence: "adapterNotProvided".into(),
        }]))
        .data
        .expect("capabilities");
        let evidence = &capabilities[0];
        assert_eq!(evidence.reason, "此适配器未提供作业能力诊断");
        assert_eq!(evidence.evidence, "adapterNotProvided");
    }

    #[test]
    fn upload_receipt_crosses_with_a_lossless_size() {
        use ginkgo_core::application::HomeworkUploadReceipt;
        let response = upload_response(Ok(HomeworkUploadReceipt {
            handle: "handle-1".into(),
            file_name: "合成.pdf".into(),
            size: 20 * 1024 * 1024,
        }))
        .data
        .expect("receipt");
        assert_eq!(
            (&*response.handle, &*response.file_name),
            ("handle-1", "合成.pdf")
        );
        assert_eq!(response.size, 20 * 1024 * 1024);
    }

    #[test]
    fn homework_detail_uses_outcome_stale_flag_not_failure_presence() {
        use ginkgo_core::application::HomeworkDetailOutcome;
        use ginkgo_core::features::homework::{HomeworkDetail, HomeworkStatus};
        let fresh_with_warning = homework_detail_response(Ok(HomeworkDetailOutcome {
            data: HomeworkDetail {
                source_url: None,
                content: Some("合成内容".into()),
                published_at: None,
                due_at: None,
                score: None,
                status: HomeworkStatus::Pending,
                status_detail: None,
                submitted_at: None,
            },
            fetched_at: "2026-11-23T12:00:00+08:00".into(),
            from_cache: false,
            stale: false,
            failure: Some(AppError::unavailable()),
        }));
        assert!(
            !fresh_with_warning.stale,
            "stale must reflect outcome.stale rather than failure.is_some()"
        );
        assert!(matches!(
            fresh_with_warning.failure,
            Some(FailureCode::ServiceUnavailable)
        ));

        let stale_without_failure = homework_detail_response(Ok(HomeworkDetailOutcome {
            data: HomeworkDetail {
                source_url: None,
                content: Some("旧内容".into()),
                published_at: None,
                due_at: None,
                score: None,
                status: HomeworkStatus::Submitted,
                status_detail: None,
                submitted_at: None,
            },
            fetched_at: "2026-11-23T11:00:00+08:00".into(),
            from_cache: true,
            stale: true,
            failure: None,
        }));
        assert!(stale_without_failure.stale);
        assert!(stale_without_failure.failure.is_none());
    }

    #[tokio::test(start_paused = true)]
    async fn submit_file_distinguishes_gate_timeout_from_in_flight_timeout() {
        let _serial = TEST_GATE.lock().await;
        let write = SESSION_ACCESS.write().await;
        let queued = submit_file("sy2501001".into(), "handle-1".into(), true, false).await;
        assert_eq!(
            queued.state, "notSubmitted",
            "local gate timeout before HTTP must never falsely report uncertain"
        );
        drop(write);

        let in_flight = mutation_response(map_submit_outcome(SubmitOutcome::InFlightTimeout));
        assert_eq!(in_flight.state, "uncertain");
    }

    #[tokio::test(start_paused = true)]
    async fn configure_recovery_times_out_on_contended_file_write_gate_instead_of_hanging() {
        let held = FILE_WRITE.lock().await;
        let started = tokio::time::Instant::now();
        let response = configure_recovery("sy2501001".into(), "/tmp/ginkgo-unused".into()).await;
        assert!(response.configured.is_none());
        assert!(matches!(
            response.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        assert_eq!(started.elapsed(), GATE_BUDGET);
        drop(held);
    }

    #[tokio::test(start_paused = true)]
    async fn homework_coalescing_gate_times_out_instead_of_waiting_forever() {
        let held = HOMEWORK_READ_GATE.lock().await;
        let started = tokio::time::Instant::now();
        assert!(
            try_coalesce(&HOMEWORK_READ_GATE).await.is_none(),
            "stalled peer must not block homework coalescing indefinitely"
        );
        assert_eq!(started.elapsed(), std::time::Duration::from_secs(3));
        drop(held);
        assert!(
            try_coalesce(&HOMEWORK_READ_GATE).await.is_some(),
            "uncontended homework read acquires coalescing gate immediately"
        );
    }
}
