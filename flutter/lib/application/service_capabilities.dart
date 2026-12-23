import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/application/exercise.dart';
import 'package:ginkgo_mirror/application/auth_challenge.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/campus_activities.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/evaluation.dart';
import 'package:ginkgo_mirror/application/finance.dart';
import 'package:ginkgo_mirror/application/graduate_credit_map.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/learning_context.dart';
import 'package:ginkgo_mirror/application/library_loans.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/network_account.dart';
import 'package:ginkgo_mirror/application/query_snapshots.dart';
import 'package:ginkgo_mirror/application/reminder_planning.dart';
import 'package:ginkgo_mirror/application/saved_credential.dart';

/// Optional capabilities of the injected service, resolved once.
///
/// The composition root owns this matrix, so pages receive a typed port (or an
/// explicit `null`) instead of probing the service at runtime. A `null` is the
/// product state "this service does not offer that capability".
class ServiceCapabilities {
  const ServiceCapabilities({
    this.academic,
    this.gatewayVerification,
    this.verifiedRoute,
    this.savedCredential,
    this.careerEvents,
    this.campusActivities,
    this.courseAnnouncement,
    this.courseAssessment,
    this.courseLearningContext,
    this.courseResource,
    this.cgyyBooking,
    this.graduateCreditMap,
    this.learningCourse,
    this.learningSnapshots,
    this.libraryLoans,
    this.libraryLoansOfficial,
    this.cloudPrint,
    this.bhpan,
    this.campusCard,
    this.exercise,
    this.departmentNotices,
    this.financeIncome,
    this.networkAccount,
    this.teachingEvaluation,
    this.reminderPlanning,
    this.studentServiceLinks,
  });

  factory ServiceCapabilities.of(Object service) => ServiceCapabilities(
    academic: service is AcademicGateway ? service : null,
    verifiedRoute: service is VerifiedRouteGateway ? service : null,
    savedCredential: service is SavedCredentialGateway ? service : null,
    gatewayVerification: service is GatewayVerificationGateway ? service : null,
    careerEvents: service is CareerEventsGateway ? service : null,
    campusActivities: service is CampusActivitiesGateway ? service : null,
    courseAnnouncement: service is CourseAnnouncementGateway ? service : null,
    courseAssessment: service is CourseAssessmentGateway ? service : null,
    courseLearningContext: service is CourseLearningContextGateway
        ? service
        : null,
    courseResource: service is CourseResourceGateway ? service : null,
    cgyyBooking: service is CgyyBookingGateway ? service : null,
    graduateCreditMap: service is GraduateCreditMapGateway ? service : null,
    learningCourse: service is LearningCourseGateway ? service : null,
    learningSnapshots: service is LearningSnapshotGateway ? service : null,
    libraryLoans: service is LibraryLoansGateway ? service : null,
    libraryLoansOfficial: service is LibraryLoansOfficialGateway
        ? service
        : null,
    cloudPrint: service is CloudPrintGateway ? service : null,
    bhpan: service is BhpanGateway ? service : null,
    campusCard: service is CampusCardGateway ? service : null,
    exercise: service is ExerciseGateway ? service : null,
    departmentNotices: service is DepartmentNoticesGateway ? service : null,
    financeIncome: service is FinanceIncomeGateway ? service : null,
    networkAccount: service is NetworkAccountGateway ? service : null,
    teachingEvaluation: service is TeachingEvaluationGateway ? service : null,
    reminderPlanning: service is ReminderPlanningGateway ? service : null,
    studentServiceLinks: service is StudentServiceLinksGateway ? service : null,
  );

  static final _resolved = Expando<ServiceCapabilities>();

  /// The composition root resolves every optional capability once per service
  /// instance so rebuilds keep stable [ServiceCapabilities] identity.
  static ServiceCapabilities resolve(Object service) =>
      _resolved[service] ??= ServiceCapabilities.of(service);

  final AcademicGateway? academic;
  final GatewayVerificationGateway? gatewayVerification;
  final CareerEventsGateway? careerEvents;
  final CampusActivitiesGateway? campusActivities;
  final CourseAnnouncementGateway? courseAnnouncement;
  final CourseAssessmentGateway? courseAssessment;
  final CourseLearningContextGateway? courseLearningContext;
  final CourseResourceGateway? courseResource;
  final CgyyBookingGateway? cgyyBooking;
  final GraduateCreditMapGateway? graduateCreditMap;
  final LearningCourseGateway? learningCourse;
  final LearningSnapshotGateway? learningSnapshots;
  final LibraryLoansGateway? libraryLoans;
  final LibraryLoansOfficialGateway? libraryLoansOfficial;
  final CloudPrintGateway? cloudPrint;
  final BhpanGateway? bhpan;
  final CampusCardGateway? campusCard;
  final ExerciseGateway? exercise;
  final DepartmentNoticesGateway? departmentNotices;
  final FinanceIncomeGateway? financeIncome;
  final NetworkAccountGateway? networkAccount;
  final TeachingEvaluationGateway? teachingEvaluation;
  final ReminderPlanningGateway? reminderPlanning;
  final VerifiedRouteGateway? verifiedRoute;
  final SavedCredentialGateway? savedCredential;
  final StudentServiceLinksGateway? studentServiceLinks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ServiceCapabilities &&
          academic == other.academic &&
          gatewayVerification == other.gatewayVerification &&
          verifiedRoute == other.verifiedRoute &&
          savedCredential == other.savedCredential &&
          careerEvents == other.careerEvents &&
          campusActivities == other.campusActivities &&
          courseAnnouncement == other.courseAnnouncement &&
          courseAssessment == other.courseAssessment &&
          courseLearningContext == other.courseLearningContext &&
          courseResource == other.courseResource &&
          cgyyBooking == other.cgyyBooking &&
          graduateCreditMap == other.graduateCreditMap &&
          learningCourse == other.learningCourse &&
          learningSnapshots == other.learningSnapshots &&
          libraryLoans == other.libraryLoans &&
          libraryLoansOfficial == other.libraryLoansOfficial &&
          cloudPrint == other.cloudPrint &&
          bhpan == other.bhpan &&
          campusCard == other.campusCard &&
          exercise == other.exercise &&
          departmentNotices == other.departmentNotices &&
          financeIncome == other.financeIncome &&
          networkAccount == other.networkAccount &&
          teachingEvaluation == other.teachingEvaluation &&
          reminderPlanning == other.reminderPlanning &&
          studentServiceLinks == other.studentServiceLinks;

  @override
  int get hashCode => Object.hashAll([
    academic,
    gatewayVerification,
    verifiedRoute,
    savedCredential,
    careerEvents,
    campusActivities,
    courseAnnouncement,
    courseAssessment,
    courseLearningContext,
    courseResource,
    cgyyBooking,
    graduateCreditMap,
    learningCourse,
    learningSnapshots,
    libraryLoans,
    libraryLoansOfficial,
    cloudPrint,
    bhpan,
    campusCard,
    exercise,
    departmentNotices,
    financeIncome,
    networkAccount,
    teachingEvaluation,
    reminderPlanning,
    studentServiceLinks,
  ]);
}
