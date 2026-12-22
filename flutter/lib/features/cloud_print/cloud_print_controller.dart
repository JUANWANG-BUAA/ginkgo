import 'dart:async';

import 'package:cross_file/cross_file.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/delete_journal.dart';
import 'package:ginkgo_mirror/application/pending_deletes.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';

enum CloudPrintTab { queue, stations }

/// Manages independent queue reads, station reads, in-memory upload staging,
/// and single-attempt upload/delete mutations for library cloud print.
///
/// Uploading is intentionally decoupled from [loadingJobs] so a slow or failing
/// `PrintJob/Get` read never blocks the user from enqueuing documents.
class CloudPrintController extends SafeChangeNotifier {
  CloudPrintController(this.gateway);

  late final _deletes = PendingDeletes.forGateway(
    gateway,
    DeleteModule.cloudPrint,
  );

  final CloudPrintGateway? gateway;

  CloudPrintTab _tab = CloudPrintTab.queue;
  int _nextFileSeq = 0;
  int _selectionGeneration = 0;

  bool matchesSelection(
    List<CloudPrintSelectedFile> batch,
    CloudPrintOptions options,
  ) {
    final selected = validSelectedFiles;
    return identical(options, _options) &&
        batch.length == selected.length &&
        batch.indexed.every((entry) => identical(entry.$2, selected[entry.$1]));
  }

  // Queue state (null = not confirmed yet, [] = confirmed empty).
  List<CloudPrintJob>? _jobs;
  bool _loadingJobs = false;
  FailureCode? _jobsFailure;
  String? _jobsFailureDetail;
  int _jobsGeneration = 0;

  // Stations state (lazy loaded when switching to stations tab).
  List<CloudPrintStation>? _stations;
  bool _loadingStations = false;
  FailureCode? _stationsFailure;
  int _stationsGeneration = 0;

  // Upload staging & parameters (memory-only; never written to disk).
  final List<CloudPrintSelectedFile> _selectedFiles = [];
  String? _selectionNotice;
  CloudPrintOptions _options = const CloudPrintOptions();
  bool _uploading = false;
  String? _uploadingFileName;
  int _uploadingIndex = 0;
  int _uploadingTotal = 0;
  List<CloudPrintUploadRecord> _uploadRecords = const [];

  // Delete mutation state.
  String? _deletingJobId;
  MutationResponse? _deleteNotice;
  CloudPrintTab get tab => _tab;
  List<CloudPrintJob>? get jobs => _jobs;
  bool get loadingJobs => _loadingJobs;
  FailureCode? get jobsFailure => _jobsFailure;
  String? get jobsFailureDetail => _jobsFailureDetail;

  List<CloudPrintStation>? get stations => _stations;
  bool get loadingStations => _loadingStations;
  FailureCode? get stationsFailure => _stationsFailure;

  List<CloudPrintSelectedFile> get selectedFiles =>
      List.unmodifiable(_selectedFiles);
  List<CloudPrintSelectedFile> get validSelectedFiles =>
      List.unmodifiable(_selectedFiles.where((f) => f.validation.supported));
  String? get selectionNotice => _selectionNotice;
  CloudPrintOptions get options => _options;
  bool get uploading => _uploading;
  String? get uploadingFileName => _uploadingFileName;
  int get uploadingIndex => _uploadingIndex;
  int get uploadingTotal => _uploadingTotal;
  List<CloudPrintUploadRecord> get uploadRecords => _uploadRecords;

  String? get deletingJobId => _deletingJobId;
  MutationResponse? get deleteNotice => _deleteNotice;
  bool isDeleteUncertain(String jobId) => _deletes.blocked(jobId);

  bool get anyDisablesAutoPaper =>
      validSelectedFiles.any((f) => f.validation.disablesAutoPaper);
  bool get allDisablesAutoPaper =>
      validSelectedFiles.isNotEmpty &&
      validSelectedFiles.every((f) => f.validation.disablesAutoPaper);
  bool get allSelectedImages =>
      validSelectedFiles.isNotEmpty &&
      validSelectedFiles.every((f) => f.validation.isImage);
  bool get hasSelectedJpeg =>
      validSelectedFiles.any((f) => f.validation.isJpeg);
  bool get hasSelectedTxt => validSelectedFiles.any((f) => f.validation.isTxt);

