# Flutter 功能域：cloud_print

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/cloud_print/` 的页面、域内组件与模型。

## features/cloud_print/cloud_print_controller.dart

- `enum CloudPrintTab { queue, stations }`
  <sub>enum · features/cloud_print/cloud_print_controller.dart:13</sub>
- `class CloudPrintController extends SafeChangeNotifier` — Manages independent queue reads, station reads, in-memory upload staging,
  <sub>class · features/cloud_print/cloud_print_controller.dart:20</sub>
    - `bool matchesSelection( List<CloudPrintSelectedFile> batch, CloudPrintOptions options, ) {…}`  <sub>:34</sub>
    - `CloudPrintTab get tab => …`  <sub>:70</sub>
    - `List<CloudPrintJob>? get jobs => …`  <sub>:71</sub>
    - `bool get loadingJobs => …`  <sub>:72</sub>
    - `FailureCode? get jobsFailure => …`  <sub>:73</sub>
    - `String? get jobsFailureDetail => …`  <sub>:74</sub>
    - `List<CloudPrintStation>? get stations => …`  <sub>:76</sub>
    - `bool get loadingStations => …`  <sub>:77</sub>
    - `FailureCode? get stationsFailure => …`  <sub>:78</sub>
    - `List<CloudPrintSelectedFile> get selectedFiles => …`  <sub>:80</sub>
    - `List<CloudPrintSelectedFile> get validSelectedFiles => …`  <sub>:82</sub>
    - `String? get selectionNotice => …`  <sub>:84</sub>
    - `CloudPrintOptions get options => …`  <sub>:85</sub>
    - `bool get uploading => …`  <sub>:86</sub>
    - `String? get uploadingFileName => …`  <sub>:87</sub>
    - `int get uploadingIndex => …`  <sub>:88</sub>
    - `int get uploadingTotal => …`  <sub>:89</sub>
    - `List<CloudPrintUploadRecord> get uploadRecords => …`  <sub>:90</sub>
    - `String? get deletingJobId => …`  <sub>:92</sub>
    - `MutationResponse? get deleteNotice => …`  <sub>:93</sub>
    - `bool isDeleteUncertain(String jobId) => …`  <sub>:94</sub>
    - `bool get anyDisablesAutoPaper => …`  <sub>:96</sub>
    - `bool get allDisablesAutoPaper => …`  <sub>:98</sub>
    - `bool get allSelectedImages => …`  <sub>:101</sub>
    - `bool get hasSelectedJpeg => …`  <sub>:104</sub>
    - `bool get hasSelectedTxt => …`  <sub>:106</sub>
    - `String? get optionsValidationError => …`  <sub>:108</sub>
    - `bool get canSubmitUpload => …`  <sub>:111</sub>
    - `void selectTab(CloudPrintTab next) {…}`  <sub>:117</sub>
    - `Future<void> loadJobs({bool force = false}) async {…}`  <sub>:128</sub>
    - `Future<void> loadStations({bool force = false}) async {…}`  <sub>:170</sub>
    - `Future<void> addPickedFiles(List<XFile> files) async {…}`  <sub>:202</sub>
    - `void reportSelectionNotice(String message) {…}`  <sub>:272</sub>
    - `void removeSelectedFile(String id) {…}`  <sub>:278</sub>
    - `void clearSelectedFiles() {…}`  <sub>:285</sub>
    - `void clearUploadRecords() {…}`  <sub>:293</sub>
    - `void clearDeleteNotice() {…}`  <sub>:299</sub>
    - `void setColor(CloudPrintColor color) {…}`  <sub>:305</sub>
    - `void setPaper(CloudPrintPaper paper) {…}`  <sub>:311</sub>
    - `void setDuplex(CloudPrintDuplex duplex) {…}`  <sub>:317</sub>
    - `void setCopies(int copies) {…}`  <sub>:323</sub>
    - `void setPageRange({int? from, int? to, bool clear = false}) {…}`  <sub>:330</sub>
    - `void setConvertJpegToPdf(bool enabled) {…}`  <sub>:346</sub>
    - `Future<void> submitSelectedUploads() async {…}` — Submits each valid selected file once after explicit user confirmation.  <sub>:354</sub>
    - `Future<void> deleteJob(CloudPrintJob job) async {…}` — Deletes one queued print job once after explicit user confirmation.  <sub>:474</sub>
    - `void dispose() {…}`  <sub>:515</sub>
- `String cloudPrintFailureMessage(FailureCode code) => …`
  <sub>function · features/cloud_print/cloud_print_controller.dart:524</sub>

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
