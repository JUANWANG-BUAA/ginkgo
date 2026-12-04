use super::*;

#[cfg(test)]
mod bounded_command_tests {
    use super::*;

    #[test]
    fn career_typed_response_preserves_empty_snapshot_failure_and_event_fields() {
        use ginkgo_core::features::career::{CareerEvent, CareerEvents};
        let make_data = |events| CareerEvents {
            month: "2026-10".into(),
            fetched_at: "2026-10-28T10:00:00+08:00".into(),
            events,
        };
        let empty = career_events_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![]),
            failure: None,
        }));
        assert!(empty.data.unwrap().events.is_empty());
        assert!(empty.failure.is_none());

        let stale = career_events_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![CareerEvent {
                id: "1".into(),
                title: "合成宣讲".into(),
                campus: "学院路".into(),
                place: "合成楼".into(),
                begins_at: "10:00".into(),
                ends_at: "11:00".into(),
                fair_type: "宣讲".into(),
                status: "学校原文".into(),
                url: "https://example.invalid".into(),
            }]),
            failure: Some(AppError::unavailable()),
        }));
        assert!(matches!(
            stale.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        let data = stale.data.unwrap();
        assert_eq!(data.fetched_at, "2026-10-28T10:00:00+08:00");
        let event = &data.events[0];
        assert_eq!(
            (&*event.id, &*event.title, &*event.campus, &*event.place),
            ("1", "合成宣讲", "学院路", "合成楼")
        );
        assert_eq!(
            (
                &*event.begins_at,
                &*event.ends_at,
                &*event.fair_type,
                &*event.status,
                &*event.url
            ),
            (
                "10:00",
                "11:00",
                "宣讲",
                "学校原文",
                "https://example.invalid"
            )
        );

        let error = career_events_response(Err(AppError::session_expired()));
        assert!(error.data.is_none());
        assert!(matches!(error.failure, Some(FailureCode::SessionExpired)));
    }

    #[test]
    fn campus_activities_typed_response_keeps_both_dates_and_the_stale_snapshot() {
        use ginkgo_core::features::campus_activities::{CampusActivities, CampusActivity};
        let make_data = |activities| CampusActivities {
            page: 2,
            fetched_at: "2026-10-28T10:00:00+08:00".into(),
            activities,
        };
        let empty = campus_activities_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![]),
            failure: None,
        }));
        // A confirmed empty page is data, not a failure.
        assert!(empty.data.unwrap().activities.is_empty());
        assert!(empty.failure.is_none());

        let stale = campus_activities_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![CampusActivity {
                id: "xswh:0".into(),
                title: "合成讲座".into(),
                category: "讲座".into(),
                published_at: "2026年10月23日".into(),
                activity_time: "10月28日".into(),
                place: "合成报告厅".into(),
                url: "https://example.invalid/info.htm".into(),
            }]),
            failure: Some(AppError::network_unreachable()),
        }));
        assert!(matches!(
            stale.failure,
            Some(FailureCode::NetworkUnreachable)
        ));
        let data = stale.data.unwrap();
        assert_eq!(data.page, 2);
        assert_eq!(data.fetched_at, "2026-10-28T10:00:00+08:00");
        let activity = &data.activities[0];
        // Publish date and event date stay separate: neither is a deadline.
        assert_eq!(
            (&*activity.published_at, &*activity.activity_time),
            ("2026年10月23日", "10月28日")
        );
        assert_eq!(
            (
                &*activity.id,
                &*activity.title,
                &*activity.category,
                &*activity.place,
                &*activity.url
            ),
            (
                "xswh:0",
                "合成讲座",
                "讲座",
                "合成报告厅",
                "https://example.invalid/info.htm"
            )
        );

        let error = campus_activities_response(Err(AppError::changed()));
        assert!(error.data.is_none());
        assert!(matches!(error.failure, Some(FailureCode::ChangedResponse)));
    }

    #[test]
    fn update_summary_crosses_as_a_typed_dto_and_keeps_the_verified_asset() {
        use ginkgo_core::features::updates::{AndroidDownload, UpdateSummary};
        let summary = |download: Option<AndroidDownload>| UpdateSummary {
            current: "0.1.0-beta.2".into(),
            latest: Some("0.1.0-beta.3".into()),
            available: true,
            page_url: Some(
                "https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.3".into(),
            ),
            notes: Some("- 合成说明".into()),
            apk_available: download.is_some(),
            download,
        };
        let asset = AndroidDownload {
            version: "0.1.0-beta.3".into(),
            name: "Ginkgo-0.1.0-beta.3-android-arm64.apk".into(),
            url: "https://github.com/JUANWANG-BUAA/ginkgo/releases/download/android-v0.1.0-beta.3/Ginkgo-0.1.0-beta.3-android-arm64.apk".into(),
            api_url: "https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases/assets/7".into(),
            size: 43_851_525,
            sha256: "a".repeat(64),
        };

        let with_asset = update_response(Ok(summary(Some(asset))));
        let data = with_asset.data.expect("summary");
        assert!(with_asset.failure.is_none());
        assert_eq!(
            (&*data.current, data.available, data.apk_available),
            ("0.1.0-beta.2", true, true)
        );
        assert_eq!(data.notes.as_deref(), Some("- 合成说明"));
        let download = data.download.expect("asset");
        // The size widens to a signed count without losing the byte total.
        assert_eq!(download.size, 43_851_525);
        assert_eq!(download.sha256.len(), 64);
        assert_eq!(download.name, "Ginkgo-0.1.0-beta.3-android-arm64.apk");

        // A release without a verified arm64 asset must stay downloadable=no
        // rather than surfacing a partial asset the installer would reject.
        let without = update_response(Ok(summary(None))).data.expect("summary");
        assert!(without.download.is_none());
        assert!(!without.apk_available);

        let failed = update_response(Err(AppError::network_unreachable()));
        assert!(failed.data.is_none());
        assert!(matches!(
            failed.failure,
            Some(FailureCode::NetworkUnreachable)
        ));
    }

    #[test]
    fn shuttle_timetable_crosses_as_a_typed_dto_with_both_directions() {
        use ginkgo_core::features::shuttle::{
            ShuttleRun, ShuttleSection, ShuttleTable, ShuttleTimetable,
        };
        let run = |index: &str, time: &str| ShuttleRun {
            index: index.into(),
            time: time.into(),
            capacity: "45".into(),
        };
        let timetable = ShuttleTimetable {
            source: "https://shuttle.example.invalid/synthetic".into(),
            live_source: "https://shuttle.example.invalid/live".into(),
            tables: vec![ShuttleTable {
                left: "去往沙河".into(),
                right: "去往学院路".into(),
                sections: vec![ShuttleSection {
                    label: "星期一至星期五".into(),
                    left: vec![run("1", "07:30")],
                    right: vec![run("1", "18:00")],
                }],
            }],
        };

        let response = shuttle_timetable_response(Ok(timetable));
        assert!(response.failure.is_none());
        let data = response.data.expect("timetable");
        assert_eq!(data.source, "https://shuttle.example.invalid/synthetic");
        assert_eq!(data.live_source, "https://shuttle.example.invalid/live");
        let table = &data.tables[0];
        assert_eq!((&*table.left, &*table.right), ("去往沙河", "去往学院路"));
        let section = &table.sections[0];
        assert_eq!(section.label, "星期一至星期五");
        // Both directions and the printed sequence number survive the crossing.
        assert_eq!(
            (&*section.left[0].index, &*section.left[0].time),
            ("1", "07:30")
        );
        assert_eq!(
            (&*section.right[0].time, &*section.right[0].capacity),
            ("18:00", "45")
        );

        let failed = shuttle_timetable_response(Err(AppError::unavailable()));
        assert!(failed.data.is_none());
        assert!(matches!(
            failed.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
    }

    #[test]
    fn holdings_keep_the_school_status_wording_and_a_typed_failure() {
        use ginkgo_core::features::library_books::BookHolding;
        let read = book_holdings_response(Ok(vec![BookHolding {
            call_no: "I247.5/1".into(),
            bar_code: "synthetic-barcode".into(),
            library: "学院路馆".into(),
            location: "三层".into(),
            status: "在架".into(),
        }]));
        let row = &read.data.expect("holdings")[0];
        assert_eq!(
            (&*row.call_no, &*row.bar_code),
            ("I247.5/1", "synthetic-barcode")
        );
        // The school's own wording crosses verbatim; no local availability flag.
        assert_eq!(
            (&*row.library, &*row.location, &*row.status),
            ("学院路馆", "三层", "在架")
        );

        let empty = book_holdings_response(Ok(vec![]));
        assert!(empty.data.expect("holdings").is_empty());

        let failed = book_holdings_response(Err(AppError::session_expired()));
        assert!(failed.data.is_none());
        assert!(matches!(failed.failure, Some(FailureCode::SessionExpired)));
    }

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

    #[test]
    fn loans_keep_optional_school_fields_and_paging_flags() {
        use ginkgo_core::features::library_loans::{LibraryLoan, LibraryLoanPage};
        let page = library_loans_response(Ok(LibraryLoanPage {
            items: vec![LibraryLoan {
                id: "loan-1".into(),
                title: Some("合成书名".into()),
                author: None,
                call_number: Some("TP1/1".into()),
                borrowed_at: Some("2026-10-01".into()),
                due_at: None,
            }],
            page: 2,
            total: 7,
            has_more: true,
        }))
        .data
        .expect("loans");
        assert_eq!((page.page, page.total, page.has_more), (2, 7, true));
        let loan = &page.items[0];
        assert_eq!(
            (&*loan.id, loan.title.as_deref()),
            ("loan-1", Some("合成书名"))
        );
        // A field the school did not disclose stays absent, never guessed.
        assert!(loan.author.is_none());
        assert!(loan.due_at.is_none());
        assert_eq!(loan.call_number.as_deref(), Some("TP1/1"));
    }

    #[test]
    fn book_page_keeps_absent_copy_counts_absent() {
        use ginkgo_core::features::library_books::{BookHit, BookPage};
        let page = library_books_response(Ok(BookPage {
            page: 1,
            page_size: 20,
            total: 1,
            actual_total: 1,
            has_more: false,
            items: vec![BookHit {
                bib_id: "syn-1".into(),
                title: "合成书目".into(),
                author: String::new(),
                publisher: "合成出版社".into(),
                year: "2026".into(),
                callno: "TP1/1".into(),
                isbn: String::new(),
                items_available: None,
                item_count: Some(2),
            }],
        }))
        .data
        .expect("page");
        assert_eq!(
            (page.page, page.page_size, page.total, page.has_more),
            (1, 20, 1, false)
        );
        let hit = &page.items[0];
        assert_eq!((&*hit.bib_id, &*hit.title), ("syn-1", "合成书目"));
        // The school stayed silent on availability, so it must not read as zero.
        assert!(hit.items_available.is_none());
        assert_eq!(hit.item_count, Some(2));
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

#[cfg(test)]
mod gate_tests {
    use super::*;
    use std::{
        future::Future,
        pin::pin,
        task::{Context, Poll, Waker},
    };

    #[test]
    fn a_second_cgyy_submit_is_rejected_locally_without_queueing() {
        let _first = CGYY_WRITE.try_lock().expect("first submit holds the gate");
        let mut second = pin!(execute_cgyy("{}".into()));
        let mut context = Context::from_waker(Waker::noop());
        let Poll::Ready(response) = second.as_mut().poll(&mut context) else {
            panic!("the busy backstop must not queue a second write");
        };
        assert!(matches!(
            response.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        assert!(response.data.is_none());
    }
}