  String? get optionsValidationError =>
      _options.validationError(ignorePageRange: allSelectedImages);

  bool get canSubmitUpload =>
      gateway != null &&
      !_uploading &&
      validSelectedFiles.isNotEmpty &&
      optionsValidationError == null;

  void selectTab(CloudPrintTab next) {
    if (_tab == next) return;
    _tab = next;
    notifyListeners();
    if (next == CloudPrintTab.stations &&
        _stations == null &&
        !_loadingStations) {
      unawaited(loadStations());
    }
  }

  Future<void> loadJobs({bool force = false}) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    if (_loadingJobs && !force) return;
    final token = ++_jobsGeneration;
    final startedAt = _deletes.revision;
    _loadingJobs = true;
    _jobsFailure = null;
    _jobsFailureDetail = null;
    notifyListeners();

    CloudPrintJobsRead result;
    try {
      result = await currentGateway.loadCloudPrintJobs();
    } catch (_) {
      result = const CloudPrintJobsRead(
        failure: FailureCode.serviceUnavailable,
      );
    }
    if (isDisposed || token != _jobsGeneration) return;
    if (result.failure == null) {
      await _deletes.confirmVisible(
        result.jobs.map((job) => job.id),
        startedAt: startedAt,
        isCurrent: () => !isDisposed && token == _jobsGeneration,
      );
      if (isDisposed || token != _jobsGeneration) return;
      _jobs = result.jobs;
      _jobsFailure = null;
      _jobsFailureDetail = null;
    } else {
      _jobsFailure = result.failure;
      _jobsFailureDetail = result.failureDetail;
      if (result.failure == FailureCode.sessionExpired ||
          result.failure == FailureCode.moduleAuthRequired) {
        _jobs = null;
      }
    }
    _loadingJobs = false;
    notifyListeners();
  }

  Future<void> loadStations({bool force = false}) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    if (_loadingStations && !force) return;
    final token = ++_stationsGeneration;
    _loadingStations = true;
    _stationsFailure = null;
    notifyListeners();

    CloudPrintStationsRead result;
    try {
      result = await currentGateway.loadCloudPrintStations();
    } catch (_) {
      result = const CloudPrintStationsRead(
        failure: FailureCode.serviceUnavailable,
      );
    }
    if (isDisposed || token != _stationsGeneration) return;
    _loadingStations = false;
    if (result.failure == null) {
      _stations = result.stations;
      _stationsFailure = null;
    } else {
      _stationsFailure = result.failure;
      if (result.failure == FailureCode.sessionExpired ||
          result.failure == FailureCode.moduleAuthRequired) {
        _stations = null;
      }
    }
    notifyListeners();
  }

  Future<void> addPickedFiles(List<XFile> files) async {
    if (isDisposed || _uploading || files.isEmpty) return;
    final generation = _selectionGeneration;
    bool stale() =>
        isDisposed || _uploading || generation != _selectionGeneration;
    _selectionNotice = null;
    var truncated = false;
    var readFailed = 0;
    final staged = <CloudPrintSelectedFile>[];
    final availableSlots = kCloudPrintMaxBatchFiles - _selectedFiles.length;

    for (final picked in files) {
      if (staged.length >= availableSlots) {
        truncated = true;
        break;
      }
      final name = picked.name.trim();
      final nameCheck = validateCloudPrintCandidate(name, 1);
      var size = 0;
      DateTime? modified;
      if (nameCheck.supported) {
        try {
          size = await picked.length();
          if (size > 0 && size <= kCloudPrintMaxBytes) {
            modified = await uploadModificationTime(picked);
          }
        } catch (_) {
          if (stale()) return;
          readFailed++;
          continue;
        }
      }
      if (stale()) return;
      staged.add(
        CloudPrintSelectedFile(
          id: 'file-${++_nextFileSeq}',
          name: name,
          source: picked,
          size: size,
          modified: modified,
          validation: nameCheck.supported
              ? validateCloudPrintCandidate(name, size)
              : nameCheck,
        ),
      );
    }

    final remaining = kCloudPrintMaxBatchFiles - _selectedFiles.length;
    if (remaining > 0 && staged.isNotEmpty) {
      if (staged.length > remaining) {
        truncated = true;
        _selectedFiles.addAll(staged.take(remaining));
      } else {
        _selectedFiles.addAll(staged);
      }
    } else if (staged.isNotEmpty) {
      truncated = true;
    }

    if (truncated && readFailed > 0) {
      _selectionNotice =
          '单次最多选择 $kCloudPrintMaxBatchFiles 个文件，另有 $readFailed 个文件读取失败。';
    } else if (truncated) {
      _selectionNotice = '单次最多选择 $kCloudPrintMaxBatchFiles 个文件，超出部分已忽略。';
    } else if (readFailed > 0) {
      _selectionNotice = '有 $readFailed 个文件无法读取，请确认文件权限后重选。';
    }
    notifyListeners();
  }

  void reportSelectionNotice(String message) {
    if (isDisposed) return;
    _selectionNotice = message;
    notifyListeners();
  }

  void removeSelectedFile(String id) {
    if (_uploading) return;
    _selectedFiles.removeWhere((item) => item.id == id);
    if (_selectedFiles.isEmpty) _selectionNotice = null;
    notifyListeners();
  }

  void clearSelectedFiles() {
    if (_uploading) return;
    _selectionGeneration++;
    _selectedFiles.clear();
    _selectionNotice = null;
    notifyListeners();
  }

  void clearUploadRecords() {
    if (_uploadRecords.isEmpty) return;
    _uploadRecords = const [];
    notifyListeners();
  }

  void clearDeleteNotice() {
    if (_deleteNotice == null) return;
    _deleteNotice = null;
    notifyListeners();
  }

  void setColor(CloudPrintColor color) {
    if (_uploading) return;
    _options = _options.copyWith(color: color);
    notifyListeners();
  }

  void setPaper(CloudPrintPaper paper) {
    if (_uploading) return;
    _options = _options.copyWith(paper: paper);
    notifyListeners();
  }

  void setDuplex(CloudPrintDuplex duplex) {
    if (_uploading) return;
    _options = _options.copyWith(duplex: duplex);
    notifyListeners();
  }

  void setCopies(int copies) {
    if (_uploading) return;
    final clamped = copies.clamp(1, 999);
    _options = _options.copyWith(copies: clamped);
    notifyListeners();
  }

  void setPageRange({int? from, int? to, bool clear = false}) {
    if (_uploading) return;
    _options = clear
        ? _options.copyWith(clearPageRange: true)
        : CloudPrintOptions(
            color: _options.color,
            paper: _options.paper,
            duplex: _options.duplex,
            copies: _options.copies,
            pageFrom: from,
            pageTo: to,
            convertJpegToPdf: _options.convertJpegToPdf,
          );
    notifyListeners();
  }

  void setConvertJpegToPdf(bool enabled) {
    if (_uploading) return;
    _options = _options.copyWith(convertJpegToPdf: enabled);
    notifyListeners();
  }

  /// Submits each valid selected file once after explicit user confirmation.
  /// Never auto-retries on uncertain outcomes.
  Future<void> submitSelectedUploads() async {
    final currentGateway = gateway;
    if (isDisposed || currentGateway == null || _uploading) return;
    final batch = validSelectedFiles;
    if (batch.isEmpty || optionsValidationError != null) return;
    final snapshotOptions = _options;

    _selectionGeneration++;
    _uploading = true;
    _uploadingIndex = 0;
    _uploadingTotal = batch.length;
    _uploadingFileName = null;
    _uploadRecords = const [];
    notifyListeners();

    final outcomes = <CloudPrintUploadRecord>[];
    var shouldRefreshQueue = false;

    for (var i = 0; i < batch.length; i++) {
      if (isDisposed) return;
      final file = batch[i];
      _uploadingIndex = i + 1;
      _uploadingFileName = file.name;
      notifyListeners();

      final fileOptions = file.validation.isImage
          ? snapshotOptions.copyWith(clearPageRange: true)
          : snapshotOptions;
      final lease = UploadBufferLease.tryAcquire(file.size);
      final MutationResponse response;
      try {
        response = lease == null
            ? const MutationResponse(
                state: 'notSubmitted',
                message: UploadBufferLease.busyMessage,
              )
            : await _uploadOne(currentGateway, file, fileOptions);
      } finally {
        lease?.release();
      }
      if (isDisposed) return;

      final record = CloudPrintUploadRecord(
        fileName: file.name,
        state: response.state,
        message: response.message,
      );
      outcomes.add(record);
      _uploadRecords = List.unmodifiable(outcomes);

      // Remove accepted or uncertain files from staged selection so the user
      // cannot accidentally double-submit an already-sent file.
      if (record.isAccepted || record.isUncertain) {
        _selectedFiles.removeWhere((item) => item.id == file.id);
        shouldRefreshQueue = true;
      }
      notifyListeners();
    }

    if (isDisposed) return;
    _uploading = false;
    _uploadingFileName = null;
    if (shouldRefreshQueue) {
      _options = _options.copyWith(clearPageRange: true);
    }
    notifyListeners();

    if (shouldRefreshQueue) {
      unawaited(loadJobs(force: true));
    }
  }

  Future<MutationResponse> _uploadOne(
    CloudPrintGateway target,
    CloudPrintSelectedFile file,
    CloudPrintOptions options,
  ) async {
    final UploadPayload payload;
    try {
      payload = await prepareUpload(
        file.source,
        factory: target is BufferedCloudPrintGateway ? target : null,
        size: file.size,
        limit: kCloudPrintMaxBytes,
        modified: file.modified,
        isCurrent: () => !isDisposed,
      );
    } catch (_) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '本地文件已变化或无法读取，请重新选择',
      );
    }
    try {
      if (isDisposed) {
        return const MutationResponse(state: 'notSubmitted', message: '页面已关闭');
      }
      if (target is BufferedCloudPrintGateway) {
        return await target.uploadCloudPrintFilePayload(
          name: file.name,
          payload: payload,
          options: options,
        );
      }
      return await target.uploadCloudPrintFile(
        name: file.name,
        bytes: (payload as MemoryPayload).bytes,
        options: options,
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '上传结果待核实，请刷新待打印列表确认后再决定是否重传',
      );
    } finally {
      payload.dispose();
    }
  }

  /// Deletes one queued print job once after explicit user confirmation.
  Future<void> deleteJob(CloudPrintJob job) async {
    final currentGateway = gateway;
    if (isDisposed ||
        currentGateway == null ||
        _deletingJobId != null ||
        isDeleteUncertain(job.id)) {
      return;
    }
    final generation = SessionMemoryCache.shared.generation;
    _deletingJobId = job.id;
    _deleteNotice = null;
    notifyListeners();

    MutationResponse response;
    try {
      response = await _deletes.submit(
        job.id,
        () => currentGateway.deleteCloudPrintJob(job.id),
        isCurrent: () =>
            !isDisposed && generation == SessionMemoryCache.shared.generation,
      );
    } catch (_) {
      response = const MutationResponse(
        state: 'uncertain',
        message: '删除结果待核实，请刷新待打印列表确认',
      );
    }
    if (isDisposed) return;

    _deletingJobId = null;
    _deleteNotice = response;
    if (response.state == 'accepted') {
      _jobs = _jobs?.where((item) => item.id != job.id).toList();
      notifyListeners();
      unawaited(loadJobs(force: true));
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _jobsGeneration++;
    _stationsGeneration++;
    _selectionGeneration++;
    _selectedFiles.clear();
    super.dispose();
  }
}

String cloudPrintFailureMessage(FailureCode code) => switch (code) {
  FailureCode.sessionExpired ||
  FailureCode.moduleAuthRequired => '本次未能确认图书馆云打印会话，请重新登录后重试，或前往云打印官网操作。',
  FailureCode.redirectLimit => '云打印认证跳转次数超限，请稍后重试或通过图书馆云打印官网核对。',
  FailureCode.changedResponse => '云打印接口返回结构发生变化，请稍后更新或前往官网核对。',
  FailureCode.accessPolicyDenied => '当前网络或权限限制访问云打印，请切换校园网/WebVPN 后重试。',
  FailureCode.businessRejected => '图书馆云打印服务器拒绝了本次请求。',
  FailureCode.networkUnreachable => '当前网络不可达，请检查网络或 WebVPN 连接后重试。',
  _ => '图书馆云打印服务暂不可用（队列查询偶发较慢，不影响直接上传文档）。',
};
