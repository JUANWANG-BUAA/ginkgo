import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/failure_message.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/features/library/library_controller.dart';
import 'package:ginkgo_mirror/features/library/library_scan_widgets.dart';
import 'package:ginkgo_mirror/features/library/library_widgets.dart';
import 'package:ginkgo_mirror/widgets/mutation_dialog.dart';

/// Modal sheet displaying scanned library seat state, matched booking actions,
/// or single-attempt slot selection and reservation confirmation.
class LibraryScanSheet extends StatefulWidget {
  const LibraryScanSheet({
    super.key,
    required this.service,
    required this.controller,
    required this.currentController,
    required this.resolution,
    required this.onOpenAreaSeats,
  });

  final LibrarySeatingGateway service;
  final LibraryController controller;
  final LibraryController Function() currentController;
  final LibraryQrResolutionResponse resolution;
  final ValueChanged<LibrarySlot> onOpenAreaSeats;

  @override
  State<LibraryScanSheet> createState() => _LibraryScanSheetState();
}

class _LibraryScanSheetState extends State<LibraryScanSheet> {
  LibrarySlot? _selectedSlot;
  LibrarySeat? _seat;
  bool _loadingSeat = false;
  String? _seatError;
  int _seatSerial = 0;
  bool _confirming = false;
  bool _reserving = false;
  bool _awaitingVerification = false;
  String? _sheetNotice;
  late final int _openedBookingRevision;
  bool _useControllerBookings = false;
  bool _hadMatchedBooking = false;

  String get _areaId => widget.resolution.areaId ?? '';
  String get _seatId => widget.resolution.seatId ?? '';
  String get _areaLabel => widget.resolution.areaName?.trim().isNotEmpty == true
      ? widget.resolution.areaName!.trim()
      : '区域 $_areaId';
  String get _seatLabel => _seat?.name.trim().isNotEmpty == true
      ? '${_seat!.name.trim()} 号座位'
      : '座位 $_seatId';

