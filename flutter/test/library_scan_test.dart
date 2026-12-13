import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/library_books.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/qr_scanner.dart';
import 'package:ginkgo_mirror/features/library/library_books_page.dart';
import 'package:ginkgo_mirror/features/library/library_page.dart';
import 'package:ginkgo_mirror/features/library/library_seat_page.dart';
import 'package:ginkgo_mirror/main.dart';

class _ScanTestLibraryService implements LibraryGateway {
  _ScanTestLibraryService({
    this.initialBookings = const [],
    this.resolution,
    this.resolutionCompleter,
    this.seatsBySlot = const {},
    this.actionResult = const MutationResponse(
      state: 'accepted',
      message: '学校已受理，请核对刷新后的预约记录',
    ),
  });

  List<LibraryBooking> initialBookings;
  LibraryQrResolutionResponse? resolution;
  Completer<LibraryQrResolutionResponse>? resolutionCompleter;
  Map<String, List<LibrarySeat>> seatsBySlot;
  MutationResponse reserveResult = const MutationResponse(
    state: 'accepted',
    message: '学校已受理，请核对刷新后的预约记录',
  );
  MutationResponse actionResult;

  final List<String> resolvedInputs = [];
  final List<(String areaId, String slotId)> seatQueries = [];
  final List<(String areaId, String seatId, String slotId)> reservations = [];
  final List<(String bookingId, String action)> performedActions = [];
  final List<(String query, int page)> bookSearches = [];
  final List<bool> bookingRefreshes = [];

  @override
  bool get isDemo => false;

  @override
  Future<LibraryBookingsResponse> libraryBookings({
    bool forceRefresh = false,
  }) async {
    bookingRefreshes.add(forceRefresh);
    return LibraryBookingsResponse(
      bookings: initialBookings,
      fromCache: false,
      stale: false,
    );
  }

  @override
  Future<LibraryQrResolutionResponse> resolveLibraryQr(String raw) {
    resolvedInputs.add(raw);
    if (resolutionCompleter != null) return resolutionCompleter!.future;
    return Future.value(
      resolution ??
          const LibraryQrResolutionResponse(
            kind: LibraryQrKind.unsupported,
            slots: [],
            activeBookings: [],
            message: '暂不支持该二维码类型',
          ),
    );
  }

  @override
  Future<LibrarySeatsResponse> librarySeats({
    required String areaId,
    required LibrarySlot slot,
  }) async {
    seatQueries.add((areaId, slot.id));
    return LibrarySeatsResponse(
      seats: seatsBySlot[slot.id] ?? const [],
    );
  }

  @override
  Future<MutationResponse> reserveLibrarySeat({
    required String areaId,
    required String seatId,
    required LibrarySlot slot,
  }) async {
    reservations.add((areaId, seatId, slot.id));
    return reserveResult;
  }

  @override
  Future<MutationResponse> performLibraryAction(
    String bookingId,
    String action,
  ) async {
    performedActions.add((bookingId, action));
    return actionResult;
  }

