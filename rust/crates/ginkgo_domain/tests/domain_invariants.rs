//! Domain boundary-value, equivalence-partitioning, and property invariants
//! (ISO/IEC/IEEE 29119-4) for non-frozen pure business rules.
use chrono::TimeZone;
use ginkgo_domain::{
    features::{
        bhpan::{
            crc32_hex, crc32_ieee, parse_bhpan_share_input, select_bhpan_upload_channel,
            validate_bhpan_doc_id, validate_bhpan_name, validate_bhpan_search_query, BhpanItem,
            BhpanItemKind, BhpanQuota, BhpanScope, BhpanUploadChannel, BHPAN_MAX_NAME_CHARS,
            BHPAN_MULTIPART_CHUNK_BYTES, BHPAN_SINGLE_UPLOAD_MAX_BYTES,
        },
        classroom::{Room, RoomResult},
        cloud_print::{
            validate_cloud_print_file, validate_job_id, CloudPrintColor, CloudPrintDuplex,
            CloudPrintOptions, CloudPrintPaper, CLOUD_PRINT_FILE_LIMIT,
        },
        grades::{summarize, term_parts, GradeCourse},
        homework::{classify_deadline, HomeworkDeadlineStatus},
    },
    AppError, ErrorCode,
};

#[test]
fn app_error_stale_snapshot_policy_and_redacted_display() {
    let all_codes = [
        ErrorCode::InvalidRequest,
        ErrorCode::ChangedResponse,
        ErrorCode::UnsupportedContract,
        ErrorCode::SessionExpired,
        ErrorCode::ServiceUnavailable,
        ErrorCode::CaptchaRequired,
        ErrorCode::InvalidCredentials,
        ErrorCode::PreLoginTip,
        ErrorCode::AccessPolicyDenied,
        ErrorCode::RedirectLimit,
        ErrorCode::UnsupportedPortal,
        ErrorCode::CredentialStore,
        ErrorCode::BusinessRejected,
        ErrorCode::NetworkUnreachable,
        ErrorCode::ModuleAuthRequired,
    ];
    for code in all_codes {
        let err = AppError::with_detail(code.clone(), "SENSITIVE_UPSTREAM_BODY_TOKEN");
        // Exhaustive match forces compile-time review whenever a new ErrorCode is added.
        let expected_stale = match code {
            ErrorCode::ServiceUnavailable | ErrorCode::NetworkUnreachable => true,
            ErrorCode::InvalidRequest
            | ErrorCode::ChangedResponse
            | ErrorCode::UnsupportedContract
            | ErrorCode::SessionExpired
            | ErrorCode::CaptchaRequired
            | ErrorCode::InvalidCredentials
            | ErrorCode::PreLoginTip
            | ErrorCode::AccessPolicyDenied
            | ErrorCode::RedirectLimit
            | ErrorCode::UnsupportedPortal
            | ErrorCode::CredentialStore
            | ErrorCode::BusinessRejected
            | ErrorCode::ModuleAuthRequired => false,
        };
        assert_eq!(err.allows_stale_snapshot(), expected_stale, "code={code:?}");
        let rendered = format!("{err}");
        assert!(
            !rendered.contains("SENSITIVE_UPSTREAM_BODY_TOKEN"),
            "Display must never leak detail payload for {code:?}"
        );
    }
}

#[test]
fn cloud_print_file_validation_boundaries_and_equivalence_classes() {
    // Size boundaries: 0 (invalid), 1 (valid), 32 MiB (valid), 32 MiB + 1 (invalid).
    assert!(validate_cloud_print_file("report.pdf", 0).is_err());
    assert!(validate_cloud_print_file("report.pdf", 1).is_ok());
    assert!(validate_cloud_print_file("report.pdf", CLOUD_PRINT_FILE_LIMIT).is_ok());
    assert!(validate_cloud_print_file("report.pdf", CLOUD_PRINT_FILE_LIMIT + 1).is_err());

    // Filename length boundaries: 240 valid, 241 invalid.
    let exact_240 = format!("{}.pdf", "a".repeat(236));
    let over_240 = format!("{}.pdf", "a".repeat(237));
    assert_eq!(exact_240.len(), 240);
    assert_eq!(over_240.len(), 241);
    assert!(validate_cloud_print_file(&exact_240, 1024).is_ok());
    assert!(validate_cloud_print_file(&over_240, 1024).is_err());

    // Security & hygiene rejections: path separators, quotes, control chars, whitespace padding.
    for bad_name in [
        "",
        " leading.pdf",
        "trailing.pdf ",
        "../escape.pdf",
        "dir/file.pdf",
        "dir\\file.pdf",
        "bad\"quote.pdf",
        "ctrl\nname.pdf",
        "no_extension",
        "archive.zip",
        "script.exe",
        "vector.svg",
    ] {
        assert!(
            validate_cloud_print_file(bad_name, 512).is_err(),
            "expected rejection for {bad_name:?}"
        );
    }

    // Supported extension classes & effective paper rules.
    let pdf = validate_cloud_print_file("LECTURE.PDF", 100).expect("uppercase pdf");
    assert!(!pdf.is_image && !pdf.is_jpeg && !pdf.disables_auto_paper);

    let jpg = validate_cloud_print_file("scan.JPEG", 100).expect("uppercase jpeg");
    assert!(jpg.is_image && jpg.is_jpeg && jpg.disables_auto_paper);

    let txt = validate_cloud_print_file("notes.txt", 100).expect("txt");
    assert!(!txt.is_image && txt.disables_auto_paper);
}

