import 'dart:convert';
import 'dart:typed_data';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';

/// Synthetic A4-proportion (210x297) document preview PNG for demo mode.
final Uint8List _demoPreviewPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAANIAAAEpCAIAAABp2et7AAAC8UlEQVR42u3bsQ2DQBBFQZqgHHqjFEKHVGERIALkAggI6MJ0wEpYPuBunn4FaKI9US3rZpZ4lU9gl7H7SknCTtgJOwk7YSdhJ+wk7ISdhJ2wE3YSdsJOwk7YSdgpV3Z129jBIMMOO+ywww477LDDDjvssMMOO+ywww477LAz7LDDDjvssMMOO+yww07CTthJ2Ak7CTthJ+ywE3bCTronu2H6WLHDzrAz7LCz3NhJ2Ak7CTthJ+ywE3bCTsJO2EnYCTsJO2En7H5j9x5nK2TYGXaGHXaGnWGHnWFn2LnbyblY2EnYCTsJO2EnYSfshJ1XCi8Q2Bl22GGHnWGHHXbYGXaGnbudnIuFHXbCTthJ2Ak7CTthJ/2Tnfu+Vw3sDDvDDjvDzrDDzrAz7CTnYmEnYSfsJOyEnbDDTtgJuzj3+vz+2sfOsMMOO+yww86www477Aw7dzthJ+wk7ISdhJ2wk7ATdhJ2wk7Y+RzCTthJ2Ak7CTthJ2En7IQddnoSO/90+W8NO8POsMPOsDPssDPsDDvJuVjYSdgJOwk7YSfssBN2wi7OBd+bBHaGnWGHnWFn2GFn2Bl2EnbCTsJO2EnYCTthh52wE3ZxbvreMLAz7Aw77Aw7ww47w86wk5yLhZ2EnbCTsBN2wg47YSfs4lzty/mbHzvDzrDDDjvsDDvssMPOsHO3E3bCTsJO2EnYCTsJO2En7LATdsJOwk7YSdgJOwk7YSfssBN2wk66Izv/a/kbDTvDzrDDzrAz7LAz7Aw7CTthJ2En7CTshJ2ww07YCbs4d3wvENgZdoYddoadYYcddtgZdhJ2wk7CTthJ2Ak7YYedsBN2cW79T3kbwA477LDDDjvssMMOO+ywww477NzthJ2EnbATdtgJO2EnYSfsJOyEnYSdsJOwE3bCTsJO2EnYCbvs6l796fl62GGHHXbYYYcddthhJ2En7CTshJ2EnbATdtgJO2EnYSfsJOyEnYSdsBN22Ak7lcfOLOWwswu2A1CbxTQnq3yhAAAAAElFTkSuQmCC',
);

mixin DemoCloudPrint implements CloudPrintGateway {
  @override
  Future<CloudPrintJobsRead> loadCloudPrintJobs() async =>
      const CloudPrintJobsRead(
        jobs: [
          CloudPrintJob(
            id: '90001',
            name: '合成实验报告.pdf',
            date: '2026-12-17',
            time: '10:15:00',
            rawCreateTime: '101500',
            pages: 3,
            copies: 1,
          ),
          CloudPrintJob(
            id: '90002',
            name: '合成复习讲义.docx',
            date: '2026-12-17',
            time: '11:30:20',
            rawCreateTime: '113020',
            pages: 8,
            copies: 2,
          ),
        ],
      );

  @override
  Future<CloudPrintPreviewRead> loadCloudPrintPreview({
    required String jobId,
    required String rawCreateTime,
    required int page,
  }) async => CloudPrintPreviewRead(pngBytes: _demoPreviewPng);

  @override
  Future<CloudPrintStationsRead> loadCloudPrintStations() async =>
      const CloudPrintStationsRead(
        stations: [
          CloudPrintStation(
            name: '一层大厅 1 号机（合成）',
            group: '学院路图书馆',
            state: CloudPrintStationState.idle,
            papers: ['A4', 'A3'],
            capabilities: ['打印', '复印', '扫描', '彩色'],
          ),
          CloudPrintStation(
            name: '二层阅览区 2 号机（合成）',
            group: '学院路图书馆',
            state: CloudPrintStationState.busy,
            papers: ['A4'],
            capabilities: ['打印', '复印'],
          ),
          CloudPrintStation(
            name: '沙河三层 1 号机（合成）',
            group: '沙河图书馆',
            state: CloudPrintStationState.unavailable,
            papers: ['A4'],
            capabilities: ['打印', '扫描'],
          ),
        ],
      );

  @override
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  }) async => const MutationResponse(
    state: 'notSubmitted',
    message: '演示模式不会向图书馆云打印提交上传',
  );

  @override
  Future<MutationResponse> deleteCloudPrintJob(String jobId) async =>
      const MutationResponse(
        state: 'notSubmitted',
        message: '演示模式不会删除图书馆云打印队列中的文档',
      );
}