  @override
  Future<BookPageRead> libraryBooks({
    required String query,
    required int page,
    String sort = 'relevance',
    bool descending = true,
  }) async {
    bookSearches.add((query, page));
    return const BookPageRead(
      data: BookPage(
        page: 1,
        pageSize: 20,
        total: 1,
        actualTotal: 1,
        hasMore: false,
        items: [
          BookHit(
            bibId: 'B1',
            title: '算法导论',
            author: 'Cormen',
            publisher: '机械工业出版社',
            year: '2013',
            callno: 'TP301.6/1',
            isbn: '9787111407010',
          ),
        ],
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

const _slot1 = LibrarySlot(
  id: '2026-12-11/1',
  day: '2026-12-11',
  start: '08:00',
  end: '12:00',
);
const _slot2 = LibrarySlot(
  id: '2026-12-11/2',
  day: '2026-12-11',
  start: '13:00',
  end: '18:00',
);

const _freeSeat = LibrarySeat(
  id: '5081',
  name: '501',
  statusName: '空闲',
  available: true,
);
const _busySeat = LibrarySeat(
  id: '5081',
  name: '501',
  statusName: '正在使用',
  available: false,
);

void main() {
  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('hides scan entries when qrScanner is null (Windows/desktop)', (
    tester,
  ) async {
    setPhoneSize(tester);
    final service = _ScanTestLibraryService();
    await tester.pumpWidget(
      ginkgoApp(home: LibraryPage(service: service)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-qr-scan')), findsNothing);

    await tester.pumpWidget(
      ginkgoApp(home: LibraryBooksPage(service: service)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-books-scan')), findsNothing);
  });

  testWidgets(
    'seat QR allows slot switching, seat re-check, confirmation, and readback',
    (tester) async {
      setPhoneSize(tester);
      final service = _ScanTestLibraryService(
        resolution: const LibraryQrResolutionResponse(
          kind: LibraryQrKind.librarySeat,
          areaId: '23',
          areaName: '四层中文借阅室东区',
          seatId: '5081',
          seat: _busySeat,
          slots: [_slot1, _slot2],
          defaultSlotId: '2026-12-11/1',
          activeBookings: [],
          message: '该座位当前不可预约',
        ),
        seatsBySlot: {
          '2026-12-11/2': [_freeSeat],
        },
      );
      await tester.pumpWidget(
        ginkgoApp(
          home: LibraryPage(
            service: service,
            platformActions: PlatformActions(
              qrScanner: (_, {mode = QrScanMode.library}) async =>
                  'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library-qr-scan')));
      await tester.pumpAndSettle();

      expect(service.resolvedInputs, [
        'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
      ]);
      expect(find.text('四层中文借阅室东区'), findsOneWidget);
      expect(find.text('501 号座位'), findsOneWidget);
      expect(find.text('该座位当前已被占用'), findsOneWidget);

      await tester.tap(find.byKey(const Key('scan-slot-2026-12-11/2')));
      await tester.pumpAndSettle();
      expect(service.seatQueries, [('23', '2026-12-11/2')]);
      expect(find.byKey(const Key('scan-reserve-button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('scan-reserve-button')));
      await tester.pumpAndSettle();
      expect(find.text('确认预约？'), findsOneWidget);

      await tester.tap(find.text('确认预约'));
      await tester.pumpAndSettle();
      expect(service.reservations, [('23', '5081', '2026-12-11/2')]);
      expect(service.bookingRefreshes.last, isTrue);
    },
  );

  testWidgets(
    'matched booking executes action via controller and blocks uncertain double-submit',
    (tester) async {
      setPhoneSize(tester);
      const booking = LibraryBooking(
        id: 'b501',
        title: '四层中文借阅室东区 · 501',
        areaName: '四层中文借阅室东区',
        seatNumber: '501',
        seatId: '5081',
        areaId: '23',
        day: '2026-12-11',
        startTime: '08:00',
        endTime: '12:00',
        statusName: '已预约',
        actions: ['signin', 'cancel'],
      );
      final service = _ScanTestLibraryService(
        initialBookings: const [booking],
        actionResult: const MutationResponse(
          state: 'uncertain',
          message: '操作结果待核实',
        ),
        resolution: const LibraryQrResolutionResponse(
          kind: LibraryQrKind.librarySeat,
          areaId: '23',
          areaName: '四层中文借阅室东区',
          seatId: '5081',
          seat: _busySeat,
          slots: [_slot1],
          defaultSlotId: '2026-12-11/1',
          matchedBooking: booking,
          activeBookings: [booking],
          message: '已匹配当前座位预约',
        ),
      );
      await tester.pumpWidget(
        ginkgoApp(
          home: LibraryPage(
            service: service,
            platformActions: PlatformActions(
              qrScanner: (_, {mode = QrScanMode.library}) async =>
                  'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library-qr-scan')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('签到入座 / 返回').last);
      await tester.pumpAndSettle();
      expect(find.text('确认签到入座 / 返回？'), findsOneWidget);

      await tester.tap(find.text('签到入座 / 返回').last);
      await tester.pumpAndSettle();
      expect(service.performedActions, [('b501', 'signin')]);

      // Uncertain outcome must keep the same action disabled against replay.
      await tester.tap(find.text('签到入座 / 返回').last);
      await tester.pumpAndSettle();
      expect(service.performedActions.length, 1);
    },
  );

  testWidgets(
    'occupied seat navigates to area seat list',
    (tester) async {
      setPhoneSize(tester);
      final occupiedService = _ScanTestLibraryService(
        resolution: const LibraryQrResolutionResponse(
          kind: LibraryQrKind.librarySeat,
          areaId: '23',
          areaName: '四层中文借阅室东区',
          seatId: '5081',
          seat: _busySeat,
          slots: [_slot1],
          defaultSlotId: '2026-12-11/1',
          activeBookings: [],
          message: '该座位当前不可预约',
        ),
        seatsBySlot: {
          '2026-12-11/1': [_busySeat],
        },
      );
      await tester.pumpWidget(
        ginkgoApp(
          home: LibraryPage(
            service: occupiedService,
            platformActions: PlatformActions(
              qrScanner: (_, {mode = QrScanMode.library}) async =>
                  'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library-qr-scan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan-open-area-seats')));
      await tester.pumpAndSettle();
      expect(find.byType(LibrarySeatPage), findsOneWidget);
    },
  );

  testWidgets(
    'zero slots surfaces other active booking and empty-slot notice',
    (tester) async {
      setPhoneSize(tester);
      const otherBooking = LibraryBooking(
        id: 'b999',
        title: '三层西区 · 102',
        areaName: '三层西区',
        seatNumber: '102',
        seatId: '9999',
        areaId: '24',
        day: '2026-12-11',
        startTime: '08:00',
        endTime: '22:00',
        statusName: '使用中',
        actions: ['leave', 'checkout'],
      );
      final zeroSlotService = _ScanTestLibraryService(
        initialBookings: const [otherBooking],
        resolution: const LibraryQrResolutionResponse(
          kind: LibraryQrKind.librarySeat,
          areaId: '23',
          areaName: '四层中文借阅室东区',
          seatId: '5081',
          slots: [],
          activeBookings: [otherBooking],
          message: '该区域当前暂无可预约时段',
        ),
      );
      await tester.pumpWidget(
        ginkgoApp(
          home: LibraryPage(
            service: zeroSlotService,
            platformActions: PlatformActions(
              qrScanner: (_, {mode = QrScanMode.library}) async =>
                  'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library-qr-scan')));
      await tester.pumpAndSettle();
      expect(find.text('当前已有其他座位预约'), findsOneWidget);
      expect(find.text('该区域当前暂无可预约时段'), findsOneWidget);
    },
  );

  testWidgets('book ISBN routes from LibraryPage to LibraryBooksPage', (
    tester,
  ) async {
    setPhoneSize(tester);
    final service = _ScanTestLibraryService(
      resolution: const LibraryQrResolutionResponse(
        kind: LibraryQrKind.bookIsbn,
        isbn: '9787111407010',
        slots: [],
        activeBookings: [],
        message: '已识别图书 ISBN',
      ),
    );
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryPage(
          service: service,
          platformActions: PlatformActions(
            qrScanner: (_, {mode = QrScanMode.library}) async =>
                '9787111407010',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.pumpAndSettle();
    expect(find.byType(LibraryBooksPage), findsOneWidget);
    expect(service.bookSearches, [('9787111407010', 1)]);
  });

  testWidgets('LibraryBooksPage inline scan rejects invalid barcode cleanly', (
    tester,
  ) async {
    setPhoneSize(tester);
    final booksOnly = _ScanTestLibraryService();
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryBooksPage(
          service: booksOnly,
          qrScanner: (_, {mode = QrScanMode.library}) async => 'NOT-AN-ISBN',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-books-scan')));
    await tester.pumpAndSettle();
    expect(booksOnly.bookSearches, isEmpty);
    expect(find.text('未识别到有效的 13 位 ISBN 条码'), findsOneWidget);
  });

  testWidgets('unsupported QR notifies cleanly and service swap drops stale scan', (
    tester,
  ) async {
    setPhoneSize(tester);
    final unsupportedService = _ScanTestLibraryService();
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryPage(
          service: unsupportedService,
          platformActions: PlatformActions(
            qrScanner: (_, {mode = QrScanMode.library}) async =>
                'https://example.com/random',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.pumpAndSettle();
    expect(find.text('暂不支持该二维码'), findsOneWidget);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();

    final completer = Completer<LibraryQrResolutionResponse>();
    final firstService = _ScanTestLibraryService(resolutionCompleter: completer);
    final secondService = _ScanTestLibraryService();
    final actions = PlatformActions(
      qrScanner: (_, {mode = QrScanMode.library}) async =>
          'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
    );

    await tester.pumpWidget(
      ginkgoApp(home: LibraryPage(service: firstService, platformActions: actions)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.pump();

    // Swap service (simulating account change) while QR resolution is in flight.
    await tester.pumpWidget(
      ginkgoApp(home: LibraryPage(service: secondService, platformActions: actions)),
    );
    await tester.pump();
    completer.complete(
      const LibraryQrResolutionResponse(
        kind: LibraryQrKind.librarySeat,
        areaId: '23',
        areaName: '四层中文借阅室东区',
        seatId: '5081',
        seat: _freeSeat,
        slots: [_slot1],
        defaultSlotId: '2026-12-11/1',
        activeBookings: [],
        message: '该座位当前可预约',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('501 号座位'), findsNothing);
  });

  testWidgets('stale controller bookings never hide fresh QR matched booking', (
    tester,
  ) async {
    setPhoneSize(tester);
    const matched = LibraryBooking(
      id: 'b-fresh',
      title: '四层中文借阅室东区 · 501',
      areaName: '四层中文借阅室东区',
      seatNumber: '501',
      seatId: '5081',
      areaId: '23',
      day: '2026-12-11',
      startTime: '08:00',
      endTime: '22:00',
      statusName: '已预约',
      actions: ['signin', 'cancel'],
    );
    final service = _ScanTestLibraryService(
      // Pre-existing LibraryPage snapshot is empty (stale).
      initialBookings: const [],
      resolution: const LibraryQrResolutionResponse(
        kind: LibraryQrKind.librarySeat,
        areaId: '23',
        areaName: '四层中文借阅室东区',
        seatId: '5081',
        seat: _busySeat,
        slots: [_slot1],
        defaultSlotId: '2026-12-11/1',
        matchedBooking: matched,
        activeBookings: [matched],
        message: '已匹配当前座位预约',
      ),
    );
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryPage(
          service: service,
          platformActions: PlatformActions(
            qrScanner: (_, {mode = QrScanMode.library}) async =>
                'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.pumpAndSettle();

    expect(find.text('当前座位预约'), findsOneWidget);
    expect(find.byKey(const Key('library-action-b-fresh-signin')), findsOneWidget);
  });

  testWidgets('post-reserve refreshes same slot and locks uncertain writes', (
    tester,
  ) async {
    setPhoneSize(tester);
    final service = _ScanTestLibraryService(
      seatsBySlot: {
        '2026-12-11/1': const [_freeSeat],
      },
      resolution: const LibraryQrResolutionResponse(
        kind: LibraryQrKind.librarySeat,
        areaId: '23',
        areaName: '四层中文借阅室东区',
        seatId: '5081',
        seat: _freeSeat,
        slots: [_slot1],
        defaultSlotId: '2026-12-11/1',
        activeBookings: [],
        message: '该座位当前可预约',
      ),
    )..reserveResult = const MutationResponse(
        state: 'uncertain',
        message: '预约结果待核实，请刷新预约记录，勿重复提交',
      );
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryPage(
          service: service,
          platformActions: PlatformActions(
            qrScanner: (_, {mode = QrScanMode.library}) async =>
                'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('scan-reserve-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认预约'));
    await tester.pumpAndSettle();

    // Same slot was re-queried after reservation.
    expect(service.reservations, [('23', '5081', '2026-12-11/1')]);
    expect(service.seatQueries, [('23', '2026-12-11/1')]);

    // Button stays disabled after uncertain outcome even if seat came back free.
    final button = tester.widget<CupertinoButton>(
      find.byKey(const Key('scan-reserve-button')),
    );
    expect(button.onPressed, isNull);
    await tester.tap(find.byKey(const Key('scan-reserve-button')));
    await tester.pumpAndSettle();
    expect(service.reservations.length, 1);
  });

  testWidgets('double-tap scan opens once and invalid QR shows specific copy', (
    tester,
  ) async {
    setPhoneSize(tester);
    final scanGate = Completer<String?>();
    var scanCount = 0;
    final service = _ScanTestLibraryService(
      resolution: const LibraryQrResolutionResponse(
        kind: LibraryQrKind.unsupported,
        slots: [],
        activeBookings: [],
        message: '二维码无效',
        failure: FailureCode.businessRejected,
        failureDetail: 'library_qr_invalid',
      ),
    );
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryPage(
          service: service,
          platformActions: PlatformActions(
            qrScanner: (_, {mode = QrScanMode.library}) {
              scanCount++;
              return scanGate.future;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.tap(find.byKey(const Key('library-qr-scan')));
    await tester.pump();
    expect(scanCount, 1);

    scanGate.complete('https://booking.lib.buaa.edu.cn/reserve/s/dead');
    await tester.pumpAndSettle();
    expect(
      find.text('该座位二维码无效或已停用，请确认后重试或手动选座。'),
      findsOneWidget,
    );
  });

  testWidgets('LibraryBooksPage invalid barcode retry re-scans without network copy', (
    tester,
  ) async {
    setPhoneSize(tester);
    final booksOnly = _ScanTestLibraryService();
    final answers = ['NOT-AN-ISBN', '9787111407010'];
    var idx = 0;
    await tester.pumpWidget(
      ginkgoApp(
        home: LibraryBooksPage(
          service: booksOnly,
          qrScanner: (_, {mode = QrScanMode.library}) async => answers[idx++],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('library-books-scan')));
    await tester.pumpAndSettle();
    expect(find.text('未识别到有效的 13 位 ISBN 条码'), findsOneWidget);
    expect(find.text('请检查网络后重试。'), findsNothing);
    expect(find.text('重新扫码'), findsOneWidget);

    await tester.tap(find.text('重新扫码'));
    await tester.pumpAndSettle();
    expect(idx, 2);
    expect(booksOnly.bookSearches, [('9787111407010', 1)]);
  });
}
