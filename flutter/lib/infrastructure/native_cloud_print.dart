import 'dart:typed_data';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/infrastructure/native_command.dart';
import 'package:ginkgo_mirror/infrastructure/native_upload_buffer.dart';
import 'package:ginkgo_mirror/src/rust/api/live/upload_buffer.dart' as staging;
import 'package:ginkgo_mirror/src/rust/api/live/cloud_print.dart' as live;

live.CloudPrintOptionsDto _encodeOptions(CloudPrintOptions options) =>
    live.CloudPrintOptionsDto(
      color: switch (options.color) {
        CloudPrintColor.blackWhite => live.CloudPrintColorDto.blackWhite,
        CloudPrintColor.color => live.CloudPrintColorDto.color,
      },
      paper: switch (options.paper) {
        CloudPrintPaper.auto => live.CloudPrintPaperDto.auto,
        CloudPrintPaper.a4 => live.CloudPrintPaperDto.a4,
        CloudPrintPaper.a3 => live.CloudPrintPaperDto.a3,
      },
      duplex: switch (options.duplex) {
        CloudPrintDuplex.simplex => live.CloudPrintDuplexDto.simplex,
        CloudPrintDuplex.shortEdge => live.CloudPrintDuplexDto.shortEdge,
        CloudPrintDuplex.longEdge => live.CloudPrintDuplexDto.longEdge,
      },
      copies: options.copies,
      pageFrom: options.pageFrom,
      pageTo: options.pageTo,
      convertJpegToPdf: options.convertJpegToPdf,
    );

CloudPrintStationState _decodeStationState(
  live.CloudPrintStationStateDto state,
) => switch (state) {
  live.CloudPrintStationStateDto.idle => CloudPrintStationState.idle,
  live.CloudPrintStationStateDto.busy => CloudPrintStationState.busy,
  live.CloudPrintStationStateDto.unavailable =>
    CloudPrintStationState.unavailable,
  live.CloudPrintStationStateDto.closed => CloudPrintStationState.closed,
};

CloudPrintJobsRead decodeCloudPrintJobs(live.CloudPrintJobsResponse response) =>
    CloudPrintJobsRead(
      jobs: List.unmodifiable(
        response.jobs.map(
          (job) => CloudPrintJob(
            id: job.id,
            name: job.name,
            date: job.date,
            time: job.time,
            rawCreateTime: job.rawCreateTime,
            pages: job.pages,
            copies: job.copies,
          ),
        ),
      ),
      failure: response.failure,
      failureDetail: response.failureDetail,
    );

CloudPrintPreviewRead decodeCloudPrintPreview(
  live.CloudPrintPreviewResponse response,
) => CloudPrintPreviewRead(
  pngBytes: response.pngBytes,
  failure: response.failure,
  failureDetail: response.failureDetail,
);

CloudPrintStationsRead decodeCloudPrintStations(
  live.CloudPrintStationsResponse response,
) => CloudPrintStationsRead(
  stations: List.unmodifiable(
    response.stations.map(
      (station) => CloudPrintStation(
        name: station.name,
        group: station.group,
        state: _decodeStationState(station.state),
        papers: List.unmodifiable(station.papers),
        capabilities: List.unmodifiable(station.capabilities),
      ),
    ),
  ),
  failure: response.failure,
  failureDetail: response.failureDetail,
);

mixin NativeCloudPrint implements BufferedCloudPrintGateway {
  String? get expectedAccount;

  @override
  Future<CloudPrintJobsRead> loadCloudPrintJobs() async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const CloudPrintJobsRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.cloudPrint,
      () async => decodeCloudPrintJobs(
        await boundedNativeRead(
          () => live.loadCloudPrintJobs(expectedAccount: owner),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<CloudPrintPreviewRead> loadCloudPrintPreview({
    required String jobId,
    required String rawCreateTime,
    required int page,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const CloudPrintPreviewRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.cloudPrint,
      () async => decodeCloudPrintPreview(
        await boundedNativeRead(
          () => live.loadCloudPrintPreview(
            expectedAccount: owner,
            jobId: jobId,
            rawCreateTime: rawCreateTime,
            page: page,
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<CloudPrintStationsRead> loadCloudPrintStations() async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const CloudPrintStationsRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.cloudPrint,
      () async => decodeCloudPrintStations(
        await boundedNativeRead(
          () => live.loadCloudPrintStations(expectedAccount: owner),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  }) => uploadCloudPrintFilePayload(
    name: name,
    payload: MemoryPayload(bytes),
    options: options,
  );

  @override
  Future<MutationResponse> uploadCloudPrintFilePayload({
    required String name,
    required UploadPayload payload,
    required CloudPrintOptions options,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再上传文档',
      );
    }
    try {
      return await boundedNativeWrite(
        () => switch (payload) {
          MemoryPayload(:final bytes) => live.uploadCloudPrintFile(
            expectedAccount: owner,
            name: name,
            bytes: bytes,
            options: _encodeOptions(options),
          ),
          BufferedPayload(:final sink) => staging.uploadBufferToCloudPrint(
            expectedAccount: owner,
            name: name,
            buffer: (sink as NativeUploadSink).buffer,
            options: _encodeOptions(options),
          ),
        },
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '上传结果待核实，请刷新待打印列表确认后再决定是否重传',
      );
    }
  }

  @override
  Future<MutationResponse> deleteCloudPrintJob(String jobId) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再操作队列',
      );
    }
    try {
      return await boundedNativeWrite(
        () => live.deleteCloudPrintJob(expectedAccount: owner, jobId: jobId),
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '删除结果待核实，请刷新待打印列表确认',
      );
    }
  }
}
