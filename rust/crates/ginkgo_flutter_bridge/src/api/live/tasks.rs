//! Account-isolated local task CRUD behind the stable live API.
use super::*;

pub struct LocalTaskDto {
    pub id: String,
    pub title: String,
    /// Empty means no deadline; a calendar date stays a date.
    pub due: String,
    pub completed: bool,
    /// Set only for a historical record linked to a school assignment.
    pub source_assignment_id: Option<String>,
}

pub struct LocalTasksResponse {
    pub data: Option<Vec<LocalTaskDto>>,
    pub failure: Option<FailureCode>,
}

/// Local CRUD only. Account identity comes from Rust, never a Dart-supplied identifier.
pub async fn edit_tasks(
    root: String,
    demo: bool,
    action: String,
    id: Option<String>,
    title: Option<String>,
    due: Option<String>,
    completed: Option<bool>,
) -> LocalTasksResponse {
    // Local CRUD waits for the session gate instead of failing while a login
    // holds the write lock: the command is queued, never silently dropped.
    // The gate wait and the write are both bounded, so the command always
    // terminates even if the disk stalls.
    let result = with_session_read(|| async {
        // The account namespace comes from the authenticated Rust session, never
        // from a Dart-supplied identifier.
        let account = if demo {
            "ginkgo-isolated-demo".to_owned()
        } else {
            let service = service()?;
            match service.status().account.clone() {
                Some(account) => account,
                None => return Err(AppError::session_expired()),
            }
        };
        // Local storage does blocking fsync work; keep it off the async worker so a
        // large 待办 file cannot stall other commands.
        tokio::task::spawn_blocking(move || {
            let command = ginkgo_core::application::tasks_service::TaskCommand::parse(
                &action,
                id.as_deref(),
                title.as_deref(),
                due.as_deref(),
                completed,
            )?;
            ginkgo_core::application::tasks_service::execute(
                std::path::Path::new(&root),
                &account,
                command,
            )
        })
        .await
        .unwrap_or_else(|_| Err(AppError::unavailable()))
    })
    .await;
    local_tasks_response(result)
}

fn local_tasks_response(
    result: Result<Vec<ginkgo_core::features::tasks::Task>, AppError>,
) -> LocalTasksResponse {
    match result {
        Ok(tasks) => LocalTasksResponse {
            data: Some(
                tasks
                    .into_iter()
                    .map(|task| LocalTaskDto {
                        id: task.id,
                        title: task.title,
                        due: task.due,
                        completed: task.completed,
                        source_assignment_id: task.source.map(|source| match source {
                            ginkgo_core::features::tasks::TaskSource::Homework {
                                assignment_id,
                            } => assignment_id,
                        }),
                    })
                    .collect(),
            ),
            failure: None,
        },
        Err(error) => LocalTasksResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn local_tasks_project_the_assignment_link_and_a_typed_failure() {
        use ginkgo_core::features::tasks::{Task, TaskSource};
        let read = local_tasks_response(Ok(vec![
            Task {
                id: "local:1".into(),
                title: "合成待办".into(),
                due: String::new(),
                completed: false,
                source: None,
            },
            Task {
                id: "local:2".into(),
                title: "关联作业待办".into(),
                due: "2026-10-25".into(),
                completed: true,
                source: Some(TaskSource::Homework {
                    assignment_id: "spoc:1".into(),
                }),
            },
        ]));
        let rows = read.data.expect("tasks");
        // An empty due stays empty: it means "no deadline", never a fake date.
        assert_eq!((&*rows[0].id, &*rows[0].due), ("local:1", ""));
        assert!(rows[0].source_assignment_id.is_none());
        assert_eq!(rows[1].source_assignment_id.as_deref(), Some("spoc:1"));
        assert!(rows[1].completed);

        let failed = local_tasks_response(Err(AppError::unavailable()));
        assert!(failed.data.is_none());
        assert!(matches!(
            failed.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
    }

    /// Local CRUD does blocking fsync work. A stalled disk must surface as a
    /// failure, not as a command that never returns.
    #[tokio::test(start_paused = true)]
    async fn a_queued_local_write_fails_instead_of_waiting_for_the_gate() {
        let _serial = TEST_GATE.lock().await;
        let write = SESSION_ACCESS.write().await;
        let response = edit_tasks(
            "/tmp/ginkgo-unused".into(),
            true,
            "load".into(),
            None,
            None,
            None,
            None,
        )
        .await;
        assert!(
            matches!(response.failure, Some(FailureCode::ServiceUnavailable)),
            "a queued local write must report unavailable, not hang"
        );
        assert!(response.data.is_none());
        drop(write);
    }
}
