# Flutter 功能域：settings

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/settings/` 的页面、域内组件与模型。

## 目录

- [features/settings/accent_theme_preview.dart](#featuressettingsaccentthemepreviewdart) (2)
- [features/settings/gateway_challenge_page.dart](#featuressettingsgatewaychallengepagedart) (1)
- [features/settings/maintenance_pages.dart](#featuressettingsmaintenancepagesdart) (2)
- [features/settings/network_diagnostics_live_section.dart](#featuressettingsnetworkdiagnosticslivesectiondart) (1)
- [features/settings/network_diagnostics_page.dart](#featuressettingsnetworkdiagnosticspagedart) (6)
- [features/settings/preferences_pages.dart](#featuressettingspreferencespagesdart) (4)
- [features/settings/settings_page.dart](#featuressettingssettingspagedart) (1)
- [features/settings/settings_route_section.dart](#featuressettingssettingsroutesectiondart) (1)
- [features/settings/startup_update_hint.dart](#featuressettingsstartupupdatehintdart) (1)

## features/settings/accent_theme_preview.dart

- `class AccentThemePicker extends StatelessWidget` — Device-level palette selection. Preview content is synthetic, never a course
  <sub>class · features/settings/accent_theme_preview.dart:8</sub>
    - `const AccentThemePicker({super.key});`  <sub>:9</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:12</sub>
- `class AccentCoursePreview extends StatefulWidget`
  <sub>class · features/settings/accent_theme_preview.dart:131</sub>
    - `const AccentCoursePreview({super.key, required this.accent});`  <sub>:132</sub>
    - `State<AccentCoursePreview> createState() => …`  <sub>:136</sub>

## features/settings/gateway_challenge_page.dart

- `class GatewayChallengePage extends StatefulWidget`
  <sub>class · features/settings/gateway_challenge_page.dart:11</sub>
    - `const GatewayChallengePage({super.key, required this.gateway});`  <sub>:12</sub>
    - `State<GatewayChallengePage> createState() => …`  <sub>:15</sub>

## features/settings/maintenance_pages.dart

- `class SoftwareUpdatePage extends StatefulWidget`
  <sub>class · features/settings/maintenance_pages.dart:19</sub>
    - `const SoftwareUpdatePage({ super.key, required this.service, this.downloader, this.initialVersion, this.initialResult, this.initialCheckedAt, });`  <sub>:20</sub>
    - `State<SoftwareUpdatePage> createState() => …`  <sub>:34</sub>
- `class DiagnosticsPage extends StatefulWidget`
  <sub>class · features/settings/maintenance_pages.dart:215</sub>
    - `const DiagnosticsPage({ super.key, required this.service, required this.mirror, });`  <sub>:216</sub>
    - `State<DiagnosticsPage> createState() => …`  <sub>:224</sub>

## features/settings/network_diagnostics_live_section.dart

- `class LiveServiceHealthSection extends StatelessWidget` — Displays live passive telemetry recorded by [ServiceHealthTracker] across
  <sub>class · features/settings/network_diagnostics_live_section.dart:11</sub>
    - `const LiveServiceHealthSection({super.key, this.tracker});`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:47</sub>

## features/settings/network_diagnostics_page.dart

- `typedef AcademicProbe =`
  <sub>typedef · features/settings/network_diagnostics_page.dart:13</sub>
- `class NetworkProbeResult` — Only aggregate counts and error codes leave a probe. Response bodies and
  <sub>class · features/settings/network_diagnostics_page.dart:21</sub>
    - `const NetworkProbeResult({ required this.count, this.fromCache, this.stale = false, this.failure, });`  <sub>:22</sub>
- `class NetworkProbe`
  <sub>class · features/settings/network_diagnostics_page.dart:34</sub>
    - `const NetworkProbe(this.title, this.read);`  <sub>:35</sub>
    - `final Future<NetworkProbeResult> Function(bool force) read;`  <sub>:37</sub>
- `List<NetworkProbe> schoolNetworkProbes( MirrorService service, { AcademicProbe? academic, }) {…}`
  <sub>function · features/settings/network_diagnostics_page.dart:40</sub>
- `class NetworkDiagnosticsPage extends StatelessWidget`
  <sub>class · features/settings/network_diagnostics_page.dart:163</sub>
    - `const NetworkDiagnosticsPage({ super.key, required this.service, this.tracker, });`  <sub>:164</sub>
    - `Widget build(BuildContext context) => …`  <sub>:172</sub>
- `class SchoolNetworkChecks extends StatefulWidget` — Injectable checks also allow deterministic delayed-render tests without
  <sub>class · features/settings/network_diagnostics_page.dart:205</sub>
    - `const SchoolNetworkChecks({ super.key, required this.probes, this.showLiveHealth = false, this.tracker, });`  <sub>:206</sub>
    - `State<SchoolNetworkChecks> createState() => …`  <sub>:216</sub>

## features/settings/preferences_pages.dart

- `class AppearancePage extends StatelessWidget`
  <sub>class · features/settings/preferences_pages.dart:15</sub>
    - `const AppearancePage({super.key});`  <sub>:16</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:18</sub>
- `class SystemPreferencesPage extends StatefulWidget`
  <sub>class · features/settings/preferences_pages.dart:99</sub>
    - `const SystemPreferencesPage({ super.key, this.service = const NativeSystemSettingsService(), });`  <sub>:100</sub>
    - `State<SystemPreferencesPage> createState() => …`  <sub>:106</sub>
- `class PrivacyPage extends StatelessWidget`
  <sub>class · features/settings/preferences_pages.dart:365</sub>
    - `const PrivacyPage({super.key});`  <sub>:366</sub>
    - `Widget build(BuildContext context) => …`  <sub>:368</sub>
- `class AboutPage extends StatefulWidget`
  <sub>class · features/settings/preferences_pages.dart:414</sub>
    - `const AboutPage({ super.key, this.system = const NativeSystemSettingsService(), });`  <sub>:415</sub>
    - `State<AboutPage> createState() => …`  <sub>:421</sub>

## features/settings/settings_page.dart

- `class SettingsPage extends StatefulWidget`
  <sub>class · features/settings/settings_page.dart:26</sub>
    - `const SettingsPage({ super.key, required this.service, required this.onSignOut, this.capabilities, this.accountName, this.accountId, this.route, required this.maintenance, });`  <sub>:27</sub>
    - `final Future<void> Function() onSignOut;`  <sub>:44</sub>
    - `State<SettingsPage> createState() => …`  <sub>:49</sub>

## features/settings/settings_route_section.dart

- `class SettingsRouteSection extends StatelessWidget` — Displays verified school route status, WebVPN challenge entry, route
  <sub>class · features/settings/settings_route_section.dart:15</sub>
    - `const SettingsRouteSection({ super.key, required this.route, required this.routeRevision, required this.busy, required this.changingRoute, required this.routeNotice, required this.pendingReauthRoute, required this.accountId, required this.verifiedRoute, required this.gatewayVerification, required this.onChangeRoute, required this.onOpenGatewayChallenge, });`  <sub>:16</sub>
    - `static String routeLabel(RouteChoice route) => …`  <sub>:43</sub>
    - `static String shortRouteLabel(RouteChoice route) => …`  <sub>:49</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:56</sub>

## features/settings/startup_update_hint.dart

- `class StartupUpdateHint extends StatefulWidget` — Same quiet hint posture as diagnostics, but a separate informational state.
  <sub>class · features/settings/startup_update_hint.dart:11</sub>
    - `const StartupUpdateHint({ super.key, required this.controller, required this.child, });`  <sub>:12</sub>
    - `State<StartupUpdateHint> createState() => …`  <sub>:21</sub>