#[test]
fn cloud_print_options_and_job_id_boundaries() {
    let base = CloudPrintOptions::default();
    assert!(base.validate().is_ok());
    assert_eq!(base.effective_paper(false), CloudPrintPaper::Auto);
    assert_eq!(base.effective_paper(true), CloudPrintPaper::A4);
    assert_eq!(CloudPrintColor::BlackWhite.wire_code(), "1");
    assert_eq!(CloudPrintColor::Color.wire_code(), "2");
    assert_eq!(CloudPrintDuplex::LongEdge.wire_code(), "3");

    // Copies boundaries: 0 invalid, 1 valid, 999 valid, 1000 invalid.
    assert!(CloudPrintOptions { copies: 0, ..base }.validate().is_err());
    assert!(CloudPrintOptions { copies: 1, ..base }.validate().is_ok());
    assert!(CloudPrintOptions {
        copies: 999,
        ..base
    }
    .validate()
    .is_ok());
    assert!(CloudPrintOptions {
        copies: 1000,
        ..base
    }
    .validate()
    .is_err());

    // Page range boundaries for documents vs images.
    let reversed = CloudPrintOptions {
        page_from: Some(5),
        page_to: Some(2),
        ..base
    };
    assert!(reversed.validate_for_file(false).is_err());
    assert!(reversed.validate_for_file(true).is_ok());
    assert_eq!(reversed.effective_page_range(true), (0, 0));

    let partial = CloudPrintOptions {
        page_from: Some(1),
        page_to: None,
        ..base
    };
    assert!(partial.validate_for_file(false).is_err());

    let single_page = CloudPrintOptions {
        page_from: Some(3),
        page_to: Some(3),
        ..base
    };
    assert!(single_page.validate_for_file(false).is_ok());
    assert_eq!(single_page.effective_page_range(false), (3, 3));

    // Job ID boundaries.
    assert!(validate_job_id("12345").is_ok());
    assert!(validate_job_id("").is_err());
    assert!(validate_job_id("12a34").is_err());
    assert!(validate_job_id("12 34").is_err());
}