  @override
  void initState() {
    super.initState();
    _seat = widget.resolution.seat;
    _openedBookingRevision = widget.controller.bookingRevision;
    _hadMatchedBooking = widget.resolution.matchedBooking != null;
    widget.controller.addListener(_onControllerChanged);
    final defaultId = widget.resolution.defaultSlotId;
    if (widget.resolution.slots.isNotEmpty) {
      _selectedSlot = widget.resolution.slots.firstWhere(
        (slot) => slot.id == defaultId,
        orElse: () => widget.resolution.slots.first,
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    final c = widget.controller;
    if (c.bookingRevision != _openedBookingRevision &&
        c.bookings != null &&
        !c.loadingBookings &&
        c.bookingError == null &&
        c.bookings!.stale != true) {
      _useControllerBookings = true;
      final nowMatched = _matchedBooking() != null;
      if (_hadMatchedBooking && !nowMatched && _selectedSlot != null) {
        unawaited(_selectSlot(_selectedSlot!, force: true));
      }
      _hadMatchedBooking = nowMatched;
    }
  }

  static const _endedStatuses = {
    '取消', '已取消', '结束', '已结束', '已完成', '过期', '已过期', '失效', '已失效',
  };
  static const _activeStatuses = {'使用中', '进行中', '已签到', '暂离中', '已预约'};
  static const _activeActions = {'leave', 'checkout', 'signin', 'cancel'};

  bool _isBookingActive(LibraryBooking booking) {
    final raw = booking.statusName.trim();
    if (_endedStatuses.contains(raw)) return false;
    if (_activeStatuses.contains(raw)) return true;
    return (booking.actions ?? const <String>[]).any(_activeActions.contains);
  }

  bool _matchesAreaFallback(LibraryBooking booking) {
    if (booking.seatId != null) return false;
    final areaName = widget.resolution.areaName?.trim().toLowerCase() ?? '';
    final seatName = _seat?.name.trim() ?? '';
    if (areaName.isEmpty || seatName.isEmpty) return false;
    final bArea = booking.areaName.trim().toLowerCase();
    final areaOk =
        bArea == areaName || bArea.split('/').last.trim() == areaName;
    return areaOk && booking.seatNumber.trim() == seatName;
  }

  LibraryBooking? _matchedBooking() {
    if (!_useControllerBookings) return widget.resolution.matchedBooking;
    final source =
        widget.controller.bookings?.bookings ?? const <LibraryBooking>[];
    final initialId = widget.resolution.matchedBooking?.id;
    for (final booking in source) {
      if (!_isBookingActive(booking)) continue;
      if (booking.seatId == _seatId &&
          (booking.areaId == null || booking.areaId == _areaId)) {
        return booking;
      }
      if (initialId != null && booking.id == initialId) {
        return booking;
      }
      if (_matchesAreaFallback(booking)) {
        return booking;
      }
    }
    return null;
  }

  List<LibraryBooking> _otherActiveBookings(LibraryBooking? matched) {
    final source = _useControllerBookings
        ? (widget.controller.bookings?.bookings ?? const <LibraryBooking>[])
        : widget.resolution.activeBookings;
    return source
        .where(
          (booking) =>
              _isBookingActive(booking) &&
              (matched == null || booking.id != matched.id),
        )
        .toList();
  }

  Future<void> _selectSlot(LibrarySlot slot, {bool force = false}) async {
    if (!force &&
        _selectedSlot?.id == slot.id &&
        !_loadingSeat &&
        _seatError == null) {
      return;
    }
    final serial = ++_seatSerial;
    setState(() {
      _selectedSlot = slot;
      _loadingSeat = true;
      _seatError = null;
    });
    try {
      final response = await widget.service.librarySeats(
        areaId: _areaId,
        slot: slot,
      );
      if (!mounted ||
          !identical(widget.currentController(), widget.controller) ||
          serial != _seatSerial) {
        return;
      }
      if (response.failure != null) {
        setState(() {
          _loadingSeat = false;
          _seatError = failureMessage(response.failure);
        });
        return;
      }
      LibrarySeat? matched;
      for (final item in response.seats) {
        if (item.id == _seatId) {
          matched = item;
          break;
        }
      }
      setState(() {
        _seat = matched;
        _loadingSeat = false;
        _seatError = null;
      });
    } catch (_) {
      if (!mounted ||
          !identical(widget.currentController(), widget.controller) ||
          serial != _seatSerial) {
        return;
      }
      setState(() {
        _loadingSeat = false;
        _seatError = failureMessage(null);
      });
    }
  }

  Future<void> _performBookingAction(
    LibraryBooking booking,
    String action,
  ) async {
    final controller = widget.controller;
    final key = '${booking.id}/$action';
    if (_confirming ||
        _reserving ||
        controller.submitting ||
        (_useControllerBookings &&
            (controller.loadingBookings ||
                controller.bookingError != null ||
                controller.bookings?.stale == true)) ||
        controller.uncertainActions.contains(key)) {
      return;
    }
    final revision = controller.bookingRevision;
    final label = libraryActionLabel(action);
    _confirming = true;
    bool confirmed;
    try {
      confirmed = await confirmMutation(
        context,
        title: '确认$label？',
        detail:
            '${booking.title}\n${booking.day} ${booking.startTime}–${booking.endTime}',
        action: label,
        destructive: action == 'cancel' || action == 'checkout',
      );
    } finally {
      _confirming = false;
    }
    if (!confirmed ||
        !mounted ||
        !identical(widget.currentController(), controller) ||
        revision != controller.bookingRevision ||
        controller.submitting) {
      return;
    }
    if (_useControllerBookings) {
      if (controller.loadingBookings ||
          controller.bookingError != null ||
          controller.bookings?.stale == true) {
        return;
      }
      final stillAllowed =
          controller.bookings?.bookings.any(
            (b) => b.id == booking.id && (b.actions?.contains(action) ?? false),
          ) ??
          false;
      if (!stillAllowed) return;
    }
    setState(() => _sheetNotice = null);
    await controller.perform(booking, action);
    if (!mounted || !identical(widget.currentController(), controller)) return;
    setState(() => _sheetNotice = controller.mutationNotice);
  }

  Future<void> _reserveSeat() async {
    final slot = _selectedSlot;
    final controller = widget.controller;
    if (slot == null ||
        _confirming ||
        _reserving ||
        _awaitingVerification ||
        controller.submitting ||
        _loadingSeat ||
        _seatError != null ||
        _seat?.available != true) {
      return;
    }
    _confirming = true;
    bool confirmed;
    try {
      confirmed = await confirmMutation(
        context,
        title: '确认预约？',
        detail:
            '$_areaLabel · $_seatLabel\n${slot.day} ${slot.start}–${slot.end}',
        action: '确认预约',
      );
    } finally {
      _confirming = false;
    }
    if (!confirmed ||
        !mounted ||
        !identical(widget.currentController(), controller) ||
        controller.submitting ||
        _awaitingVerification ||
        _seat?.available != true) {
      return;
    }
    setState(() {
      _reserving = true;
      _awaitingVerification = true;
      _sheetNotice = null;
    });
    var message = '预约结果待核实，请刷新预约记录，勿重复提交';
    try {
      final outcome = await widget.service.reserveLibrarySeat(
        areaId: _areaId,
        seatId: _seatId,
        slot: slot,
      );
      message = outcome.message;
      if (mounted &&
          identical(widget.currentController(), controller) &&
          (outcome.state == 'notSubmitted' || outcome.state == 'rejected')) {
        _awaitingVerification = false;
      }
    } catch (_) {
      // Unknown result never retries automatically.
    }
    if (!mounted || !identical(widget.currentController(), controller)) return;
    setState(() {
      _reserving = false;
      _sheetNotice = message;
    });
    await Future.wait([
      controller.reservationChanged(),
      _selectSlot(slot, force: true),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final matched = _matchedBooking();
      return LibraryScanSheetBody(
        areaLabel: _areaLabel,
        seatLabel: _seatLabel,
        slots: widget.resolution.slots,
        matchedBooking: matched,
        otherActiveBookings: _otherActiveBookings(matched),
        selectedSlot: _selectedSlot,
        seat: _seat,
        loadingSeat: _loadingSeat,
        seatError: _seatError,
        notice: _sheetNotice,
        busy: controller.submitting || _reserving,
        awaitingVerification: _awaitingVerification,
        uncertainActions: controller.uncertainActions,
        onSelectSlot: _selectSlot,
        onBookingAction: _performBookingAction,
        onReserveSeat: _reserveSeat,
        onOpenAreaSeats: (slot) {
          Navigator.of(context).pop();
          widget.onOpenAreaSeats(slot);
        },
        onClose: () => Navigator.of(context).pop(),
      );
    },
  );
}
