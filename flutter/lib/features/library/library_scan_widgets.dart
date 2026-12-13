import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/library/library_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/reservation_widgets.dart';

/// Scrollable presentation body for the scanned library seat modal sheet.
class LibraryScanSheetBody extends StatelessWidget {
  const LibraryScanSheetBody({
    super.key,
    required this.areaLabel,
    required this.seatLabel,
    required this.slots,
    required this.busy,
    required this.loadingSeat,
    required this.awaitingVerification,
    required this.uncertainActions,
    required this.onSelectSlot,
    required this.onBookingAction,
    required this.onReserveSeat,
    required this.onOpenAreaSeats,
    required this.onClose,
    this.matchedBooking,
    this.otherActiveBookings = const <LibraryBooking>[],
    this.selectedSlot,
    this.seat,
    this.seatError,
    this.notice,
  });

  final String areaLabel;
  final String seatLabel;
  final List<LibrarySlot> slots;
  final bool busy;
  final bool loadingSeat;
  final bool awaitingVerification;
  final Set<String> uncertainActions;
  final ValueChanged<LibrarySlot> onSelectSlot;
  final void Function(LibraryBooking booking, String action) onBookingAction;
  final VoidCallback onReserveSeat;
  final ValueChanged<LibrarySlot> onOpenAreaSeats;
  final VoidCallback onClose;
  final LibraryBooking? matchedBooking;
  final List<LibraryBooking> otherActiveBookings;
  final LibrarySlot? selectedSlot;
  final LibrarySeat? seat;
  final String? seatError;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final matched = matchedBooking;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        padding: GinkgoSpacing.edgeInsetsCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LibraryScanSeatHeader(
              areaLabel: areaLabel,
              seatLabel: seatLabel,
              statusChip: LibraryScanStatusChip(
                matchedBooking: matched,
                loadingSeat: loadingSeat,
                seatError: seatError,
                hasSlots: slots.isNotEmpty,
                seat: seat,
              ),
            ),
            if (notice != null && notice!.isNotEmpty) ...[
              const SizedBox(height: GinkgoSpacing.md),
              AppleSection(children: [AppleListTile(title: Text(notice!))]),
            ],
            if (otherActiveBookings.isNotEmpty) ...[
              const SizedBox(height: GinkgoSpacing.md),
              LibraryScanOtherBookingBanner(booking: otherActiveBookings.first),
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
                    uncertainActions: uncertainActions,
                    onAction: (action) => onBookingAction(matched, action),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: GinkgoSpacing.md),
              LibraryScanSlotReservationSection(
                slots: slots,
                selectedSlot: selectedSlot,
                seat: seat,
                loadingSeat: loadingSeat,
                seatError: seatError,
                busy: busy,
                awaitingVerification: awaitingVerification,
                onSelectSlot: onSelectSlot,
                onReserveSeat: onReserveSeat,
                onOpenAreaSeats: onOpenAreaSeats,
              ),
            ],
            const SizedBox(height: GinkgoSpacing.sm),
            CupertinoButton(onPressed: onClose, child: const Text('关闭')),
          ],
        ),
      ),
    );
  }
}

/// Header displaying scanned area name, seat number, and live status chip.
class LibraryScanSeatHeader extends StatelessWidget {
  const LibraryScanSeatHeader({
    super.key,
    required this.areaLabel,
    required this.seatLabel,
    required this.statusChip,
  });

  final String areaLabel;
  final String seatLabel;
  final Widget statusChip;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              areaLabel,
              style: GinkgoTypography.footnote.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              seatLabel,
              style: GinkgoTypography.title2.copyWith(
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: GinkgoSpacing.sm),
      statusChip,
    ],
  );
}

/// Compact status chip summarizing the scanned seat's current reservation state.
class LibraryScanStatusChip extends StatelessWidget {
  const LibraryScanStatusChip({
    super.key,
    required this.loadingSeat,
    required this.hasSlots,
    this.matchedBooking,
    this.seatError,
    this.seat,
  });

  final bool loadingSeat;
  final bool hasSlots;
  final LibraryBooking? matchedBooking;
  final String? seatError;
  final LibrarySeat? seat;