#[test]
fn grade_term_parts_and_gpa_property_invariants() {
    assert_eq!(
        term_parts("2026-2027-1").expect("standard"),
        ("2026-2027".into(), "1".into())
    );
    assert_eq!(
        term_parts("20262").expect("compact"),
        ("2026-2027".into(), "2".into())
    );
    for bad in [
        "",
        "2026-2028-1",
        "2026-2027-0",
        "2026-2027-4",
        "20264",
        "abc",
    ] {
        assert!(term_parts(bad).is_err(), "expected invalid term {bad:?}");
    }

    // Empty and non-numeric courses never fabricate 0.0 GPA.
    let empty_summary = summarize(&[]);
    assert_eq!(empty_summary.course_count, 0);
    assert_eq!(empty_summary.weighted_average, None);
    assert_eq!(empty_summary.grade_point_average, None);

    let pass_fail_only = summarize(&[GradeCourse {
        id: "1".into(),
        name: "合成讨论课".into(),
        code: None,
        credit: Some(2.0),
        score: "优".into(),
        score_value: Some(95.0),
        score_type: Some("等级制".into()),
        course_type: None,
    }]);
    assert_eq!(pass_fail_only.credit_total, 2.0);
    assert_eq!(pass_fail_only.weighted_average, None);
    assert_eq!(pass_fail_only.grade_point_average, None);

    // Boundary scores: 59.99 -> 0.0 GPA, 60.0 -> 1.0 GPA, 100.0 -> 4.0 GPA.
    let mk = |score: f64, credit: f64| GradeCourse {
        id: "c".into(),
        name: "合成课".into(),
        code: None,
        credit: Some(credit),
        score: score.to_string(),
        score_value: Some(score),
        score_type: Some("百分制".into()),
        course_type: None,
    };
    assert_eq!(summarize(&[mk(59.99, 2.0)]).grade_point_average, Some(0.0));
    assert!((summarize(&[mk(60.0, 2.0)]).grade_point_average.unwrap() - 1.0).abs() < 1e-9);
    assert!((summarize(&[mk(100.0, 2.0)]).grade_point_average.unwrap() - 4.0).abs() < 1e-9);

    // Invalid scores / credits ignored without NaN poisoning.
    let poisoned = summarize(&[
        mk(f64::NAN, 2.0),
        mk(f64::INFINITY, 2.0),
        mk(-1.0, 2.0),
        mk(100.1, 2.0),
        mk(90.0, 0.0),
        mk(80.0, 3.0),
    ]);
    assert_eq!(poisoned.weighted_average, Some(80.0));

    // Deterministic property sweep: 120 pseudo-random transcripts satisfy bounds & monotonicity.
    let mut seed: u64 = 0x5eed_cafe_1234_5678;
    for case in 0..120 {
        let mut courses = Vec::new();
        let n = (case % 8) + 1;
        for idx in 0..n {
            seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1);
            let score = ((seed >> 32) % 101) as f64;
            let credit = (((seed >> 16) % 5) + 1) as f64;
            courses.push(GradeCourse {
                id: format!("p-{case}-{idx}"),
                name: "合成属性课程".into(),
                code: None,
                credit: Some(credit),
                score: format!("{score}"),
                score_value: Some(score),
                score_type: None,
                course_type: None,
            });
        }
        let summary = summarize(&courses);
        let avg = summary.weighted_average.expect("weighted avg");
        let gpa = summary.grade_point_average.expect("gpa");
        assert!((0.0..=100.0).contains(&avg), "avg out of range: {avg}");
        assert!((0.0..=4.0).contains(&gpa), "gpa out of range: {gpa}");

        // Monotonicity: raising a course score never decreases weighted average or GPA.
        let mut boosted = courses.clone();
        if let Some(first_score) = boosted[0].score_value.as_mut() {
            *first_score = (*first_score + 1.0).min(100.0);
        }
        let boosted_summary = summarize(&boosted);
        assert!(boosted_summary.weighted_average.unwrap() + 1e-9 >= avg);
        assert!(boosted_summary.grade_point_average.unwrap() + 1e-9 >= gpa);
    }
}

#[test]
fn classroom_section_parsing_and_state_matrix_invariants() {
    let mk = |kxsds: &str| Room {
        id: "r1".into(),
        floorid: "1".into(),
        name: "A101".into(),
        kxsds: kxsds.into(),
    };
    assert_eq!(mk("").sections().unwrap(), Vec::<i32>::new());
    assert_eq!(mk("   ").sections().unwrap(), Vec::<i32>::new());
    assert_eq!(mk("14, 1、2/1，14").sections().unwrap(), vec![1, 2, 14]);
    for invalid in ["0", "15", "-1", "1,abc", ",,,"] {
        assert!(
            mk(invalid).sections().is_err(),
            "expected error for {invalid:?}"
        );
    }

    let result = RoomResult {
        room: mk("3,4,10"),
        sections: vec![3, 4, 10],
        longest_run: 2,
    };
    let states = result.section_states();
    assert_eq!(states.len(), 14);
    for (num, free) in states {
        assert_eq!(free, [3, 4, 10].contains(&num));
    }
}

