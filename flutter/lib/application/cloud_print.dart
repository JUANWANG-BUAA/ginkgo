import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';

/// Maximum single-file payload allowed by library cloud print (32 MiB).
const int kCloudPrintMaxBytes = 32 * 1024 * 1024;

/// Maximum files selected in one batch to keep in-memory upload predictable.
const int kCloudPrintMaxBatchFiles = 10;

/// Official portal link key registered in `student_services.rs`.
const String kCloudPrintOfficialServiceId = 'official-cloud-print';

const Set<String> _kCloudPrintSupportedExtensions = {
  'pdf',
  'jpg',
  'jpeg',
  'png',
  'heic',
  'doc',
  'docx',
  'xls',
  'xlsx',
  'xslx',
  'ppt',
  'pptx',
  'txt',
  'wps',
  'wpt',
  'dot',
  'rtf',
  'dotx',
  'docm',
  'dotm',
  'xml',
  'mht',
  'mhtml',
  'html',
  'htm',
  'xps',
  'odt',
  'xlsm',
  'xlsb',
  'csv',
  'xltx',
  'xltm',
  'xlt',
  'prn',
  'dif',
  'slk',
  'xla',
  'xlam',
  'ods',
  'dps',
  'dpt',
  'pot',
  'pps',
  'pptm',
  'potm',
  'ppsm',
};

enum CloudPrintColor {
  blackWhite('黑白'),
  color('彩色');

  const CloudPrintColor(this.label);
  final String label;
}

enum CloudPrintPaper {
  auto('自动'),
  a4('A4'),
  a3('A3');

  const CloudPrintPaper(this.label);
  final String label;
}

enum CloudPrintDuplex {
  simplex('单面'),
  shortEdge('短边双面'),
  longEdge('长边双面');

  const CloudPrintDuplex(this.label);
  final String label;
}

enum CloudPrintStationState {
  idle('空闲'),
  busy('忙碌'),
  unavailable('不可用'),
  closed('未开放');

  const CloudPrintStationState(this.label);
  final String label;
}

class CloudPrintOptions {
  const CloudPrintOptions({
    this.color = CloudPrintColor.blackWhite,
    this.paper = CloudPrintPaper.auto,
    this.duplex = CloudPrintDuplex.simplex,
    this.copies = 1,
    this.pageFrom,
    this.pageTo,
    this.convertJpegToPdf = true,
  });

  final CloudPrintColor color;
  final CloudPrintPaper paper;
  final CloudPrintDuplex duplex;
  final int copies;
  final int? pageFrom;
  final int? pageTo;
  final bool convertJpegToPdf;

  CloudPrintPaper effectivePaper({required bool disablesAutoPaper}) {
    if (paper == CloudPrintPaper.auto && disablesAutoPaper) {
      return CloudPrintPaper.a4;
    }
    return paper;
  }

  /// Returns `null` when valid, otherwise a user-facing validation hint.
  String? validationError({bool ignorePageRange = false}) {
    if (copies < 1 || copies > 999) {
      return '打印份数需在 1 至 999 之间';
    }
    if (ignorePageRange) return null;
    if (pageFrom == null && pageTo == null) return null;
    if (pageFrom == null || pageTo == null) {
      return '请同时填写起始页与结束页，或清空以打印全部页';
    }
    if (pageFrom! < 1 || pageTo! < pageFrom!) {
      return '页码范围无效（起始页需 ≥ 1 且不大于结束页）';
    }
    return null;
  }

  String summaryLine({
    required bool allDisablesAutoPaper,
    bool anyDisablesAutoPaper = false,
    required bool isImage,
  }) {
    final paperLabel =
        paper == CloudPrintPaper.auto &&
            !allDisablesAutoPaper &&
            anyDisablesAutoPaper
        ? '自动（图片/TXT 按 A4）'
        : effectivePaper(disablesAutoPaper: allDisablesAutoPaper).label;
    final range = isImage || pageFrom == null || pageTo == null
        ? '全部页'
        : '第 $pageFrom–$pageTo 页';
    return '${color.label} · $paperLabel · ${duplex.label} · $range · $copies 份';
  }

  CloudPrintOptions copyWith({
    CloudPrintColor? color,
    CloudPrintPaper? paper,
    CloudPrintDuplex? duplex,
    int? copies,
    int? pageFrom,
    int? pageTo,
    bool clearPageRange = false,
    bool? convertJpegToPdf,
  }) => CloudPrintOptions(
    color: color ?? this.color,
    paper: paper ?? this.paper,
    duplex: duplex ?? this.duplex,
    copies: copies ?? this.copies,
    pageFrom: clearPageRange ? null : (pageFrom ?? this.pageFrom),
    pageTo: clearPageRange ? null : (pageTo ?? this.pageTo),
    convertJpegToPdf: convertJpegToPdf ?? this.convertJpegToPdf,
  );
}

class CloudPrintFileValidation {
  const CloudPrintFileValidation({
    required this.supported,
    required this.isImage,
    required this.isJpeg,
    required this.isTxt,
    required this.disablesAutoPaper,
    this.error,
  });

  final bool supported;
  final bool isImage;
  final bool isJpeg;
  final bool isTxt;
  final bool disablesAutoPaper;
  final String? error;
}

