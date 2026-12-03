import 'dart:async';

import 'package:ginkgo_mirror/application/contracts.dart' show FailureCode;

/// Local pacing after explicit password rejection; network/captcha errors do
/// not count. This never schedules or repeats an authentication request.
class LoginRetryPause {
  LoginRetryPause(this.onTick, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const int maxPauseSeconds = 300;

  final void Function() onTick;
  final DateTime Function() _now;
  int rejected = 0;
  int remaining = 0;
  int? _retryUntilEpochMs;
  Timer? _ticker;

  int? get retryUntilEpochMs => _retryUntilEpochMs;

  String get message => remaining > 0
      ? '登录连续被拒（可能为密码有误或触发学校频率限制），为避免反复尝试请等待 $remaining 秒后再试'
      : '冷却已结束，请核对学号与密码后再试（频繁尝试可能触发学校频率限制）';

  /// Restores persisted pacing across app restarts, clamping the remaining
  /// window to [maxPauseSeconds] so device clock jumps cannot lock login.
  void restore({
    required int rejectedCount,
    required int? retryUntilEpochMs,
  }) {
    _ticker?.cancel();
    rejected = rejectedCount.clamp(0, 20);
    final nowMs = _now().millisecondsSinceEpoch;
    if (retryUntilEpochMs != null && retryUntilEpochMs > nowMs) {
      remaining = (((retryUntilEpochMs - nowMs) + 999) ~/ 1000).clamp(
        1,
        maxPauseSeconds,
      );
      _retryUntilEpochMs = nowMs + remaining * 1000;
      _startTicker();
    } else {
      remaining = 0;
      _retryUntilEpochMs = null;
    }
  }

  bool record(FailureCode? failure) {
    if (failure != FailureCode.invalidCredentials) return false;
    rejected++;
    if (rejected < 3) {
      _retryUntilEpochMs = null;
      return false;
    }
    remaining = switch (rejected) {
      3 => 60,
      4 => 120,
      _ => maxPauseSeconds,
    };
    _retryUntilEpochMs = _now().millisecondsSinceEpoch + remaining * 1000;
    _startTicker();
    return true;
  }

  void reset() {
    _ticker?.cancel();
    rejected = 0;
    remaining = 0;
    _retryUntilEpochMs = null;
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      remaining--;
      if (remaining <= 0) {
        remaining = 0;
        _retryUntilEpochMs = null;
        timer.cancel();
      }
      onTick();
    });
  }

  void dispose() => _ticker?.cancel();
}
