import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/long_page_scroll.dart';
import 'package:ginkgo_mirror/application/collection_window.dart';
import 'package:ginkgo_mirror/widgets/collection_toolbar.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/widgets/mutation_dialog.dart';
import 'package:ginkgo_mirror/application/contracts.dart';

import 'library_cards.dart';
import 'library_controls.dart';

/// Library hierarchy and explicit, single-attempt booking actions.
class LibrarySeatPage extends StatefulWidget {
  const LibrarySeatPage({
    super.key,
    required this.service,
    required this.area,
    required this.slot,
    required this.onReservationChanged,
    required this.onViewReservations,
  });
  final Future<void> Function() onReservationChanged;
  final VoidCallback onViewReservations;
  final LibrarySeatingGateway service;
  final LibraryArea area;
  final LibrarySlot slot;
  @override
  State<LibrarySeatPage> createState() => _LibrarySeatPageState();
}

class _LibrarySeatPageState extends State<LibrarySeatPage> {
  final scrollController = ScrollController();

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  final window = CollectionWindow();
  final resultsAnchor = CollectionAnchor();
  List<LibrarySeat>? seats;
  String? error;
  bool busy = false;
  Future<void>? _loadTask;
  int requestSerial = 0;
  String search = '';
  bool availableOnly = false;
  List<LibrarySeat> visible = [];
  Map<String, int> visibleIndices = {};

  int contextGeneration = 0;
  bool confirming = false;
  bool submitting = false;
  bool awaitingVerification = false;
  String? mutationNotice;

  void prepare({bool reset = false}) {
    final query = search.trim().toLowerCase();
    visible = (seats ?? <LibrarySeat>[])
        .where(
          (seat) =>
              (!availableOnly || seat.available) &&
              (query.isEmpty || seat.name.toLowerCase().contains(query)),
        )
        .toList();
    window.reconcile(visible.map((seat) => seat.id), reset: reset);
    visibleIndices = {
      for (var index = window.start; index < window.end; index++)
        'library-seat-group-${visible[index].id}': index - window.start,
    };
  }