CloudPrintFileValidation validateCloudPrintCandidate(String name, int size) {
  final trimmed = name.trim();
  if (trimmed.isEmpty ||
      trimmed.length > 240 ||
      trimmed != name ||
      RegExp(r'[\x00-\x1f\x7f/\\"]').hasMatch(trimmed)) {
    return const CloudPrintFileValidation(
      supported: false,
      isImage: false,
      isJpeg: false,
      isTxt: false,
      disablesAutoPaper: false,
      error: '文件名包含非法字符或过长',
    );
  }
  if (size <= 0) {
    return const CloudPrintFileValidation(
      supported: false,
      isImage: false,
      isJpeg: false,
      isTxt: false,
      disablesAutoPaper: false,
      error: '空文件无法上传',
    );
  }
  if (size > kCloudPrintMaxBytes) {
    return const CloudPrintFileValidation(
      supported: false,
      isImage: false,
      isJpeg: false,
      isTxt: false,
      disablesAutoPaper: false,
      error: '文件超过 32 MiB 限制',
    );
  }
  final dot = trimmed.lastIndexOf('.');
  final ext = dot >= 0 && dot + 1 < trimmed.length
      ? trimmed.substring(dot + 1).toLowerCase()
      : '';
  if (!_kCloudPrintSupportedExtensions.contains(ext)) {
    return const CloudPrintFileValidation(
      supported: false,
      isImage: false,
      isJpeg: false,
      isTxt: false,
      disablesAutoPaper: false,
      error: '官网未支持该格式，请转为 PDF 或常见文档/图片',
    );
  }
  final isJpeg = ext == 'jpg' || ext == 'jpeg';
  final isImage = isJpeg || ext == 'png' || ext == 'heic';
  final isTxt = ext == 'txt';
  return CloudPrintFileValidation(
    supported: true,
    isImage: isImage,
    isJpeg: isJpeg,
    isTxt: isTxt,
    disablesAutoPaper: isImage || isTxt,
  );
}

String formatCloudPrintBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KiB';
  final mb = kb / 1024;
  return '${mb.toStringAsFixed(mb >= 10 ? 1 : 2)} MiB';
}

/// Picker reference and selection metadata, scoped to the open page.
class CloudPrintSelectedFile {
  const CloudPrintSelectedFile({
    required this.id,
    required this.name,
    required this.source,
    required this.size,
    required this.validation,
    this.modified,
  });

  final String id;
  final String name;
  final XFile source;
  final int size;
  final DateTime? modified;
  final CloudPrintFileValidation validation;
}

class CloudPrintUploadRecord {
  const CloudPrintUploadRecord({
    required this.fileName,
    required this.state,
    required this.message,
  });

  final String fileName;
  final String state;
  final String message;

  bool get isAccepted => state == 'accepted';
  bool get isRejected => state == 'rejected';
  bool get isUncertain => state == 'uncertain';
}

class CloudPrintJob {
  const CloudPrintJob({
    required this.id,
    required this.name,
    required this.date,
    required this.time,
    required this.rawCreateTime,
    this.pages,
    required this.copies,
  });

  final String id;
  final String name;
  final String date;
  final String time;
  final String rawCreateTime;
  final int? pages;
  final int copies;

  bool get isRawImage {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot + 1 >= name.length) return false;
    final ext = name.substring(dot + 1).toLowerCase();
    return ext == 'jpg' || ext == 'jpeg' || ext == 'png' || ext == 'heic';
  }
}

class CloudPrintJobsRead {
  const CloudPrintJobsRead({
    this.jobs = const [],
    this.failure,
    this.failureDetail,
  });

  final List<CloudPrintJob> jobs;
  final FailureCode? failure;
  final String? failureDetail;
}

class CloudPrintPreviewRead {
  const CloudPrintPreviewRead({
    this.pngBytes,
    this.failure,
    this.failureDetail,
  });

  final Uint8List? pngBytes;
  final FailureCode? failure;
  final String? failureDetail;

  bool get isImagePreviewUnsupported =>
      failure == FailureCode.businessRejected &&
      failureDetail == 'cloud_print_code_1';
}

class CloudPrintStation {
  const CloudPrintStation({
    required this.name,
    this.group,
    required this.state,
    required this.papers,
    required this.capabilities,
  });

  final String name;
  final String? group;
  final CloudPrintStationState state;
  final List<String> papers;
  final List<String> capabilities;
}

class CloudPrintStationsRead {
  const CloudPrintStationsRead({
    this.stations = const [],
    this.failure,
    this.failureDetail,
  });

  final List<CloudPrintStation> stations;
  final FailureCode? failure;
  final String? failureDetail;
}

/// Application port for library cloud print (upload queue, page preview,
/// print stations, single non-retried upload and queue removal).
abstract interface class CloudPrintGateway {
  Future<CloudPrintJobsRead> loadCloudPrintJobs();
  Future<CloudPrintPreviewRead> loadCloudPrintPreview({
    required String jobId,
    required String rawCreateTime,
    required int page,
  });
  Future<CloudPrintStationsRead> loadCloudPrintStations();
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  });
  Future<MutationResponse> deleteCloudPrintJob(String jobId);
}

/// Optional native path for large uploads. Byte-only gateways remain supported.
abstract interface class BufferedCloudPrintGateway
    implements CloudPrintGateway, UploadBufferFactory {
  Future<MutationResponse> uploadCloudPrintFilePayload({
    required String name,
    required UploadPayload payload,
    required CloudPrintOptions options,
  });
}