#[test]
fn homework_deadline_classification_boundaries() {
    let bj = |y, m, d, hh, mm, ss| {
        chrono_tz::Asia::Shanghai
            .with_ymd_and_hms(y, m, d, hh, mm, ss)
            .single()
            .expect("valid Beijing wall time")
    };
    let now = bj(2026, 11, 2, 0, 0, 0);

    assert_eq!(
        classify_deadline(None, now),
        HomeworkDeadlineStatus::Undated
    );
    assert_eq!(
        classify_deadline(Some("   "), now),
        HomeworkDeadlineStatus::Undated
    );

    // Exact boundary: due == now is Overdue; 1 second later is Active.
    assert_eq!(
        classify_deadline(Some("2026-11-02 00:00:00"), now),
        HomeworkDeadlineStatus::Overdue
    );
    assert_eq!(
        classify_deadline(Some("2026-11-02 00:00:01"), now),
        HomeworkDeadlineStatus::Active
    );

    // Date-only: previous day is Overdue at 00:00:00; same day is Active at 23:59:59.
    assert_eq!(
        classify_deadline(Some("2026-11-01"), now),
        HomeworkDeadlineStatus::Overdue
    );
    assert_eq!(
        classify_deadline(Some("2026-11-02"), bj(2026, 11, 2, 23, 59, 59)),
        HomeworkDeadlineStatus::Active
    );

    // RFC3339 UTC timestamp converted accurately to Beijing (+08:00).
    assert_eq!(
        classify_deadline(Some("2026-11-01T16:00:00Z"), now),
        HomeworkDeadlineStatus::Overdue
    );
    assert_eq!(
        classify_deadline(Some("2026-11-01T16:00:01Z"), now),
        HomeworkDeadlineStatus::Active
    );

    // Impossible calendar dates stay Invalid (never silently coerced to Overdue).
    assert_eq!(
        classify_deadline(Some("2026-02-29"), now),
        HomeworkDeadlineStatus::Invalid
    );
    assert_eq!(
        classify_deadline(Some("not-a-date"), now),
        HomeworkDeadlineStatus::Invalid
    );
}

#[test]
fn bhpan_name_doc_id_and_search_query_boundaries() {
    // Valid names including CJK, dots inside name, exact 255-char boundary.
    assert!(validate_bhpan_name("2026秋_空气动力学讲义.pdf").is_ok());
    assert!(validate_bhpan_name("archive.tar.gz").is_ok());
    assert!(validate_bhpan_name(&"a".repeat(BHPAN_MAX_NAME_CHARS)).is_ok());
    assert!(validate_bhpan_name(&"a".repeat(BHPAN_MAX_NAME_CHARS + 1)).is_err());

    for bad in [
        "",
        "   ",
        " leading",
        "trailing ",
        ".",
        "..",
        "ends_with_dot.",
        "a/b",
        "a\\b",
        "a:b",
        "a*b",
        "a?b",
        "a\"b",
        "a<b",
        "a>b",
        "a|b",
        "ctrl\nchar",
    ] {
        assert!(
            validate_bhpan_name(bad).is_err(),
            "expected invalid bhpan name {bad:?}"
        );
    }

    assert!(validate_bhpan_doc_id("gns://AA11BB22/CC33DD44").is_ok());
    for bad_id in ["", "has space", "ctrl\tid", &"x".repeat(513)] {
        assert!(
            validate_bhpan_doc_id(bad_id).is_err(),
            "expected invalid doc id {bad_id:?}"
        );
    }

    assert_eq!(
        validate_bhpan_search_query("  实验报告  ").unwrap(),
        "实验报告"
    );
    assert!(validate_bhpan_search_query("   ").is_err());
    assert!(validate_bhpan_search_query(&"a".repeat(129)).is_err());
    assert!(validate_bhpan_search_query("bad\nquery").is_err());
}

#[test]
fn bhpan_share_link_parsing_and_security_boundaries() {
    let host = "cloud.example.edu";

    // Bare share ID.
    let bare = parse_bhpan_share_input("DEMO_01-ab", host).expect("bare id");
    assert_eq!(bare.share_id, "DEMO_01-ab");
    assert_eq!(bare.extracted_password, None);

    // Direct HTTPS link.
    let direct = parse_bhpan_share_input("https://cloud.example.edu/link/AA99BB88", host)
        .expect("direct link");
    assert_eq!(direct.share_id, "AA99BB88");
    assert_eq!(direct.extracted_password, None);

    // Full Chinese clipboard share message with extraction code.
    let pasted = parse_bhpan_share_input(
        "我通过云盘分享了《数值分析期末复习》，链接：https://cloud.example.edu/link/DEMO02 提取码：buaa26 复制打开",
        host,
    )
    .expect("pasted share message");
    assert_eq!(pasted.share_id, "DEMO02");
    assert_eq!(pasted.extracted_password.as_deref(), Some("buaa26"));

    // Reject insecure scheme, mismatched host, userinfo, query/fragment, traversal.
    for malicious in [
        "",
        "http://cloud.example.edu/link/DEMO01",
        "https://evil.example.com/link/DEMO01",
        "https://cloud.example.edu.evil.com/link/DEMO01",
        "https://user:pass@cloud.example.edu/link/DEMO01",
        "https://cloud.example.edu/link/DEMO01?extra=1",
        "https://cloud.example.edu/link/DEMO01#frag",
        "https://cloud.example.edu/link/../secret",
        "https://cloud.example.edu/other/DEMO01",
        "https://cloud.example.edu/link/",
    ] {
        assert!(
            parse_bhpan_share_input(malicious, host).is_err(),
            "expected rejection for {malicious:?}"
        );
    }
}

