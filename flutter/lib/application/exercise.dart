import 'package:ginkgo_mirror/application/failure_code.dart';

/// Only school-provided counts and domain projections, scoped to this page.
class ExerciseCounts {
  const ExerciseCounts({
    this.credited,
    this.submitted,
    this.td,
    this.rewards,
    this.total,
    this.week,
    this.weekLimit,
    this.target,
  });
  final int? credited, submitted, td, rewards, total, week, weekLimit, target;
}

class ExerciseRead {
  const ExerciseRead({this.data, this.failure});
  final ExerciseCounts? data;
  final FailureCode? failure;
}

abstract interface class ExerciseGateway {
  Future<ExerciseRead> exerciseCounts();
}
