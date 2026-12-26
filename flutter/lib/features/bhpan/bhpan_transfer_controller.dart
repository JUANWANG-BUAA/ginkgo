import 'dart:async';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';

typedef BhpanUploadMetadata = ({int size, DateTime? modified});

/// Capture the whole selection before confirmation, including files that
/// will wait for an earlier transfer. Never open the body in this step.
Future<BhpanUploadMetadata> inspectBhpanUpload(XFile file) async {
  try {
    final size = await file.length();
    return (size: size, modified: await uploadModificationTime(file));
  } catch (_) {
    return (size: -1, modified: null);
  }
}

/// Reads and bounds a local picked file for Phase 1 in-memory upload without
/// throwing unhandled I/O exceptions or loading unbounded payloads into RAM.
Future<({String name, Uint8List? bytes, String? error})> readBhpanLocalUpload(
  XFile file, {
  BhpanUploadMetadata? selection,
  bool Function()? isCurrent,
}) async {
  final r = await prepareBhpanLocalUpload(
    file,
    selection: selection,
    isCurrent: isCurrent,
  );
  return (
    name: r.name,
    bytes: (r.payload as MemoryPayload?)?.bytes,
    error: r.error,
  );
}

Future<({String name, UploadPayload? payload, String? error})>
prepareBhpanLocalUpload(
  XFile file, {
  UploadBufferFactory? factory,
  BhpanUploadMetadata? selection,
  bool Function()? isCurrent,
}) async {
  final fileName = file.name.trim();
  try {
    final metadata = selection ?? await inspectBhpanUpload(file);
    final size = metadata.size;
    if (size > kBhpanSingleUploadMaxBytes) {
      return (
        name: fileName,
        payload: null,
        error: '“$fileName”超过单次上传上限（100 MiB）',
      );
    }
    final payload = await prepareUpload(
      file,
      factory: factory,
      size: size,
      limit: kBhpanSingleUploadMaxBytes,
      modified: metadata.modified,
      isCurrent: isCurrent ?? () => true,
    );
    return (name: fileName, payload: payload, error: null);
  } catch (_) {
    return (
      name: fileName,
      payload: null,
      error: '无法读取本地文件“$fileName”，文件可能已变化，请检查权限或重新选择',
    );
  }
}

class _TransferCancelToken {
  bool cancelled = false;
}

/// Manages single-flight in-memory upload/download progress and cancellation
/// for BUAA Cloud Drive, keeping transfer state cleanly separated from folder
/// navigation state.
class BhpanTransferController extends SafeChangeNotifier {
  BhpanTransferController(this.gateway);

  final BhpanGateway? gateway;

  BhpanTransferTask? _activeTransfer;
  _TransferCancelToken? _activeCancelToken;
  int _seq = 0;

  BhpanTransferTask? get activeTransfer => _activeTransfer;
  bool get hasRunningTransfer =>
      _activeTransfer != null && !_activeTransfer!.phase.isTerminal;

  void dismissCompleted() {
    if (_activeTransfer == null || !_activeTransfer!.phase.isTerminal) return;
    _activeTransfer = null;
    notifyListeners();
  }

  void updateTransferOutcome({
    required BhpanTransferPhase phase,
    required String message,
  }) {
    if (isDisposed || _activeTransfer == null) return;
    _activeTransfer = _activeTransfer!.copyWith(phase: phase, message: message);
    notifyListeners();
  }

  void cancelActive() {
    if (!hasRunningTransfer) return;
    if (!(_activeTransfer?.canCancel ?? false)) return;
    _activeCancelToken?.cancelled = true;
    _activeCancelToken = null;
    _activeTransfer = _activeTransfer?.copyWith(
      phase: BhpanTransferPhase.cancelled,
      message: '已请求取消传输',
    );
    notifyListeners();
  }

