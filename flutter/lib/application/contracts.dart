// Application value contract. Export DTOs only; native commands stay in adapters.
// Note: Gateway interfaces are defined in their own files to avoid circular imports.
// Import them directly from their source files, not from this barrel.
export 'package:ginkgo_mirror/application/environment.dart' show MirrorEnvironment;

export 'package:ginkgo_mirror/application/learning_models.dart'
    show
        LearningCourse,
        CourseAnnouncement,
        LearningAttachment,
        CourseAnnouncementDetail,
        CourseResource,
        CourseResourcePage,
        CourseAssessment,
        LearningDownload;

export '../src/rust/api/live.dart'
    show
        LiveScope,
        MutationResponse,
        RouteChoice,
        SessionResponse,
        SessionState;
export '../src/rust/api/live/academic.dart' show GradeTermsResponse;
export '../src/rust/api/live/campus_info.dart' show CampusCardBalanceResponse;
export '../src/rust/api/live/homework.dart' show HomeworkDetailResponse;
export '../src/rust/api/live/library.dart'
    show LibraryHistoryResponse, LibraryQrKind, LibraryQrResolutionResponse;
export '../src/rust/api/mirror.dart'
    show
        CheckInCourse,
        CheckInQrResponse,
        CheckInResponse,
        CheckInStatus,
        ClassroomBuilding,
        ClassroomQuery,
        ClassroomResponse,
        ClassroomRow,
        ClassroomSort,
        DemoScope,
        FailureCode,
        GradeCourse,
        GradeResponse,
        GradeSummary,
        HomeworkItem,
        HomeworkResponse,
        HomeworkStatus,
        LibraryArea,
        LibraryAreasResponse,
        LibraryBooking,
        LibraryBookingsResponse,
        LibraryDemoResponse,
        LibrarySeat,
        LibrarySeatsResponse,
        LibrarySlot,
        LibrarySlotsResponse,
        LibraryVenue,
        LibraryVenuesResponse,
        QueryDates,
        RuleExamples,
        ScheduleCourse,
        ScheduleExam,
        ScheduleResponse,
        ScheduleTerm,
        ScheduleWeek,
        SectionState,
        TodayCourse,
        TodayResponse;

export 'package:ginkgo_mirror/application/learning_context.dart'
    show LearningColumn, LearningCapabilities;
export 'package:ginkgo_mirror/application/graduate_credit_map.dart'
    show
        GraduateCreditMapGateway,
        GraduateCreditMapRead,
        GraduateCreditReadIssue,
        GraduateCreditIssueKind,
        GraduateCreditState,
        GraduateCreditMetrics,
        GraduateCreditRow,
        GraduateCreditNode,
        GraduateCreditMap;
export 'package:ginkgo_mirror/application/auth_challenge.dart'
    show AuthChallengeGateway, LoginChallenge;