  @override
  Widget build(BuildContext context) {
    final matched = matchedBooking;
    if (matched != null) {
      final label = matched.statusName.trim().isNotEmpty
          ? matched.statusName.trim()
          : '本人预约';
      return StatusChip.done(label, compact: true);
    }
    if (loadingSeat) {
      return const StatusChip.unknown('正在核对…', compact: true);
    }
    if (seatError != null) {
      return const StatusChip.failed('读取失败', compact: true);
    }
    if (!hasSlots) {
      return const StatusChip.unknown('暂无时段', compact: true);
    }
    final currentSeat = seat;
    if (currentSeat == null) {
      return const StatusChip.unknown('未找到座位', compact: true);
    }
    if (currentSeat.available) {
      return StatusChip.done(
        currentSeat.statusName.isEmpty ? '空闲可约' : currentSeat.statusName,
        compact: true,
      );
    }
    return StatusChip.pending(
      currentSeat.statusName.isEmpty ? '当前不可约' : currentSeat.statusName,
      compact: true,
    );
  }
}

/// Informational banner noting that the user already holds another active seat.
class LibraryScanOtherBookingBanner extends StatelessWidget {
  const LibraryScanOtherBookingBanner({super.key, required this.booking});

  final LibraryBooking booking;

  @override
  Widget build(BuildContext context) => AppleSection(
    children: [
      AppleListTile(
        leading: Icon(
          CupertinoIcons.info_circle,
          color: AppleDesign.statusPending.resolveFrom(context),
        ),
        title: const Text('当前已有其他座位预约'),
        subtitle: Text(
          '${booking.title} · ${booking.day} ${booking.startTime}–${booking.endTime}',
        ),
      ),
    ],
  );
}

/// Slot selector and availability/reservation actions for an unmatched seat.
class LibraryScanSlotReservationSection extends StatelessWidget {
  const LibraryScanSlotReservationSection({
    super.key,
    required this.slots,
    required this.loadingSeat,
    required this.busy,
    required this.awaitingVerification,
    required this.onSelectSlot,
    required this.onReserveSeat,
    required this.onOpenAreaSeats,
    this.selectedSlot,
    this.seat,
    this.seatError,
  });

  final List<LibrarySlot> slots;
  final bool loadingSeat;
  final bool busy;
  final bool awaitingVerification;
  final ValueChanged<LibrarySlot> onSelectSlot;
  final VoidCallback onReserveSeat;
  final ValueChanged<LibrarySlot> onOpenAreaSeats;
  final LibrarySlot? selectedSlot;
  final LibrarySeat? seat;
  final String? seatError;

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) {
      return const AppleStatusSection(
        title: '该区域当前暂无可预约时段',
        description: '可能已过今日开放时段或尚未开放次日预约。',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '选择预约时段',
          style: GinkgoTypography.footnote.copyWith(
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        const SizedBox(height: GinkgoSpacing.sm),
        Wrap(
          spacing: GinkgoSpacing.sm,
          runSpacing: GinkgoSpacing.sm,
          children: [
            for (final slot in slots)
              LibraryScanSlotPill(
                key: Key('scan-slot-${slot.id}'),
                slot: slot,
                selected: selectedSlot?.id == slot.id,
                disabled: busy,
                onTap: () => onSelectSlot(slot),
              ),
          ],
        ),
        const SizedBox(height: GinkgoSpacing.base),
        if (loadingSeat)
          const GinkgoLoadingView(label: '正在核对座位状态…', compact: true)
        else if (seatError != null)
          AppleStatusSection(
            title: seatError!,
            description: '请切换时段或稍后再试。',
            error: true,
          )
        else if (seat?.available == true)
          SizedBox(
            width: double.infinity,
            child: CupertinoButton.filled(
              key: const Key('scan-reserve-button'),
              onPressed: (busy || awaitingVerification) ? null : onReserveSeat,
              child: busy
                  ? const CupertinoActivityIndicator(
                      color: CupertinoColors.white,
                    )
                  : const Text('预约此座位'),
            ),
          )
        else if (selectedSlot != null) ...[
          AppleStatusSection(
            title: seat == null ? '未在当前时段找到该座位' : '该座位当前已被占用',
            description: '可查看同区域其他可用座位。',
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          ReservationActionButton(
            buttonKey: const Key('scan-open-area-seats'),
            label: '查看同区域其他空座',
            icon: CupertinoIcons.square_grid_2x2,
            onPressed: busy ? null : () => onOpenAreaSeats(selectedSlot!),
          ),
        ],
      ],
    );
  }
}

/// Interactive pill representing one selectable booking time slot.
class LibraryScanSlotPill extends StatelessWidget {
  const LibraryScanSlotPill({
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