#[test]
fn bhpan_upload_channel_quota_crc32_and_cloud_print_compatibility() {
    // Upload channel rules: Personal allows fast upload; Shared/ReceivedShare never do.
    assert_eq!(
        select_bhpan_upload_channel(BhpanScope::Personal, 1024, true).unwrap(),
        BhpanUploadChannel::FastUpload
    );
    assert_eq!(
        select_bhpan_upload_channel(BhpanScope::Shared, 1024, true).unwrap(),
        BhpanUploadChannel::SingleUpload
    );
    assert_eq!(
        select_bhpan_upload_channel(BhpanScope::ReceivedShare, 1024, true).unwrap(),
        BhpanUploadChannel::SingleUpload
    );
    assert!(select_bhpan_upload_channel(BhpanScope::Recycle, 1024, false).is_err());

    // Exact 100 MiB boundary vs 100 MiB + 1 byte (6 parts of 20 MiB).
    assert_eq!(
        select_bhpan_upload_channel(BhpanScope::Personal, BHPAN_SINGLE_UPLOAD_MAX_BYTES, false)
            .unwrap(),
        BhpanUploadChannel::SingleUpload
    );
    assert_eq!(
        select_bhpan_upload_channel(
            BhpanScope::Personal,
            BHPAN_SINGLE_UPLOAD_MAX_BYTES + 1,
            false
        )
        .unwrap(),
        BhpanUploadChannel::MultipartUpload {
            part_count: (BHPAN_SINGLE_UPLOAD_MAX_BYTES + 1).div_ceil(BHPAN_MULTIPART_CHUNK_BYTES),
        }
    );

    // Quota math: normal, zero allocated, over-used saturation.
    let normal = BhpanQuota {
        allocated_bytes: 200 * 1024 * 1024 * 1024,
        used_bytes: 50 * 1024 * 1024 * 1024,
    };
    assert_eq!(normal.remaining_bytes(), 150 * 1024 * 1024 * 1024);
    assert!((normal.usage_ratio() - 0.25).abs() < 1e-9);

    let zero_alloc = BhpanQuota {
        allocated_bytes: 0,
        used_bytes: 100,
    };
    assert_eq!(zero_alloc.remaining_bytes(), 0);
    assert_eq!(zero_alloc.usage_ratio(), 0.0);

    let over_used = BhpanQuota {
        allocated_bytes: 100,
        used_bytes: 250,
    };
    assert_eq!(over_used.remaining_bytes(), 0);
    assert_eq!(over_used.usage_ratio(), 1.0);

    // IEEE 802.3 CRC32 standard check vector ("123456789" -> 0xcbf43926).
    assert_eq!(crc32_ieee(b"123456789"), 0xCBF4_3926);
    assert_eq!(crc32_hex(b"123456789"), "cbf43926");
    assert_eq!(crc32_hex(b""), "00000000");

    // Cloud-print compatibility gating.
    let printable = BhpanItem {
        id: "f1".into(),
        name: "lecture.pdf".into(),
        kind: BhpanItemKind::File,
        size_bytes: Some(2 * 1024 * 1024),
        created_at: None,
        modified_at: None,
        scope: BhpanScope::Personal,
        parent_path: None,
        rev: None,
    };
    assert!(printable.is_cloud_print_compatible());

    let folder = BhpanItem {
        kind: BhpanItemKind::Folder,
        size_bytes: None,
        ..printable.clone()
    };
    assert!(!folder.is_cloud_print_compatible());

    let too_big = BhpanItem {
        size_bytes: Some(40 * 1024 * 1024),
        ..printable.clone()
    };
    assert!(!too_big.is_cloud_print_compatible());

    let zip_file = BhpanItem {
        name: "dataset.zip".into(),
        ..printable
    };
    assert!(!zip_file.is_cloud_print_compatible());
}
