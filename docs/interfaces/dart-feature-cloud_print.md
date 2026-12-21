# Flutter 功能域：cloud_print

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/cloud_print/` 的页面、域内组件与模型。

## features/cloud_print/cloud_print_controller.dart

- `enum CloudPrintTab { queue, stations }`
  <sub>enum · features/cloud_print/cloud_print_controller.dart:10</sub>
- `class CloudPrintController extends SafeChangeNotifier` — Manages independent queue reads, station reads, in-memory upload staging,
  <sub>class · features/cloud_print/cloud_print_controller.dart:17</sub>
    - `CloudPrintTab get tab => …`  <sub>:55</sub>
    - `List<CloudPrintJob>? get jobs => …`  <sub>:56</sub>
    - `bool get loadingJobs => …`  <sub>:57</sub>
    - `FailureCode? get jobsFailure => …`  <sub>:58</sub>
    - `String? get jobsFailureDetail => …`  <sub>:59</sub>
    - `List<CloudPrintStation>? get stations => …`  <sub>:61</sub>
    - `bool get loadingStations => …`  <sub>:62</sub>
    - `FailureCode? get stationsFailure => …`  <sub>:63</sub>
    - `List<CloudPrintSelectedFile> get selectedFiles => …`  <sub>:65</sub>
    - `List<CloudPrintSelectedFile> get validSelectedFiles => …`  <sub>:67</sub>
    - `String? get selectionNotice => …`  <sub>:69</sub>
    - `CloudPrintOptions get options => …`  <sub>:70</sub>
    - `bool get uploading => …`  <sub>:71</sub>
    - `String? get uploadingFileName => …`  <sub>:72</sub>
    - `int get uploadingIndex => …`  <sub>:73</sub>
    - `int get uploadingTotal => …`  <sub>:74</sub>
    - `List<CloudPrintUploadRecord> get uploadRecords => …`  <sub>:75</sub>
    - `String? get deletingJobId => …`  <sub>:77</sub>
    - `MutationResponse? get deleteNotice => …`  <sub>:78</sub>
    - `bool isDeleteUncertain(String jobId) => …`  <sub>:79</sub>
    - `bool get anyDisablesAutoPaper => …`  <sub>:82</sub>
    - `bool get allDisablesAutoPaper => …`  <sub>:84</sub>
    - `bool get allSelectedImages => …`  <sub>:87</sub>
    - `bool get hasSelectedJpeg => …`  <sub>:90</sub>
    - `bool get hasSelectedTxt => …`  <sub>:92</sub>
    - `String? get optionsValidationError => …`  <sub>:94</sub>
    - `bool get canSubmitUpload => …`  <sub>:97</sub>
    - `void selectTab(CloudPrintTab next) {…}`  <sub>:103</sub>
    - `Future<void> loadJobs({bool force = false}) async {…}`  <sub>:114</sub>
    - `Future<void> loadStations({bool force = false}) async {…}`  <sub>:158</sub>
    - `Future<void> addPickedFiles(List<XFile> files) async {…}`  <sub>:190</sub>
    - `void reportSelectionNotice(String message) {…}`  <sub>:275</sub>
    - `void removeSelectedFile(String id) {…}`  <sub>:281</sub>
    - `void clearSelectedFiles() {…}`  <sub>:288</sub>
    - `void clearUploadRecords() {…}`  <sub>:295</sub>
    - `void clearDeleteNotice() {…}`  <sub>:301</sub>
    - `void setColor(CloudPrintColor color) {…}`  <sub>:307</sub>
    - `void setPaper(CloudPrintPaper paper) {…}`  <sub>:313</sub>
    - `void setDuplex(CloudPrintDuplex duplex) {…}`  <sub>:319</sub>
    - `void setCopies(int copies) {…}`  <sub>:325</sub>
    - `void setPageRange({int? from, int? to, bool clear = false}) {…}`  <sub>:332</sub>
    - `void setConvertJpegToPdf(bool enabled) {…}`  <sub>:348</sub>
    - `Future<void> submitSelectedUploads() async {…}` — Submits each valid selected file once after explicit user confirmation.  <sub>:356</sub>
    - `Future<void> deleteJob(CloudPrintJob job) async {…}` — Deletes one queued print job once after explicit user confirmation.  <sub>:429</sub>
    - `void dispose() {…}`  <sub>:464</sub>
- `String cloudPrintFailureMessage(FailureCode code) => …`
  <sub>function · features/cloud_print/cloud_print_controller.dart:472</sub>

## features/cloud_print/cloud_print_page.dart

- `class CloudPrintPage extends StatefulWidget` — Library Cloud Print page: stage & upload documents to the print queue,
  <sub>class · features/cloud_print/cloud_print_page.dart:28</sub>
    - `const CloudPrintPage({ super.key, this.gateway, this.officialLinks, this.platformActions = const PlatformActions(), this.initialFiles = const [], this.isDemo = false, this.onOpenBhpan, });`  <sub>:29</sub>
    - `State<CloudPrintPage> createState() => …`  <sub>:50</sub>

## features/cloud_print/cloud_print_preview_sheet.dart

- `Future<void> showCloudPrintPreviewSheet({ required BuildContext context, required CloudPrintGateway gateway, required CloudPrintJob job, }) => …`
  <sub>function · features/cloud_print/cloud_print_preview_sheet.dart:14</sub>

## features/cloud_print/cloud_print_queue_section.dart

- `class CloudPrintQueueSection extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_queue_section.dart:11</sub>
    - `const CloudPrintQueueSection({ super.key, required this.controller, required this.onRetryLoad, required this.onPreviewJob, required this.onRequestDelete, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:26</sub>

## features/cloud_print/cloud_print_stations_section.dart

- `class CloudPrintStationsSection extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_stations_section.dart:11</sub>
    - `const CloudPrintStationsSection({ super.key, required this.controller, required this.onRetryLoad, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:22</sub>

## features/cloud_print/cloud_print_upload_section.dart

- `class CloudPrintUploadSection extends StatefulWidget`
  <sub>class · features/cloud_print/cloud_print_upload_section.dart:11</sub>
    - `const CloudPrintUploadSection({ super.key, required this.controller, required this.canPickFiles, this.picking = false, required this.onPickFiles, this.onOpenBhpan, required this.onRequestUpload, });`  <sub>:12</sub>
    - `State<CloudPrintUploadSection> createState() => …`  <sub>:30</sub>

## features/cloud_print/cloud_print_upload_widgets.dart

- `class CloudPrintPageNumberField extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_upload_widgets.dart:10</sub>
    - `const CloudPrintPageNumberField({ super.key, required this.fieldKey, required this.controller, required this.enabled, required this.placeholder, required this.onChanged, this.textInputAction = TextInputAction.done, });`  <sub>:11</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:29</sub>
- `class CloudPrintSelectedFileRow extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_upload_widgets.dart:59</sub>
    - `const CloudPrintSelectedFileRow({ super.key, required this.file, required this.controller, });`  <sub>:60</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:70</sub>
- `class CloudPrintOptionRow extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_upload_widgets.dart:133</sub>
    - `const CloudPrintOptionRow({ super.key, required this.label, required this.child, this.note, });`  <sub>:134</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:146</sub>
- `class CloudPrintCopiesRow extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_upload_widgets.dart:173</sub>
    - `const CloudPrintCopiesRow({ super.key, required this.copies, required this.disabled, required this.onChanged, });`  <sub>:174</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:233</sub>
- `class CloudPrintUploadOutcomeBadge extends StatelessWidget`
  <sub>class · features/cloud_print/cloud_print_upload_widgets.dart:306</sub>
    - `const CloudPrintUploadOutcomeBadge({super.key, required this.state});`  <sub>:307</sub>
    - `Widget build(BuildContext context) => …`  <sub>:312</sub>