  Future<MutationResponse> uploadFile({
    required String folderId,
    required BhpanScope scope,
    required String name,
    required UploadPayload payload,
  }) async {
    final currentGateway = gateway;
    if (isDisposed || currentGateway == null || hasRunningTransfer) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '已有传输任务进行中或未定位目标目录',
      );
    }
    final nameErr = validateBhpanName(name);
    if (nameErr != null) {
      return MutationResponse(state: 'notSubmitted', message: nameErr);
    }

    final canCancel = currentGateway.supportsUploadCancellation;
    final taskId = 'tx-${++_seq}';
    final cancelToken = _TransferCancelToken();
    _activeCancelToken = cancelToken;
    _activeTransfer = BhpanTransferTask(
      id: taskId,
      name: name,
      isUpload: true,
      phase: BhpanTransferPhase.queued,
      transferredBytes: 0,
      totalBytes: payload.length,
      canCancel: canCancel,
    );
    notifyListeners();

    MutationResponse response;
    try {
      void progress(
        BhpanTransferPhase phase,
        int transferred,
        int total,
        BhpanUploadChannel channel,
      ) {
        if (isDisposed ||
            phase.isTerminal ||
            !identical(_activeCancelToken, cancelToken) ||
            _activeTransfer?.id != taskId) {
          return;
        }
        _activeTransfer = _activeTransfer!.copyWith(
          phase: phase,
          transferredBytes: transferred,
          totalBytes: total,
          channel: channel,
        );
        notifyListeners();
      }

      final cancelled = canCancel
          ? () => cancelToken.cancelled || isDisposed
          : null;
      response = currentGateway is BufferedBhpanGateway
          ? await currentGateway.uploadBhpanFilePayload(
              parentId: folderId,
              scope: scope,
              name: name,
              payload: payload,
              onProgress: progress,
              isCancelled: cancelled,
            )
          : await currentGateway.uploadBhpanFile(
              parentId: folderId,
              scope: scope,
              name: name,
              bytes: (payload as MemoryPayload).bytes,
              onProgress: progress,
              isCancelled: cancelled,
            );
    } catch (_) {
      response = const MutationResponse(
        state: 'uncertain',
        message: '上传结果待核实，请刷新目录核对，切勿重复上传',
      );
    }
    if (identical(_activeCancelToken, cancelToken)) {
      _activeCancelToken = null;
    }
    if (isDisposed) return response;
    // Never rewrite an already-committed or uncertain server upload into
    // `notSubmitted`: only cooperative cancellation before commit may cancel.
    final honorCancel =
        canCancel &&
        cancelToken.cancelled &&
        response.state != 'accepted' &&
        response.state != 'uncertain';
    final outcome = honorCancel
        ? const MutationResponse(state: 'notSubmitted', message: '已取消上传')
        : response;
    if (_activeTransfer?.id != taskId) return outcome;
    final finalPhase = honorCancel
        ? BhpanTransferPhase.cancelled
        : switch (response.state) {
            'accepted' => BhpanTransferPhase.completed,
            'uncertain' => BhpanTransferPhase.uncertain,
            _ => BhpanTransferPhase.failed,
          };
    _activeTransfer = _activeTransfer?.copyWith(
      phase: finalPhase,
      transferredBytes: finalPhase == BhpanTransferPhase.completed
          ? payload.length
          : _activeTransfer!.transferredBytes,
      message: outcome.message,
    );
    notifyListeners();
    return outcome;
  }

  Future<BhpanDownloadRead> downloadItem(
    BhpanItem item, {
    bool holdForSave = false,
  }) async {
    final currentGateway = gateway;
    if (isDisposed || currentGateway == null || hasRunningTransfer) {
      return const BhpanDownloadRead(failure: FailureCode.serviceUnavailable);
    }
    final taskId = 'tx-${++_seq}';
    final cancelToken = _TransferCancelToken();
    _activeCancelToken = cancelToken;
    _activeTransfer = BhpanTransferTask(
      id: taskId,
      name: item.name,
      isUpload: false,
      phase: BhpanTransferPhase.downloading,
      transferredBytes: 0,
      totalBytes: item.sizeBytes ?? 0,
    );
    notifyListeners();

    BhpanDownloadRead result;
    try {
      result = await currentGateway.downloadBhpanFile(
        item.id,
        scope: item.scope,
      );
    } catch (_) {
      result = const BhpanDownloadRead(failure: FailureCode.serviceUnavailable);
    }
    if (identical(_activeCancelToken, cancelToken)) {
      _activeCancelToken = null;
    }
    if (isDisposed) {
      return const BhpanDownloadRead(failure: FailureCode.invalidRequest);
    }
    if (cancelToken.cancelled) {
      if (_activeTransfer?.id == taskId) {
        _activeTransfer = _activeTransfer?.copyWith(
          phase: BhpanTransferPhase.cancelled,
          message: '已取消下载',
        );
        notifyListeners();
      }
      return const BhpanDownloadRead(failure: FailureCode.invalidRequest);
    }
    if (_activeTransfer?.id != taskId) return result;
    if (result.failure == null && result.bytes != null) {
      // The platform saver still owns this file's bytes while the user picks
      // a destination. Keep the single transfer slot until it returns.
      _activeTransfer = _activeTransfer?.copyWith(
        phase: holdForSave
            ? BhpanTransferPhase.downloading
            : BhpanTransferPhase.completed,
        canCancel: false,
        transferredBytes: result.bytes!.length,
        totalBytes: result.bytes!.length,
        message: holdForSave ? '等待系统保存结果' : '已准备好“${result.name ?? item.name}”',
      );
    } else {
      _activeTransfer = _activeTransfer?.copyWith(
        phase: BhpanTransferPhase.failed,
        message: bhpanFailureMessage(
          result.failure ?? FailureCode.serviceUnavailable,
        ),
      );
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _activeCancelToken?.cancelled = true;
    _activeCancelToken = null;
    super.dispose();
  }
}
