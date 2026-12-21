# 应用外壳组件（flutter/lib/app）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
CupertinoApp 组合与主题桥接。

## app/ginkgo_app.dart

- `class GinkgoScrollBehavior extends CupertinoScrollBehavior` — Ensures [CupertinoSliverRefreshControl] works on Android (where Flutter's
  <sub>class · app/ginkgo_app.dart:18</sub>
    - `const GinkgoScrollBehavior();`  <sub>:19</sub>
    - `ScrollPhysics getScrollPhysics(BuildContext context) {…}`  <sub>:22</sub>
- `Widget ginkgoApp({ required Widget home, Brightness? brightness, AppPreferences? preferences, StartupUpdateController? startupUpdate, ExternalLinkLauncher externalLinkLauncher = launchExternalLink, }) {…}`
  <sub>function · app/ginkgo_app.dart:32</sub>
- `Widget ginkgoStartupFailureApp({required VoidCallback onRetry}) => …` — Minimal fallback UI shown if native runtime initialization throws during
  <sub>function · app/ginkgo_app.dart:89</sub>

## app/ginkgo_session_controller.dart

- `enum GinkgoSessionStage { restoring, restoreFailed, signedOut, signedIn, demo }` — High-level lifecycle stage of the root application shell.
  <sub>enum · app/ginkgo_session_controller.dart:15</sub>
- `typedef WorkspaceServiceBinder = MirrorService Function(` — Produces an account-bound [MirrorService] instance for the active signed-in
  <sub>typedef · app/ginkgo_session_controller.dart:19</sub>
- `class GinkgoSessionController extends ChangeNotifier` — Pure session lifecycle state machine for the root shell.
  <sub>class · app/ginkgo_session_controller.dart:31</sub>
    - `Future<void> Function(String? account)? _onClearSessionHint;`  <sub>:53</sub>
    - `GinkgoSessionStage stage = GinkgoSessionStage.restoring;`  <sub>:55</sub>
    - `bool captchaRequired = false;`  <sub>:58</sub>
    - `WorkspaceOfflineState offlineState = WorkspaceOfflineState.online;`  <sub>:59</sub>
    - `bool offlineReauthNeeded = false;`  <sub>:61</sub>
    - `void updateDependencies({ required MirrorService liveService, required AppPreferences preferences, WorkspaceServiceBinder? bindWorkspaceService, ValueChanged<SessionResponse>? onPersistSessionHint, Future<void> Function(String? account)? onClearSessionHint, }) {…}`  <sub>:78</sub>
    - `MirrorService resolveWorkspaceService() {…}`  <sub>:154</sub>
    - `Future<void> awaitPendingRevocation() async {…}`  <sub>:175</sub>
    - `Future<void> retryPreferences() async {…}`  <sub>:186</sub>
    - `Future<void> restore() async {…}`  <sub>:194</sub>
    - `Future<void> signOut() async {…}`  <sub>:331</sub>
    - `Future<void> reauthenticate({ String? reason, RouteChoice? targetRoute, String? accountHint, }) async {…}` — Returns to login without wiping saved credentials or setting  <sub>:353</sub>
    - `void signedIn(SessionResponse response) {…}`  <sub>:376</sub>
    - `void fallbackToLogin() => …`  <sub>:382</sub>
    - `Future<void> exitDemo() async {…}`  <sub>:384</sub>
    - `void enterDemo() => …`  <sub>:391</sub>
    - `void dispose() {…}`  <sub>:403</sub>

## app/ginkgo_session_shell.dart

- `class GinkgoSessionShell extends StatefulWidget` — Root widget shell connecting [GinkgoSessionController], startup update
  <sub>class · app/ginkgo_session_shell.dart:27</sub>
    - `const GinkgoSessionShell({ super.key, required this.liveService, required this.demoService, required this.platformActions, this.preferences, this.initialPlaceholderSession, this.loadUpdateGate, this.startupUpdates, this.challengeGateway, this.bindWorkspaceService, this.onPersistSessionHint, this.onClearSessionHint, });`  <sub>:28</sub>
    - `final Future<UpdateGate?> Function()? loadUpdateGate;`  <sub>:48</sub>
    - `final Future<void> Function(String? account)? onClearSessionHint;`  <sub>:53</sub>
    - `State<GinkgoSessionShell> createState() => …`  <sub>:56</sub>

## main.dart

- `Future<void> main() async {…}`
  <sub>function · main.dart:31</sub>
- `class GinkgoRoot extends StatelessWidget` — Chooses between the real-account session and the explicit offline demo.
  <sub>class · main.dart:65</sub>
    - `const GinkgoRoot({ super.key, this.liveService = const NativeMirrorService(), this.demoService = const DemoMirrorService(), this.preferences, this.initialSessionHint, this.loadUpdateGate, this.startupUpdates, this.challengeGateway, });`  <sub>:66</sub>
    - `final Future<UpdateGate?> Function()? loadUpdateGate;` — 启动时读取最低版本清单；测试与离线场景传 null 即跳过门禁。  <sub>:87</sub>
    - `Widget build(BuildContext context) => …`  <sub>:126</sub>

## startup_page.dart

- `class StartupPage extends StatefulWidget` — 冷启动画面：一枚银杏叶在纸感底色上展开，随后出现字标与细进度线。
  <sub>class · startup_page.dart:11</sub>
    - `const StartupPage({super.key});`  <sub>:12</sub>
    - `State<StartupPage> createState() => …`  <sub>:15</sub>
