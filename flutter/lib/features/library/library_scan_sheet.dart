import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/library/library_controller.dart';
import 'package:ginkgo_mirror/features/library/library_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/mutation_dialog.dart';
import 'package:ginkgo_mirror/widgets/reservation_widgets.dart';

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

  bool _isBookingEnded(LibraryBooking booking) => const {
    '取消',
    '已取消',
    '结束',
    '已结束',
    '已完成',
    '过期',
    '已过期',
    '失效',
    '已失效',
  }.contains(booking.statusName.trim());

  bool _isBookingActive(LibraryBooking booking) {
    if (_isBookingEnded(booking)) return false;
    final raw = booking.statusName.trim();
    if (const {'使用中', '进行中', '已签到', '暂离中', '已预约'}.contains(raw)) {
      return true;
    }
    final actions = booking.actions ?? const <String>[];
    return actions.any(
      (a) => a == 'leave' || a == 'checkout' || a == 'signin' || a == 'cancel',
    );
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
    final source = widget.controller.bookings?.bookings ?? const <LibraryBooking>[];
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
      final stillAllowed = controller.bookings?.bookings.any(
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
        detail: '$_areaLabel · $_seatLabel\n${slot.day} ${slot.start}–${slot.end}',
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

  StatusChip _statusChip(LibraryBooking? matched) {
    if (matched != null) {
      final label = matched.statusName.trim().isNotEmpty
          ? matched.statusName.trim()
          : '本人预约';
      return StatusChip.done(label, compact: true);
    }
    if (_loadingSeat) {
      return const StatusChip.unknown('正在核对…', compact: true);
    }
    if (_seatError != null) {
      return const StatusChip.failed('读取失败', compact: true);
    }
    if (widget.resolution.slots.isEmpty) {
      return const StatusChip.unknown('暂无时段', compact: true);
    }
    final seat = _seat;
    if (seat == null) {
      return const StatusChip.unknown('未找到座位', compact: true);
    }
    if (seat.available) {
      return StatusChip.done(
        seat.statusName.isEmpty ? '空闲可约' : seat.statusName,
        compact: true,
      );
    }
    return StatusChip.pending(
      seat.statusName.isEmpty ? '当前不可约' : seat.statusName,
      compact: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final matched = _matchedBooking();
        final others = _otherActiveBookings(matched);
        final notice = _sheetNotice;
        final busy = controller.submitting || _reserving;
        final slots = widget.resolution.slots;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _areaLabel,
                            style: GinkgoTypography.footnote.copyWith(
                              color: CupertinoColors.secondaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                          ),
                          const SizedBox(height: GinkgoSpacing.xs),
                          Text(
                            _seatLabel,
                            style: GinkgoTypography.title2.copyWith(
                              color: CupertinoColors.label.resolveFrom(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: GinkgoSpacing.sm),
                    _statusChip(matched),
                  ],
                ),
                if (notice != null && notice.isNotEmpty) ...[
                  const SizedBox(height: GinkgoSpacing.md),
                  AppleSection(
                    children: [AppleListTile(title: Text(notice))],
                  ),
                ],
                if (others.isNotEmpty) ...[
                  const SizedBox(height: GinkgoSpacing.md),
                  AppleSection(
                    children: [
                      AppleListTile(
                        leading: Icon(
                          CupertinoIcons.info_circle,
                          color: AppleDesign.statusPending.resolveFrom(context),
                        ),
                        title: const Text('当前已有其他座位预约'),
                        subtitle: Text(
                          '${others.first.title} · ${others.first.day} ${others.first.startTime}–${others.first.endTime}',
                        ),
                      ),
                    ],
                  ),
                ],
                if (matched != null) ...[
                  const SizedBox(height: GinkgoSpacing.md),
                  AppleSection(
                    header: const Text('当前座位预约'),
                    children: [
                      LibraryBookingCard(
                        booking: matched,
                        statusLabel: matched.statusName.trim().isNotEmpty
                            ? matched.statusName.trim()
                            : '已预约',
                        statusTone: StatusTone.success,
                        timeDetail:
                            '${matched.day} · ${matched.startTime}–${matched.endTime}',
                        actionsDisabled: busy,
                        uncertainActions: controller.uncertainActions,
                        onAction: (action) =>
                            _performBookingAction(matched, action),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: GinkgoSpacing.md),
                  if (slots.isEmpty)
                    const AppleStatusSection(
                      title: '该区域当前暂无可预约时段',
                      description: '可能已过今日开放时段或尚未开放次日预约。',
                    )
                  else ...[
                    Text(
                      '选择预约时段',
                      style: GinkgoTypography.footnote.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.sm),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.sm,
                      children: [
                        for (final slot in slots)
                          _SlotPill(
                            key: Key('scan-slot-${slot.id}'),
                            slot: slot,
                            selected: _selectedSlot?.id == slot.id,
                            disabled: busy,
                            onTap: () => _selectSlot(slot),
                          ),
                      ],
                    ),
                    const SizedBox(height: GinkgoSpacing.base),
                    if (_loadingSeat)
                      const GinkgoLoadingView(label: '正在核对座位状态…', compact: true)
                    else if (_seatError != null)
                      AppleStatusSection(
                        title: _seatError!,
                        description: '请切换时段或稍后再试。',
                        error: true,
                      )
                    else if (_seat?.available == true)
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoButton.filled(
                          key: const Key('scan-reserve-button'),
                          onPressed:
                              (busy || _awaitingVerification) ? null : _reserveSeat,
                          child: busy
                              ? const CupertinoActivityIndicator(
                                  color: CupertinoColors.white,
                                )
                              : const Text('预约此座位'),
                        ),
                      )
                    else if (_selectedSlot != null) ...[
                      AppleStatusSection(
                        title: _seat == null ? '未在当前时段找到该座位' : '该座位当前已被占用',
                        description: '可查看同区域其他可用座位。',
                      ),
                      const SizedBox(height: GinkgoSpacing.sm),
                      ReservationActionButton(
                        buttonKey: const Key('scan-open-area-seats'),
                        label: '查看同区域其他空座',
                        icon: CupertinoIcons.square_grid_2x2,
                        onPressed: busy
                            ? null
                            : () {
                                Navigator.of(context).pop();
                                widget.onOpenAreaSeats(_selectedSlot!);
                              },
                      ),
                    ],
                  ],
                ],
                const SizedBox(height: GinkgoSpacing.sm),
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('关闭'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SlotPill extends StatelessWidget {
  const _SlotPill({
    super.key,
    required this.slot,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final LibrarySlot slot;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoTheme.of(context).primaryColor;
    final dayLabel = slot.day.length > 5 ? slot.day.substring(5) : slot.day;
    final label = '$dayLabel ${slot.start}–${slot.end}';
    return CupertinoButton(
      padding: GinkgoSpacing.edgeInsetsBadge,
      minimumSize: const Size(
        GinkgoSpacing.touchTarget,
        GinkgoSpacing.touchTarget,
      ),
      color: selected
          ? accent.withValues(alpha: 0.14)
          : CupertinoColors.tertiarySystemFill.resolveFrom(context),
      borderRadius: BorderRadius.circular(GinkgoRadii.button),
      onPressed: disabled ? null : onTap,
      child: Text(
        label,
        style: GinkgoTypography.footnote.copyWith(
          color: selected ? accent : CupertinoColors.label.resolveFrom(context),
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}
