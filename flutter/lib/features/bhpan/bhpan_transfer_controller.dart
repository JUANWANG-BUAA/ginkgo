import 'dart:async';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

/// Reads and bounds a local picked file for Phase 1 in-memory upload without
/// throwing unhandled I/O exceptions or loading unbounded payloads into RAM.
Future<({String name, Uint8List? bytes, String? error})> readBhpanLocalUpload(
  XFile file,
) async {
  final fileName = file.name.trim();
  int? knownLength;
  try {
    knownLength = await file.length();
  } catch (_) {
    knownLength = null;
  }
  if (knownLength != null && knownLength > kBhpanSingleUploadMaxBytes) {
    return (
      name: fileName,
      bytes: null,
      error: '“$fileName”超过当前内存上传上限（100 MiB），大文件流式分片上传待后续实网阶段开放',
    );
  }
  Uint8List bytes;
  try {
    bytes = await file.readAsBytes();
  } catch (_) {
    return (
      name: fileName,
      bytes: null,
      error: '无法读取本地文件“$fileName”，请检查文件权限',
    );
  }
  if (bytes.length > kBhpanSingleUploadMaxBytes) {
    return (
      name: fileName,
      bytes: null,
      error: '“$fileName”超过当前内存上传上限（100 MiB），大文件流式分片上传待后续实网阶段开放',
    );
  }
  return (name: fileName, bytes: bytes, error: null);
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

  void cancelActive() {
    if (!hasRunningTransfer) return;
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
    required Uint8List bytes,
  }) async {
    final currentGateway = gateway;
    if (currentGateway == null || hasRunningTransfer) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '已有传输任务进行中或未定位目标目录',
      );
    }
    final nameErr = validateBhpanName(name);
    if (nameErr != null) {
      return MutationResponse(state: 'notSubmitted', message: nameErr);
    }

    final taskId = 'tx-${++_seq}';
    final cancelToken = _TransferCancelToken();
    _activeCancelToken = cancelToken;
    _activeTransfer = BhpanTransferTask(
      id: taskId,
      name: name,
      isUpload: true,
      phase: BhpanTransferPhase.queued,
      transferredBytes: 0,
      totalBytes: bytes.length,
    );
    notifyListeners();

    MutationResponse response;
    try {
      response = await currentGateway.uploadBhpanFile(
        parentId: folderId,
        scope: scope,
        name: name,
        bytes: bytes,
        isCancelled: () => cancelToken.cancelled || isDisposed,
        onProgress: (phase, transferred, total, channel) {
          if (isDisposed ||
              cancelToken.cancelled ||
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
        },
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
    if (_activeTransfer?.id != taskId) {
      return cancelToken.cancelled
          ? const MutationResponse(state: 'notSubmitted', message: '已取消上传')
          : response;
    }

    final finalPhase = cancelToken.cancelled
        ? BhpanTransferPhase.cancelled
        : switch (response.state) {
            'accepted' => BhpanTransferPhase.completed,
            'uncertain' => BhpanTransferPhase.uncertain,
            _ => BhpanTransferPhase.failed,
          };
    _activeTransfer = _activeTransfer?.copyWith(
      phase: finalPhase,
      transferredBytes: finalPhase == BhpanTransferPhase.completed
          ? bytes.length
          : _activeTransfer!.transferredBytes,
      message: cancelToken.cancelled ? '已取消上传' : response.message,
    );
    notifyListeners();
    return cancelToken.cancelled
        ? const MutationResponse(state: 'notSubmitted', message: '已取消上传')
        : response;
  }

  Future<BhpanDownloadRead> downloadItem(BhpanItem item) async {
    final currentGateway = gateway;
    if (currentGateway == null || hasRunningTransfer) {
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
    if (isDisposed) return result;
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
      _activeTransfer = _activeTransfer?.copyWith(
        phase: BhpanTransferPhase.completed,
        transferredBytes: result.bytes!.length,
        totalBytes: result.bytes!.length,
        message: '已准备好“${result.name ?? item.name}”',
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
