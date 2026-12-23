import 'package:ginkgo_mirror/application/exercise.dart';
import 'package:ginkgo_mirror/application/failure_code.dart';
import 'package:ginkgo_mirror/infrastructure/native_command.dart';
import 'package:ginkgo_mirror/src/rust/api/live/exercise.dart' as live;

mixin NativeExercise implements ExerciseGateway {
  String? get expectedAccount;
  @override
  Future<ExerciseRead> exerciseCounts() async {
    final owner = expectedAccount;
    if (owner == null || owner.trim().isEmpty) {
      return const ExerciseRead(failure: FailureCode.sessionExpired);
    }
    final response = await boundedNativeRead(
      () => live.loadExerciseCounts(expectedAccount: owner),
    );
    final data = response.data;
    if (response.failure != null || data == null) {
      return ExerciseRead(
        failure: response.failure ?? FailureCode.changedResponse,
      );
    }
    return ExerciseRead(
      data: ExerciseCounts(
        credited: data.credited,
        submitted: data.submitted,
        td: data.td,
        rewards: data.rewards,
        total: data.total,
        week: data.week,
        weekLimit: data.weekLimit,
        target: data.target,
      ),
    );
  }
}
