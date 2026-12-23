use crate::{
    features::tasks::{self, Task, TaskSource},
    tasks_store, AppError,
};
use std::path::Path;

/// Typed local task CRUD command.
/// For `AddHomework`, `assignment_id` is a stable assignment ID (for example `spoc:123`),
/// not a local task ID. Repeated adds return the existing task in the task list.
/// An empty `due` means no deadline; other deadlines are dates or RFC3339 instants.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TaskCommand<'a> {
    Load,
    Add {
        title: &'a str,
        due: &'a str,
    },
    AddHomework {
        assignment_id: &'a str,
        title: &'a str,
        due: &'a str,
    },
    Update {
        id: &'a str,
        title: &'a str,
        due: &'a str,
    },
    Toggle {
        id: &'a str,
        completed: bool,
    },
    Delete {
        id: &'a str,
    },
}

impl<'a> TaskCommand<'a> {
    pub fn parse(
        action: &str,
        id: Option<&'a str>,
        title: Option<&'a str>,
        due: Option<&'a str>,
        completed: Option<bool>,
    ) -> Result<Self, AppError> {
        match action {
            "load" => Ok(Self::Load),
            "add" => Ok(Self::Add {
                title: title.ok_or_else(AppError::invalid)?,
                due: due.ok_or_else(AppError::invalid)?,
            }),
            "add_homework" => Ok(Self::AddHomework {
                assignment_id: id.ok_or_else(AppError::invalid)?,
                title: title.ok_or_else(AppError::invalid)?,
                due: due.ok_or_else(AppError::invalid)?,
            }),
            "update" => Ok(Self::Update {
                id: id.ok_or_else(AppError::invalid)?,
                title: title.ok_or_else(AppError::invalid)?,
                due: due.ok_or_else(AppError::invalid)?,
            }),
            "toggle" => Ok(Self::Toggle {
                id: id.ok_or_else(AppError::invalid)?,
                completed: completed.ok_or_else(AppError::invalid)?,
            }),
            "delete" => Ok(Self::Delete {
                id: id.ok_or_else(AppError::invalid)?,
            }),
            _ => Err(AppError::invalid()),
        }
    }
}

/// Account is derived by the bridge from the authenticated Rust session.
/// Demo has a separate namespace and never touches real-account documents.
pub fn execute(
    root: &Path,
    account: &str,
    command: TaskCommand<'_>,
) -> Result<Vec<Task>, AppError> {
    if !root.is_absolute() || account.trim().is_empty() {
        return Err(AppError::invalid());
    }
    tasks_store::transact(root, account, |tasks| {
        match command {
            TaskCommand::Load => return Ok(false),
            TaskCommand::Add { title, due } => {
                let title = title.trim();
                tasks::validate(title, due)?;
                tasks.push(Task {
                    id: format!("{:032x}", rand::random::<u128>()),
                    title: title.into(),
                    due: due.into(),
                    completed: false,
                    source: None,
                });
            }
            TaskCommand::AddHomework {
                assignment_id,
                title,
                due,
            } => {
                let title = title.trim();
                tasks::validate(title, due)?;
                let source = Some(TaskSource::homework(assignment_id)?);
                // Check under the same storage lock as load/save. Repeated adds
                // must not refresh user edits or reset local completion.
                if tasks.iter().any(|task| task.source == source) {
                    return Ok(false);
                }
                tasks.push(Task {
                    id: format!("{:032x}", rand::random::<u128>()),
                    title: title.into(),
                    due: due.into(),
                    completed: false,
                    source,
                });
            }
            TaskCommand::Update { id, title, due } => {
                let title = title.trim();
                tasks::validate(title, due)?;
                let task = tasks
                    .iter_mut()
                    .find(|t| t.id == id)
                    .ok_or_else(AppError::invalid)?;
                if task.title == title && task.due == due {
                    return Ok(false);
                }
                task.title = title.into();
                task.due = due.into();
            }
            TaskCommand::Toggle { id, completed } => {
                let task = tasks
                    .iter_mut()
                    .find(|t| t.id == id)
                    .ok_or_else(AppError::invalid)?;
                if task.completed == completed {
                    return Ok(false);
                }
                task.completed = completed;
            }
            TaskCommand::Delete { id } => {
                let before = tasks.len();
                tasks.retain(|t| t.id != id);
                return Ok(tasks.len() != before);
            }
        }
        Ok(true)
    })
}

impl<U: super::SessionSource> super::Workspace<U> {
    pub fn edit_tasks(&self, root: &Path, command: TaskCommand<'_>) -> Result<Vec<Task>, AppError> {
        execute(root, &self.upstream.account()?, command)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn loading_an_unused_account_does_not_create_storage() {
        let root = std::env::temp_dir().join(format!("ginkgo-read-{:x}", rand::random::<u64>()));
        let rows = execute(&root, "synthetic", TaskCommand::Load).unwrap();
        let created = root.exists();
        if created {
            std::fs::remove_dir(&root).unwrap();
        }
        assert!(rows.is_empty());
        assert!(!created);
    }

    #[test]
    fn tasks_persist_crud_isolate_accounts_and_protect_corruption() {
        let root = std::env::temp_dir().join(format!("ginkgo-tasks-{:x}", rand::random::<u64>()));
        let added = execute(
            &root,
            "synthetic-a",
            TaskCommand::Add {
                title: " 合成待办 ",
                due: "2026-10-20",
            },
        )
        .unwrap();
        let id = &added[0].id;
        assert_eq!(added[0].title, "合成待办");
        assert!(execute(&root, "synthetic-b", TaskCommand::Load)
            .unwrap()
            .is_empty());
        execute(
            &root,
            "synthetic-a",
            TaskCommand::Update {
                id,
                title: "修改待办",
                due: "2026-10-21",
            },
        )
        .unwrap();
        assert!(
            execute(
                &root,
                "synthetic-a",
                TaskCommand::Toggle {
                    id,
                    completed: true,
                },
            )
            .unwrap()[0]
                .completed
        );
        assert!(execute(&root, "synthetic-a", TaskCommand::Delete { id })
            .unwrap()
            .is_empty());
        let file = std::fs::read_dir(&root)
            .unwrap()
            .next()
            .unwrap()
            .unwrap()
            .path();
        std::fs::write(&file, b"broken").unwrap();
        assert!(execute(
            &root,
            "synthetic-a",
            TaskCommand::Add {
                title: "不得覆盖",
                due: "2026-10-20",
            },
        )
        .is_err());
        assert_eq!(std::fs::read(&file).unwrap(), b"broken");
        std::fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn execute_rejects_relative_root_and_whitespace_account() {
        assert_eq!(
            execute(Path::new("relative"), "synthetic-a", TaskCommand::Load),
            Err(AppError::invalid())
        );
        let root =
            std::env::temp_dir().join(format!("ginkgo-tasks-ws-{:x}", rand::random::<u64>()));
        assert_eq!(
            execute(&root, "   ", TaskCommand::Load),
            Err(AppError::invalid())
        );
        assert!(!root.exists());
    }
}
