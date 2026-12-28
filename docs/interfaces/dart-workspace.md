# 工作区壳层（flutter/lib/workspace）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
导航、功能登记表与布局壳。

## 目录

- [workspace/desktop_command_palette.dart](#workspacedesktopcommandpalettedart) (1)
- [workspace/desktop_sidebar_panel.dart](#workspacedesktopsidebarpaneldart) (1)
- [workspace/desktop_workspace_shell.dart](#workspacedesktopworkspaceshelldart) (1)
- [workspace/desktop_workspace_sidebar.dart](#workspacedesktopworkspacesidebardart) (5)
- [workspace/mobile_workspace_shell.dart](#workspacemobileworkspaceshelldart) (1)
- [workspace/more_hub_cards.dart](#workspacemorehubcardsdart) (1)
- [workspace/more_page.dart](#workspacemorepagedart) (1)
- [workspace/service_directory.dart](#workspaceservicedirectorydart) (2)
- [workspace/service_search.dart](#workspaceservicesearchdart) (6)
- [workspace/workspace_back_guard.dart](#workspaceworkspacebackguarddart) (3)
- [workspace/workspace_catalog.dart](#workspaceworkspacecatalogdart) (2)
- [workspace/workspace_connection_frame.dart](#workspaceworkspaceconnectionframedart) (2)
- [workspace/workspace_shell.dart](#workspaceworkspaceshelldart) (1)
- [workspace/workspace_shell_controller.dart](#workspaceworkspaceshellcontrollerdart) (2)
- [workspace/workspace_shortcut_preferences.dart](#workspaceworkspaceshortcutpreferencesdart) (1)
- [workspace/workspace_shortcuts.dart](#workspaceworkspaceshortcutsdart) (2)
- [workspace/workspace_tab_transition.dart](#workspaceworkspacetabtransitiondart) (3)
- [workspace/workspace_types.dart](#workspaceworkspacetypesdart) (3)

## workspace/desktop_command_palette.dart

- `Future<void> showDesktopCommandPalette( BuildContext context, { required ValueChanged<String> onSelect, List<String> recent = const [], }) => …` — Opens a desktop command palette (`⌘K` / `Ctrl+K`) to jump directly to any
  <sub>function · workspace/desktop_command_palette.dart:14</sub>

## workspace/desktop_sidebar_panel.dart

- `class DesktopSidebarPanel extends StatefulWidget` — Keeps section and scroll state independent of the destination navigators.
  <sub>class · workspace/desktop_sidebar_panel.dart:13</sub>
    - `const DesktopSidebarPanel({ super.key, required this.selected, required this.accountName, required this.isDemo, required this.collapsed, required this.onSelect, required this.onCollapse, required this.onSearch, this.onBack, this.onForward, });`  <sub>:14</sub>
    - `State<DesktopSidebarPanel> createState() => …`  <sub>:37</sub>

## workspace/desktop_workspace_shell.dart

- `class DesktopWorkspaceShell extends StatefulWidget` — 桌面侧栏壳：侧栏 + IndexedStack 惰性挂载各目的地。选中状态、已访问
  <sub>class · workspace/desktop_workspace_shell.dart:22</sub>
    - `const DesktopWorkspaceShell({ super.key, required this.shell, required this.service, required this.platformActions, this.accountName, this.accountId, this.route, this.onSignOut, });`  <sub>:23</sub>
    - `final Future<void> Function()? onSignOut;`  <sub>:40</sub>
    - `State<DesktopWorkspaceShell> createState() => …`  <sub>:43</sub>

## workspace/desktop_workspace_sidebar.dart

- `Widget workspaceBrandIdentity( BuildContext context, { required String? accountName, required bool isDemo, VoidCallback? onCollapseSidebar, }) {…}` — 品牌区与侧栏条目：桌面壳的静态与轻交互部分，不持有导航状态。
  <sub>function · workspace/desktop_workspace_sidebar.dart:12</sub>
- `Widget workspaceSidebarSearchTrigger( BuildContext context, { required VoidCallback onPressed, }) => …`
  <sub>function · workspace/desktop_workspace_sidebar.dart:89</sub>
- `Widget workspaceSidebarSectionHeader( BuildContext context, { required WorkspaceSection section, required bool collapsed, required VoidCallback onToggle, }) => …`
  <sub>function · workspace/desktop_workspace_sidebar.dart:206</sub>
- `Widget workspaceSidebarItem( BuildContext context, { required WorkspaceDestination destination, required bool selected, required VoidCallback onPressed, }) => …`
  <sub>function · workspace/desktop_workspace_sidebar.dart:245</sub>
- `Widget workspaceSidebarFooter( BuildContext context, { required bool Function(String id) isSelected, required void Function(String id) onSelect, }) => …`
  <sub>function · workspace/desktop_workspace_sidebar.dart:262</sub>

## workspace/mobile_workspace_shell.dart

- `class MobileWorkspaceShell extends StatefulWidget` — 移动标签壳：底部导航 + 每个目的地一个常驻导航栈。选中状态与导航栈
  <sub>class · workspace/mobile_workspace_shell.dart:23</sub>
    - `const MobileWorkspaceShell({ super.key, required this.shell, required this.service, required this.platformActions, this.accountName, this.accountId, this.route, this.onSignOut, this.externalDestinations, this.takeInitialDestination, });`  <sub>:24</sub>
    - `final Future<void> Function()? onSignOut;`  <sub>:42</sub>
    - `final Future<String?> Function()? takeInitialDestination;`  <sub>:44</sub>
    - `State<MobileWorkspaceShell> createState() => …`  <sub>:46</sub>

## workspace/more_hub_cards.dart

- `class MoreControlHub extends StatelessWidget` — Tactile two-card control hub at the top of MorePage:
  <sub>class · workspace/more_hub_cards.dart:9</sub>
    - `const MoreControlHub({ super.key, required this.demo, required this.onOpenSettings, required this.onOpenDiagnostics, this.accountName, this.accountId, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:26</sub>

## workspace/more_page.dart

- `class MorePage extends StatefulWidget` — The "更多" surface: the five primary destinations live in the tab bar,
  <sub>class · workspace/more_page.dart:21</sub>
    - `const MorePage({ super.key, required this.service, required this.platformActions, required this.destinations, required this.onSignOut, required this.openFeature, this.accountName, this.accountId, this.route, });`  <sub>:22</sub>
    - `final Future<void> Function() onSignOut;`  <sub>:37</sub>
    - `State<MorePage> createState() => …`  <sub>:44</sub>

## workspace/service_directory.dart

- `WorkspaceContext buildDirectoryContext({ required MirrorService service, required PlatformActions platformActions, required List<WorkspaceDestination> destinations, required Future<void> Function() onSignOut, String? accountName, String? accountId, RouteChoice? route, required void Function(String id) openDestination, }) => …` — Builds the context every feature row is opened with. The rows never
  <sub>function · workspace/service_directory.dart:16</sub>
- `class ServiceDirectory extends StatelessWidget` — The grouped feature list of the "更多" surface.
  <sub>class · workspace/service_directory.dart:42</sub>
    - `const ServiceDirectory({ super.key, required this.service, required this.platformActions, required this.destinations, required this.onSignOut, this.openFeature, this.excludedDestinationIds = const {}, this.area, this.accountName, this.accountId, this.route, });`  <sub>:43</sub>
    - `final Future<void> Function() onSignOut;`  <sub>:60</sub>
    - `static bool includes(WorkspaceDestination destination) => …`  <sub>:68</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:78</sub>

## workspace/service_search.dart

- `enum ServiceArea`
  <sub>enum · workspace/service_search.dart:7</sub>
    - `const ServiceArea(this.label, this.shortLabel);`  <sub>:15</sub>
- `class ServiceDescriptor` — Metadata refers to the existing navigation destination, not a second page factory.
  <sub>class · workspace/service_search.dart:21</sub>
    - `const ServiceDescriptor({ this.destination, this.officialId, this.officialTitle, required this.area, required this.aliases, required this.description, required this.sensitivity, required this.cachePolicy, });`  <sub>:22</sub>
    - `String get id => …`  <sub>:34</sub>
    - `String get title => …`  <sub>:35</sub>
    - `IconData get icon => …`  <sub>:36</sub>
    - `bool matches(String query) {…}`  <sub>:40</sub>
- `List<ServiceDescriptor> searchableServices( List<WorkspaceDestination> destinations, ) => …` — Searches compile-time metadata; it does not request school or personal data.
  <sub>function · workspace/service_search.dart:53</sub>
- `ServiceArea serviceArea(WorkspaceDestination destination) {…}` — Browsing and local search must classify the same destination identically.
  <sub>function · workspace/service_search.dart:102</sub>
- `Future<void> openServiceDescriptor( BuildContext context, WorkspaceContext workspace, ServiceDescriptor entry, ) async {…}`
  <sub>function · workspace/service_search.dart:221</sub>
- `class ServiceSearchContent extends StatelessWidget` — Shared service search field and grouped local results on the More page.
  <sub>class · workspace/service_search.dart:245</sub>
    - `const ServiceSearchContent({ super.key, required this.workspace, required this.destinations, required this.controller, required this.query, required this.onChanged, });`  <sub>:246</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:262</sub>

## workspace/workspace_back_guard.dart

- `class WorkspaceBackController extends SafeChangeNotifier` — Attached to each tab's first route, so detail routes and dialogs retain
  <sub>class · workspace/workspace_back_guard.dart:12</sub>
    - `bool get exitArmed => …`  <sub>:19</sub>
    - `void disarm() {…}`  <sub>:21</sub>
    - `void back({required bool atWorkspace, required VoidCallback goToWorkspace}) {…}`  <sub>:28</sub>
    - `void didChangeAppLifecycleState(AppLifecycleState state) {…}`  <sub>:44</sub>
    - `void dispose() {…}`  <sub>:49</sub>
- `class WorkspaceBackHint extends StatelessWidget`
  <sub>class · workspace/workspace_back_guard.dart:56</sub>
    - `const WorkspaceBackHint({super.key, required this.controller});`  <sub>:57</sub>
    - `Widget build(BuildContext context) => …`  <sub>:61</sub>
- `Widget guardWorkspaceBack({ required Widget child, required VoidCallback onBack, }) => …`
  <sub>function · workspace/workspace_back_guard.dart:104</sub>

## workspace/workspace_catalog.dart

- `WorkspaceDestination? destinationById(String id) {…}` — 按 id 查找；壳层与今日快捷入口只使用字符串标识。
  <sub>function · workspace/workspace_catalog.dart:413</sub>
- `List<WorkspaceDestination> sidebarDestinations(WorkspaceSection section) => …` — 某个侧栏分组内的条目，顺序即登记顺序。
  <sub>function · workspace/workspace_catalog.dart:431</sub>

## workspace/workspace_connection_frame.dart

- `class WorkspaceConnectionFrame extends StatelessWidget` — Restored tabs can be the first screen a user sees. Keep the navigation
  <sub>class · workspace/workspace_connection_frame.dart:15</sub>
    - `const WorkspaceConnectionFrame({ super.key, required this.destination, required this.child, });`  <sub>:16</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:26</sub>
- `class WorkspacePageScope extends InheritedWidget` — A tab's initial route builder lives as long as its keyed Navigator. The
  <sub>class · workspace/workspace_connection_frame.dart:111</sub>
    - `const WorkspacePageScope({ super.key, required this.configuration, required this.buildRoot, required super.child, });`  <sub>:112</sub>
    - `final Widget Function(BuildContext, WorkspaceDestination) buildRoot;`  <sub>:120</sub>
    - `static WidgetBuilder builderFor(WorkspaceDestination destination) => …`  <sub>:122</sub>
    - `bool updateShouldNotify(WorkspacePageScope oldWidget) => …`  <sub>:128</sub>

## workspace/workspace_shell.dart

- `class GinkgoApp extends StatelessWidget` — 工作区外壳：只负责会话切换、移动/桌面布局与功能登记表的消费，
  <sub>class · workspace/workspace_shell.dart:35</sub>
    - `const GinkgoApp({ super.key, required this.service, this.platformActions = const PlatformActions(), this.brightness, this.preferences, this.startupUpdate, this.accountName, this.accountId, this.route, this.offlineState = WorkspaceOfflineState.online, this.offlineMessage, this.offlineReauthNeeded = false, this.onRetryRestore, this.onSignOut, this.onReauthenticate, });`  <sub>:36</sub>
    - `final Future<void> Function()? onRetryRestore;`  <sub>:67</sub>
    - `final Future<void> Function()? onSignOut;`  <sub>:68</sub>
    - `Widget build(BuildContext context) => …`  <sub>:71</sub>

## workspace/workspace_shell_controller.dart

- `class WorkspaceShell extends StatefulWidget` — Shared navigation state above the mobile/desktop breakpoint. The concrete
  <sub>class · workspace/workspace_shell_controller.dart:16</sub>
    - `const WorkspaceShell({ super.key, required this.service, required this.platformActions, required this.mobileBuilder, required this.desktopBuilder, this.accountName, this.accountId, this.route, this.onSignOut, });`  <sub>:17</sub>
    - `final Widget Function(WorkspaceShellState shell) mobileBuilder;`  <sub>:31</sub>
    - `final Widget Function(WorkspaceShellState shell) desktopBuilder;`  <sub>:32</sub>
    - `final Future<void> Function()? onSignOut;`  <sub>:36</sub>
    - `State<WorkspaceShell> createState() => …`  <sub>:39</sub>
- `class WorkspaceShellState extends State<WorkspaceShell>`
  <sub>class · workspace/workspace_shell_controller.dart:42</sub>
    - `String selectedId = mobileDestinations.first.id;`  <sub>:44</sub>
    - `final navigators = <String, GlobalKey<NavigatorState>> {…}`  <sub>:45</sub>
    - `final Set<String> visited = {…}`  <sub>:46</sub>
    - `void initState() {…}`  <sub>:50</sub>
    - `void didHaveMemoryPressure() {…}`  <sub>:56</sub>
    - `void dispose() {…}`  <sub>:64</sub>
    - `void didChangeDependencies() {…}`  <sub>:70</sub>
    - `int get mobileIndex {…}`  <sub>:85</sub>
    - `GlobalKey<NavigatorState> navigatorFor(String id) => …`  <sub>:92</sub>
    - `void onMobileTab(int index, {bool persist = false}) {…}`  <sub>:95</sub>
    - `void select(String id) {…}`  <sub>:104</sub>
    - `Widget build(BuildContext context) => …`  <sub>:117</sub>

## workspace/workspace_shortcut_preferences.dart

- `class WorkspaceShortcutPreferences extends SafeChangeNotifier` — Local-only, account-bound preferences. A null selection means defaults;
  <sub>class · workspace/workspace_shortcut_preferences.dart:13</sub>
    - `static const defaultIds = ['checkin', 'schedule', 'homework', 'library'];`  <sub>:22</sub>
    - `static const maxItems = 4;`  <sub>:23</sub>
    - `final Future<String?> Function()? read;` — Test seams; the widget uses the file backend, not school services.  <sub>:29</sub>
    - `final Future<void> Function(String)? write;`  <sub>:30</sub>
    - `List<String>? get ids => …`  <sub>:32</sub>
    - `bool ready = false;`  <sub>:33</sub>
    - `bool loading = false;`  <sub>:34</sub>
    - `bool saving = false;`  <sub>:35</sub>
    - `bool get memoryOnly => …`  <sub>:51</sub>
    - `static bool validIds(List<String> ids) => …`  <sub>:55</sub>
    - `static List<String> decode(String source) {…}`  <sub>:66</sub>
    - `Future<void> restore() async {…}`  <sub>:150</sub>
    - `Future<bool> save(List<String> ids) async {…}`  <sub>:170</sub>

## workspace/workspace_shortcuts.dart

- `class WorkspaceShortcut`
  <sub>class · workspace/workspace_shortcuts.dart:9</sub>
    - `const WorkspaceShortcut({ required this.id, required this.title, required this.icon, });`  <sub>:10</sub>
- `class WorkspaceShortcuts extends StatefulWidget` — Local-only pinned entry points. The caller owns navigation and supplies
  <sub>class · workspace/workspace_shortcuts.dart:23</sub>
    - `const WorkspaceShortcuts({ super.key, required this.accountId, required this.demo, required this.choices, required this.onOpen, this.onSelectedIdsChanged, this.onEditingChanged, this.storageRoot, });`  <sub>:24</sub>
    - `State<WorkspaceShortcuts> createState() => …`  <sub>:44</sub>

## workspace/workspace_tab_transition.dart

- `class WorkspaceTabMotion extends StatefulWidget` — One clock above the tabs' inactive TickerModes. Only the original incoming
  <sub>class · workspace/workspace_tab_transition.dart:7</sub>
    - `const WorkspaceTabMotion({ super.key, required this.controller, required this.child, });`  <sub>:8</sub>
    - `State<WorkspaceTabMotion> createState() => …`  <sub>:18</sub>
- `class WorkspaceTabScaffold extends StatefulWidget` — Cupertino tab layout with a continuous page turn. Visited tabs retain their
  <sub>class · workspace/workspace_tab_transition.dart:121</sub>
    - `const WorkspaceTabScaffold({ super.key, required this.controller, required this.tabBar, required this.tabBuilder, });`  <sub>:122</sub>
    - `State<WorkspaceTabScaffold> createState() => …`  <sub>:134</sub>
- `class WorkspaceTabTransition extends StatelessWidget` — The departing page recedes by a quarter-width beneath the incoming layer.
  <sub>class · workspace/workspace_tab_transition.dart:323</sub>
    - `const WorkspaceTabTransition({ super.key, required this.index, required this.child, });`  <sub>:324</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:334</sub>

## workspace/workspace_types.dart

- `enum WorkspaceSection`
  <sub>enum · workspace/workspace_types.dart:8</sub>
    - `const WorkspaceSection(this.title);`  <sub>:14</sub>
- `class WorkspaceContext` — Page construction context: capabilities are resolved once above the page.
  <sub>class · workspace/workspace_types.dart:19</sub>
    - `final Future<void> Function()? onSignOut;`  <sub>:42</sub>
- `class WorkspaceDestination`
  <sub>class · workspace/workspace_types.dart:47</sub>
    - `const WorkspaceDestination({ required this.id, required this.title, required this.icon, required this.build, this.mobileLabel, this.section, this.mobileTab, this.sidebar = true, this.footer = false, });`  <sub>:48</sub>
    - `final Widget Function(WorkspaceContext context) build;`  <sub>:63</sub>
