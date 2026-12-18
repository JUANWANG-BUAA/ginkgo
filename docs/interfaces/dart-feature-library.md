# Flutter 功能域：library

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/library/` 的页面、域内组件与模型。

## 目录

- [features/library/library_action_grid.dart](#featureslibrarylibraryactiongriddart) (1)
- [features/library/library_area_page.dart](#featureslibrarylibraryareapagedart) (1)
- [features/library/library_books_page.dart](#featureslibrarylibrarybookspagedart) (1)
- [features/library/library_cards.dart](#featureslibrarylibrarycardsdart) (4)
- [features/library/library_controller.dart](#featureslibrarylibrarycontrollerdart) (1)
- [features/library/library_controls.dart](#featureslibrarylibrarycontrolsdart) (5)
- [features/library/library_history_page.dart](#featureslibrarylibraryhistorypagedart) (1)
- [features/library/library_holdings_page.dart](#featureslibrarylibraryholdingspagedart) (1)
- [features/library/library_loans_page.dart](#featureslibrarylibraryloanspagedart) (1)
- [features/library/library_page.dart](#featureslibrarylibrarypagedart) (1)
- [features/library/library_scan_flow.dart](#featureslibrarylibraryscanflowdart) (1)
- [features/library/library_scan_sheet.dart](#featureslibrarylibraryscansheetdart) (1)
- [features/library/library_scan_widgets.dart](#featureslibrarylibraryscanwidgetsdart) (6)
- [features/library/library_seat_page.dart](#featureslibrarylibraryseatpagedart) (1)
- [features/library/library_slot_page.dart](#featureslibrarylibraryslotpagedart) (1)
- [features/library/library_stats_page.dart](#featureslibrarylibrarystatspagedart) (1)
- [features/library/library_venue_selection_page.dart](#featureslibrarylibraryvenueselectionpagedart) (1)
- [features/library/library_widgets.dart](#featureslibrarylibrarywidgetsdart) (7)

## features/library/library_action_grid.dart

- `class LibraryBentoGrid extends StatelessWidget` — Tactile 2×2 Bento action deck for the Library tab.
  <sub>class · features/library/library_action_grid.dart:11</sub>
    - `const LibraryBentoGrid({ super.key, required this.onFindSeats, required this.onOpenBooks, required this.onOpenStats, this.onOpenLoans, this.onOpenCloudPrint, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:28</sub>

## features/library/library_area_page.dart

- `class LibraryAreaPage extends StatefulWidget` — Library hierarchy and explicit, single-attempt booking actions.
  <sub>class · features/library/library_area_page.dart:16</sub>
    - `const LibraryAreaPage({ super.key, required this.service, required this.venue, required this.onReservationChanged, required this.onViewReservations, });`  <sub>:17</sub>
    - `final Future<void> Function() onReservationChanged;`  <sub>:24</sub>
    - `State<LibraryAreaPage> createState() => …`  <sub>:29</sub>

## features/library/library_books_page.dart

- `class LibraryBooksPage extends StatefulWidget` — Public OPAC search. Anonymous, read-only and never personal: holdings are
  <sub>class · features/library/library_books_page.dart:19</sub>
    - `const LibraryBooksPage({ super.key, required this.service, this.initialQuery, this.qrScanner, });`  <sub>:20</sub>
    - `State<LibraryBooksPage> createState() => …`  <sub>:30</sub>

## features/library/library_cards.dart

- `class LibraryBookCard extends StatelessWidget` — One catalogue hit. The call number and the fact line are shown only when
  <sub>class · features/library/library_cards.dart:16</sub>
    - `const LibraryBookCard({super.key, required this.hit, required this.onTap});`  <sub>:17</sub>
    - `Widget build(BuildContext context) => …`  <sub>:23</sub>
- `class LibraryHoldingCard extends StatelessWidget` — One physical copy. The status stays the school's own text; it is never
  <sub>class · features/library/library_cards.dart:72</sub>
    - `const LibraryHoldingCard({ super.key, required this.holding, required this.repeatedCallNo, });`  <sub>:73</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:83</sub>
- `class LibraryVenueMeter extends StatelessWidget` — Venue capacity has three readable states: a quiet thin bar while seats
  <sub>class · features/library/library_cards.dart:110</sub>
    - `const LibraryVenueMeter({super.key, required this.venue, this.onTap});`  <sub>:111</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:119</sub>
- `Widget librarySeatRow( BuildContext context, { required Key groupKey, required LibrarySeat seat, required bool roundedTop, required bool roundedBottom, required bool hasSeparator, required bool reserveEnabled, required bool submitting, required VoidCallback onReserve, }) => …` — One seat row inside the seat list. The reserve action is offered only for
  <sub>function · features/library/library_cards.dart:231</sub>

## features/library/library_controller.dart

- `class LibraryController extends SafeChangeNotifier` — One library page owns its read snapshots and post-write readback queue.
  <sub>class · features/library/library_controller.dart:11</sub>
    - `bool loadingBookings = false, loadingVenues = false, submitting = false;`  <sub>:26</sub>
    - `final Set<String> uncertainActions = {…}`  <sub>:27</sub>
    - `int get bookingRevision => …` — Every booking read invalidates confirmations from its previous snapshot.  <sub>:34</sub>
    - `bool get busy => …`  <sub>:36</sub>
    - `void invalidate() {…}` — Drops every in-flight read at its next await: call when the account or  <sub>:41</sub>
    - `Future<void> load({bool force = false}) => …`  <sub>:59</sub>
    - `Future<void> loadVenues({bool force = false}) => …`  <sub>:125</sub>
    - `Future<void> loadBookings({bool force = false}) => …`  <sub>:173</sub>
    - `Future<void> reservationChanged() async {…}` — A pre-write read must finish before the forced read can be published.  <sub>:211</sub>
    - `Future<void> perform(LibraryBooking booking, String action) async {…}` — The page has already obtained explicit confirmation for this action.  <sub>:221</sub>
    - `void dispose() {…}`  <sub>:263</sub>

## features/library/library_controls.dart

- `class LibrarySearchField extends StatelessWidget` — The catalogue search field: one magnifier row with a submit button. The
  <sub>class · features/library/library_controls.dart:9</sub>
    - `const LibrarySearchField({ super.key, required this.controller, required this.placeholder, required this.onSubmit, required this.busy, this.boxKey, this.searchKey, this.submitKey, this.submitLabel = '检索', this.onScan, this.scanKey, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:36</sub>
- `class LibraryFilterField extends StatelessWidget` — A free-text filter over a list that is already on screen. It filters
  <sub>class · features/library/library_controls.dart:113</sub>
    - `const LibraryFilterField({ super.key, required this.placeholder, required this.onChanged, this.filterKey, });`  <sub>:114</sub>
    - `Widget build(BuildContext context) => …`  <sub>:126</sub>
- `class LibrarySortControl extends StatelessWidget` — The sort selector of the public catalogue: one segmented control plus a
  <sub>class · features/library/library_controls.dart:135</sub>
    - `const LibrarySortControl({ super.key, required this.sort, required this.descending, required this.busy, required this.onSortChanged, required this.onDirectionToggled, this.rowKey, this.sortKey, this.directionKey, this.options = const {'relevance': '相关度', 'pub_year': '出版年', 'title': '题名'}, });`  <sub>:136</sub>
    - `Widget build(BuildContext context) => …`  <sub>:160</sub>
- `class LibraryPager extends StatelessWidget` — The pager of a school-paged list. The current page is always stated in
  <sub>class · features/library/library_controls.dart:202</sub>
    - `const LibraryPager({ super.key, required this.page, required this.hasMore, required this.busy, required this.onPrevious, required this.onNext, this.previousKey, this.nextKey, this.labelKey, });`  <sub>:203</sub>
    - `Widget build(BuildContext context) => …`  <sub>:225</sub>
- `class LibraryPageButtons extends StatelessWidget` — The plain previous / next controls of a list that the school pages. The
  <sub>class · features/library/library_controls.dart:288</sub>
    - `const LibraryPageButtons({ super.key, required this.canGoPrevious, required this.canGoNext, required this.onPrevious, required this.onNext, this.previousKey, this.nextKey, this.spread = true, });`  <sub>:289</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:312</sub>

## features/library/library_history_page.dart

- `class LibraryHistoryPage extends StatefulWidget` — member/seat is a read-only POST. Page failures never advance the cursor.
  <sub>class · features/library/library_history_page.dart:13</sub>
    - `const LibraryHistoryPage({super.key, required this.service});`  <sub>:14</sub>
    - `State<LibraryHistoryPage> createState() => …`  <sub>:17</sub>

## features/library/library_holdings_page.dart

- `class LibraryHoldingsPage extends StatefulWidget` — The copies the school holds for one catalogue record. The status text is
  <sub>class · features/library/library_holdings_page.dart:14</sub>
    - `const LibraryHoldingsPage({ super.key, required this.service, required this.bibId, required this.title, });`  <sub>:15</sub>
    - `State<LibraryHoldingsPage> createState() => …`  <sub>:25</sub>

## features/library/library_loans_page.dart

- `class LibraryLoansPage extends StatefulWidget` — Private records live in session memory only (never written to disk) and are
  <sub>class · features/library/library_loans_page.dart:17</sub>
    - `const LibraryLoansPage({super.key, this.gateway, this.officialGateway});`  <sub>:18</sub>
    - `State<LibraryLoansPage> createState() => …`  <sub>:25</sub>

## features/library/library_page.dart

- `class LibraryPage extends StatefulWidget` — Library hierarchy and explicit, single-attempt booking actions.
  <sub>class · features/library/library_page.dart:25</sub>
    - `const LibraryPage({ super.key, required this.service, this.platformActions = const PlatformActions(), this.onOpenLoans, this.onOpenCloudPrint, });`  <sub>:26</sub>
    - `State<LibraryPage> createState() => …`  <sub>:38</sub>

## features/library/library_scan_flow.dart

- `Future<void> startLibraryScanFlow({ required BuildContext context, required LibraryGateway service, required LibraryController controller, required LibraryController Function() currentController, required QrScanner? qrScanner, }) async {…}` — Orchestrates scanning a library QR or ISBN barcode, resolving it via Rust,
  <sub>function · features/library/library_scan_flow.dart:18</sub>

## features/library/library_scan_sheet.dart

- `class LibraryScanSheet extends StatefulWidget` — Modal sheet displaying scanned library seat state, matched booking actions,
  <sub>class · features/library/library_scan_sheet.dart:15</sub>
    - `const LibraryScanSheet({ super.key, required this.service, required this.controller, required this.currentController, required this.resolution, required this.onOpenAreaSeats, });`  <sub>:16</sub>
    - `final LibraryController Function() currentController;`  <sub>:27</sub>
    - `State<LibraryScanSheet> createState() => …`  <sub>:32</sub>

## features/library/library_scan_widgets.dart

- `class LibraryScanSheetBody extends StatelessWidget` — Scrollable presentation body for the scanned library seat modal sheet.
  <sub>class · features/library/library_scan_widgets.dart:11</sub>
    - `const LibraryScanSheetBody({ super.key, required this.areaLabel, required this.seatLabel, required this.slots, required this.busy, required this.loadingSeat, required this.awaitingVerification, required this.uncertainActions, required this.onSelectSlot, required this.onBookingAction, required this.onReserveSeat, required this.onOpenAreaSeats, required this.onClose, this.matchedBooking, this.otherActiveBookings = const <LibraryBooking>[], this.selectedSlot, this.seat, this.seatError, this.notice, });`  <sub>:12</sub>
    - `final void Function(LibraryBooking booking, String action) onBookingAction;`  <sub>:42</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:54</sub>
- `class LibraryScanSeatHeader extends StatelessWidget` — Header displaying scanned area name, seat number, and live status chip.
  <sub>class · features/library/library_scan_widgets.dart:128</sub>
    - `const LibraryScanSeatHeader({ super.key, required this.areaLabel, required this.seatLabel, required this.statusChip, });`  <sub>:129</sub>
    - `Widget build(BuildContext context) => …`  <sub>:141</sub>
- `class LibraryScanStatusChip extends StatelessWidget` — Compact status chip summarizing the scanned seat's current reservation state.
  <sub>class · features/library/library_scan_widgets.dart:171</sub>
    - `const LibraryScanStatusChip({ super.key, required this.loadingSeat, required this.hasSlots, this.matchedBooking, this.seatError, this.seat, });`  <sub>:172</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:188</sub>
- `class LibraryScanOtherBookingBanner extends StatelessWidget` — Informational banner noting that the user already holds another active seat.
  <sub>class · features/library/library_scan_widgets.dart:223</sub>
    - `const LibraryScanOtherBookingBanner({super.key, required this.booking});`  <sub>:224</sub>
    - `Widget build(BuildContext context) => …`  <sub>:229</sub>
- `class LibraryScanSlotReservationSection extends StatelessWidget` — Slot selector and availability/reservation actions for an unmatched seat.
  <sub>class · features/library/library_scan_widgets.dart:246</sub>
    - `const LibraryScanSlotReservationSection({ super.key, required this.slots, required this.loadingSeat, required this.busy, required this.awaitingVerification, required this.onSelectSlot, required this.onReserveSeat, required this.onOpenAreaSeats, this.selectedSlot, this.seat, this.seatError, });`  <sub>:247</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:273</sub>
- `class LibraryScanSlotPill extends StatelessWidget` — Interactive pill representing one selectable booking time slot.
  <sub>class · features/library/library_scan_widgets.dart:346</sub>
    - `const LibraryScanSlotPill({ super.key, required this.slot, required this.selected, required this.disabled, required this.onTap, });`  <sub>:347</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:361</sub>

## features/library/library_seat_page.dart

- `class LibrarySeatPage extends StatefulWidget` — Library hierarchy and explicit, single-attempt booking actions.
  <sub>class · features/library/library_seat_page.dart:17</sub>
    - `const LibrarySeatPage({ super.key, required this.service, required this.area, required this.slot, required this.onReservationChanged, required this.onViewReservations, });`  <sub>:18</sub>
    - `final Future<void> Function() onReservationChanged;`  <sub>:26</sub>
    - `State<LibrarySeatPage> createState() => …`  <sub>:32</sub>

## features/library/library_slot_page.dart

- `class LibrarySlotPage extends StatefulWidget` — Library hierarchy and explicit, single-attempt booking actions.
  <sub>class · features/library/library_slot_page.dart:18</sub>
    - `const LibrarySlotPage({ super.key, required this.service, required this.area, required this.onReservationChanged, required this.onViewReservations, });`  <sub>:19</sub>
    - `final Future<void> Function() onReservationChanged;`  <sub>:26</sub>
    - `State<LibrarySlotPage> createState() => …`  <sub>:31</sub>

## features/library/library_stats_page.dart

- `class LibraryStatsPage extends StatefulWidget` — Public counts are a snapshot, not a promise that a resource is bookable.
  <sub>class · features/library/library_stats_page.dart:15</sub>
    - `const LibraryStatsPage({super.key, required this.service});`  <sub>:16</sub>
    - `State<LibraryStatsPage> createState() => …`  <sub>:19</sub>

## features/library/library_venue_selection_page.dart

- `class LibraryVenueSelectionPage extends StatefulWidget` — Focused venue selection route reached from the library's seat-booking task.
  <sub>class · features/library/library_venue_selection_page.dart:14</sub>
    - `const LibraryVenueSelectionPage({ super.key, required this.controller, required this.onOpenStats, required this.onSelectVenue, });`  <sub>:15</sub>
    - `State<LibraryVenueSelectionPage> createState() => …`  <sub>:27</sub>

## features/library/library_widgets.dart

- `class LibrarySectionStatus extends StatelessWidget` — Inline status for a section that is still loading or that failed while
  <sub>class · features/library/library_widgets.dart:16</sub>
    - `const LibrarySectionStatus({ super.key, required this.id, required this.loading, required this.hasSnapshot, required this.failure, required this.retry, });`  <sub>:17</sub>
    - `Widget build(BuildContext context) => …`  <sub>:33</sub>
- `class LibraryDisclosureToggle extends StatelessWidget` — The toggle of a collapsible read-only note. The label states the current
  <sub>class · features/library/library_widgets.dart:45</sub>
    - `const LibraryDisclosureToggle({ super.key, required this.label, required this.expanded, required this.onToggle, this.toggleKey, });`  <sub>:46</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:60</sub>
- `class LibraryNoteText extends StatelessWidget` — The body of a read-only note that the reader opened on purpose.
  <sub>class · features/library/library_widgets.dart:104</sub>
    - `const LibraryNoteText({super.key, required this.text});`  <sub>:105</sub>
    - `Widget build(BuildContext context) => …`  <sub>:110</sub>
- `String libraryActionLabel(String action) => …` — The human label of one booking action. The same mapping is used by the
  <sub>function · features/library/library_widgets.dart:126</sub>
- `IconData libraryActionIcon(String action) => …` — The icon of one booking action.
  <sub>function · features/library/library_widgets.dart:135</sub>
- `CupertinoDynamicColor? libraryActionTint(String action) => …` — The semantic tint of one booking action. Actions without a tint keep the
  <sub>function · features/library/library_widgets.dart:144</sub>
- `class LibraryBookingCard extends StatelessWidget` — Clean, structured booking card for active or pending library seat records.
  <sub>class · features/library/library_widgets.dart:156</sub>
    - `const LibraryBookingCard({ super.key, required this.booking, required this.statusLabel, required this.statusTone, required this.timeDetail, required this.actionsDisabled, required this.uncertainActions, required this.onAction, });`  <sub>:157</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:189</sub>