  Future<void> reserve(LibrarySeat seat) async {
    if (confirming ||
        submitting ||
        awaitingVerification ||
        busy ||
        error != null) {
      return;
    }
    final generation = contextGeneration;
    final serial = requestSerial;
    final service = widget.service;
    final area = widget.area;
    final slot = widget.slot;
    final readback = widget.onReservationChanged;
    confirming = true;
    bool confirmed;
    try {
      confirmed = await confirmMutation(
        context,
        title: '确认预约？',
        detail:
            '${area.name} · ${seat.name}\n${slot.day} ${slot.start}–${slot.end}',
        action: '确认预约',
      );
    } finally {
      if (generation == contextGeneration) confirming = false;
    }
    if (!confirmed ||
        !mounted ||
        generation != contextGeneration ||
        serial != requestSerial ||
        busy ||
        error != null ||
        submitting ||
        awaitingVerification ||
        !(seats?.any((value) => value.id == seat.id && value.available) ??
            false)) {
      return;
    }
    setState(() {
      submitting = true;
      awaitingVerification = true;
    });
    var message = '预约结果待核实，请查看当前预约，勿重复提交';
    try {
      final result = await service.reserveLibrarySeat(
        areaId: area.id,
        seatId: seat.id,
        slot: slot,
      );
      message = result.message;
      if (mounted &&
          generation == contextGeneration &&
          (result.state == 'notSubmitted' || result.state == 'rejected')) {
        awaitingVerification = false;
      }
    } catch (_) {
      // Unknown result is never a retry prompt.
    }
    final current = mounted && generation == contextGeneration;
    if (current) setState(() => mutationNotice = message);
    // A submitted write always reads back through its captured owner, even
    // after navigation. It must never refresh a replacement account's page.
    try {
      await Future.wait([Future<void>.sync(readback), if (current) load()]);
    } catch (_) {
      message = '$message；预约记录核实失败，请查看当前预约，勿重复提交';
    } finally {
      if (mounted && generation == contextGeneration) {
        setState(() {
          submitting = false;
          mutationNotice = message;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(LibrarySeatPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.area.id != widget.area.id ||
        oldWidget.slot.id != widget.slot.id ||
        oldWidget.slot.day != widget.slot.day ||
        oldWidget.slot.start != widget.slot.start ||
        oldWidget.slot.end != widget.slot.end) {
      contextGeneration++;
      confirming = false;
      submitting = false;
      awaitingVerification = false;
      mutationNotice = null;
      requestSerial++;
      _loadTask = null;
      seats = null;
      visible = [];
      visibleIndices = {};
      error = null;
      busy = false;
      load();
    }
  }

  Future<void> load() {
    final running = _loadTask;
    if (running != null) return running;
    late final Future<void> task;
    task = _fetch().whenComplete(() {
      if (identical(_loadTask, task)) _loadTask = null;
    });
    return _loadTask = task;
  }

  Future<void> _fetch() async {
    final serial = ++requestSerial;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.service.librarySeats(
        areaId: widget.area.id,
        slot: widget.slot,
      );
      if (!mounted || serial != requestSerial) return;
      setState(() {
        if (result.failure != null) {
          error = failureMessage(result.failure);
          return;
        }
        seats = result.seats;
        prepare();
      });
    } catch (_) {
      if (!mounted || serial != requestSerial) return;
      setState(() => error = failureMessage(null));
    } finally {
      if (mounted && serial == requestSerial) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    child: SafeArea(
      child: LongPageScroll(
        controller: scrollController,
        child: CustomScrollView(
          controller: scrollController,
          key: const Key('library-seats-scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            AppleRefreshPageHeader(
              title: '${widget.slot.start}–${widget.slot.end}',
              subtitle: '${widget.area.name} · 选择空闲座位',
              icon: CupertinoIcons.square_grid_2x2,
              refreshLabel: '刷新列表',
              busy: busy,
              onRefresh: load,
            ),
            CupertinoSliverRefreshControl(onRefresh: load),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  if (mutationNotice != null)
                    AppleSection(
                      animateSize: false,
                      children: [
                        AppleListTile(
                          title: Text(mutationNotice!),
                          trailing: CupertinoButton(
                            onPressed: widget.onViewReservations,
                            child: const Text('查看预约'),
                          ),
                        ),
                      ],
                    ),
                  if (error != null && seats == null)
                    AppleStatusSection(
                      title: error!,
                      description: '座位列表读取失败，请稍后重试。',
                      error: true,
                      action: '重试',
                      onAction: load,
                      animateSize: false,
                    ),
                  if (seats == null && error == null)
                    const GinkgoLoadingView(label: '正在读取座位…'),
                ],
              ),
            ),
            resultsAnchor.sliver,
            if (seats != null)
              SliverToBoxAdapter(
                child: SummaryStrip(
                  items: [
                    SummaryItem(
                      '本页座位',
                      '${visible.length} 个',
                      icon: CupertinoIcons.square_grid_2x2,
                    ),
                    SummaryItem(
                      '可用座位',
                      '${visible.where((seat) => seat.available).length} 个',
                      icon: CupertinoIcons.checkmark_circle,
                    ),
                  ],
                ),
              ),
            if (seats != null)
              PinnedHeaderSliver(
                child: CollectionQuerySurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: GinkgoSpacing.base, top: GinkgoSpacing.sm, right: GinkgoSpacing.base),
                        child: Text(
                          widget.area.name,
                          style: TextStyle(fontSize: GinkgoTypography.footnote.fontSize),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: GinkgoSpacing.base, top: GinkgoSpacing.base, right: GinkgoSpacing.base),
                        child: LibraryFilterField(
                          placeholder: '搜索座位编号',
                          filterKey: const Key('library-seat-search'),
                          onChanged: (value) => setState(() {
                            search = value;
                            prepare(reset: true);
                            resultsAnchor.reveal(scrollController);
                          }),
                        ),
                      ),
                      AppleListTile(
                        leading: const Icon(
                          CupertinoIcons.line_horizontal_3_decrease_circle,
                          size: 20,
                        ),
                        title: const Text('只看空闲座位'),
                        trailing: CupertinoSwitch(
                          value: availableOnly,
                          onChanged: (value) => setState(() {
                            availableOnly = value;
                            prepare(reset: true);
                            resultsAnchor.reveal(scrollController);
                          }),
                        ),
                      ),

                      CollectionToolbar(
                        window: window,
                        unit: '个座位',
                        error: error,
                        onRetry: load,
                        busy: busy || submitting,
                        onPageChanged: (page) {
                          setState(() {
                            window.select(page);
                            prepare();
                          });
                          resultsAnchor.reveal(scrollController);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            if (seats != null && visible.isEmpty)
              SliverToBoxAdapter(
                child: AppleSection(
                  animateSize: false,
                  children: [
                    AppleListTile(
                      title: Text(seats!.isEmpty ? '该时段没有座位数据' : '没有符合条件的座位'),
                    ),
                  ],
                ),
              ),
            if (visible.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppleDesign.pageInset,
                ),
                sliver: SliverList.builder(
                  itemCount: window.end - window.start,
                  findChildIndexCallback: (key) {
                    if (key is! ValueKey<String>) return null;
                    return visibleIndices[key.value];
                  },
                  itemBuilder: (context, index) =>
                      _seatRow(visible[window.start + index], index),
                ),
              ),
            if (seats != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(left: GinkgoSpacing.xxl, top: GinkgoSpacing.medium, right: GinkgoSpacing.xxl),
                  child: Text(
                    '选择空闲座位后确认预约。',
                    style: TextStyle(
                      fontSize: GinkgoTypography.footnote.fontSize,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: GinkgoSpacing.bottomScrollClearance)),
          ],
        ),
      ),
    ),
  );

  Widget _seatRow(LibrarySeat seat, int index) => librarySeatRow(
    context,
    groupKey: ValueKey('library-seat-group-${seat.id}'),
    seat: seat,
    roundedTop: index == 0,
    roundedBottom: index == window.end - window.start - 1,
    hasSeparator: index != visible.length - 1,
    reserveEnabled:
        !busy && error == null && !submitting && !awaitingVerification,
    submitting: submitting,
    onReserve: () => reserve(seat),
  );
}
