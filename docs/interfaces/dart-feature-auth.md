# Flutter 功能域：auth

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/auth/` 的页面、域内组件与模型。

## 目录

- [features/auth/login_brand_header.dart](#featuresauthloginbrandheaderdart) (1)
- [features/auth/login_challenge_row.dart](#featuresauthloginchallengerowdart) (2)
- [features/auth/login_credential_field.dart](#featuresauthlogincredentialfielddart) (1)
- [features/auth/login_feedback.dart](#featuresauthloginfeedbackdart) (4)
- [features/auth/login_form_section.dart](#featuresauthloginformsectiondart) (1)
- [features/auth/login_page.dart](#featuresauthloginpagedart) (1)
- [features/auth/login_retry_pause.dart](#featuresauthloginretrypausedart) (1)
- [features/auth/login_route_selector.dart](#featuresauthloginrouteselectordart) (1)
- [features/auth/session_recovery_page.dart](#featuresauthsessionrecoverypagedart) (1)

## features/auth/login_brand_header.dart

- `class LoginBrandHeader extends StatelessWidget` — Branded hero mark, title, and tagline shown at the top of the sign-in form.
  <sub>class · features/auth/login_brand_header.dart:7</sub>
    - `const LoginBrandHeader({super.key, required this.tallViewport});`  <sub>:8</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:17</sub>

## features/auth/login_challenge_row.dart

- `class LoginChallengeRow extends StatelessWidget` — Displays the login captcha image and its refresh control inside the form card.
  <sub>class · features/auth/login_challenge_row.dart:7</sub>
    - `const LoginChallengeRow({ super.key, required this.challenge, required this.busy, required this.challengeBusy, required this.onRefresh, });`  <sub>:8</sub>
    - `final void Function(String? expectedId) onRefresh;`  <sub>:19</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:22</sub>
- `class LoginRememberRow extends StatelessWidget`
  <sub>class · features/auth/login_challenge_row.dart:99</sub>
    - `const LoginRememberRow({ super.key, required this.remember, required this.prefilledFromVault, required this.busy, required this.onChanged, });`  <sub>:100</sub>
    - `Widget build(BuildContext context) => …`  <sub>:114</sub>

## features/auth/login_credential_field.dart

- `Widget loginCredentialField({ required BuildContext context, required bool busy, required bool challengeBusy, required bool showPassword, required VoidCallback togglePassword, required Key key, required TextEditingController controller, required String placeholder, required String label, bool obscure = false, TextInputAction? textInputAction, Iterable<String>? autofillHints, ValueChanged<String>? onSubmitted, }) => …`
  <sub>function · features/auth/login_credential_field.dart:4</sub>

## features/auth/login_feedback.dart

- `class LoginFeedback extends StatelessWidget`
  <sub>class · features/auth/login_feedback.dart:8</sub>
    - `const LoginFeedback({super.key, required this.message});`  <sub>:9</sub>
    - `Widget build(BuildContext context) => …`  <sub>:13</sub>
- `class LoginNetworkNote extends StatelessWidget`
  <sub>class · features/auth/login_feedback.dart:40</sub>
    - `const LoginNetworkNote({super.key});`  <sub>:41</sub>
    - `Widget build(BuildContext context) => …`  <sub>:43</sub>
- `class LoginPreferencesRecovery extends StatelessWidget`
  <sub>class · features/auth/login_feedback.dart:53</sub>
    - `const LoginPreferencesRecovery({super.key, required this.onRetry});`  <sub>:54</sub>
    - `Widget build(BuildContext context) => …`  <sub>:58</sub>
- `class LoginPreferencesSaveFailure extends StatelessWidget`
  <sub>class · features/auth/login_feedback.dart:65</sub>
    - `const LoginPreferencesSaveFailure({super.key, required this.enabled});`  <sub>:66</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:70</sub>

## features/auth/login_form_section.dart

- `class LoginFormSection extends StatelessWidget` — Grouped unified-auth credential form card (route, student ID, password,
  <sub>class · features/auth/login_form_section.dart:15</sub>
    - `const LoginFormSection({ super.key, required this.route, required this.account, required this.password, required this.captcha, required this.remember, required this.prefilledFromVault, required this.busy, required this.challengeBusy, required this.showPassword, required this.needCaptcha, required this.challenge, required this.error, required this.retryPauseActive, required this.onChangeRoute, required this.onTogglePassword, required this.onToggleRemember, required this.onRefreshChallenge, required this.onSubmit, required this.onDemo, this.onRetryPreferences, });`  <sub>:16</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:88</sub>

## features/auth/login_page.dart

- `class LoginPage extends StatefulWidget`
  <sub>class · features/auth/login_page.dart:21</sub>
    - `const LoginPage({ super.key, required this.service, required this.onSignedIn, required this.onDemo, this.initialMessage, this.initialCaptcha = false, this.initialAccountHint, this.initialRoute, this.onRetryPreferences, this.challengeGateway, this.savedCredential, this.beforeSessionAction, });`  <sub>:22</sub>
    - `final Future<void> Function()? beforeSessionAction;`  <sub>:47</sub>
    - `State<LoginPage> createState() => …`  <sub>:50</sub>

## features/auth/login_retry_pause.dart

- `class LoginRetryPause` — Local pacing after explicit password rejection; network/captcha errors do
  <sub>class · features/auth/login_retry_pause.dart:7</sub>
    - `static const int maxPauseSeconds = 300;`  <sub>:11</sub>
    - `final void Function() onTick;`  <sub>:13</sub>
    - `final DateTime Function() _now;`  <sub>:14</sub>
    - `int rejected = 0;`  <sub>:15</sub>
    - `int remaining = 0;`  <sub>:16</sub>
    - `int? get retryUntilEpochMs => …`  <sub>:20</sub>
    - `String get message => …`  <sub>:22</sub>
    - `void restore({ required int rejectedCount, required int? retryUntilEpochMs, }) {…}` — Restores persisted pacing across app restarts, clamping the remaining  <sub>:28</sub>
    - `bool record(FailureCode? failure) {…}`  <sub>:48</sub>
    - `void reset() {…}`  <sub>:65</sub>
    - `void dispose() => …`  <sub>:85</sub>

## features/auth/login_route_selector.dart

- `class LoginRouteSelector extends StatelessWidget` — Persistent network-route choice shown on the login page.
  <sub>class · features/auth/login_route_selector.dart:9</sub>
    - `const LoginRouteSelector({ super.key, required this.route, required this.onChanged, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:26</sub>

## features/auth/session_recovery_page.dart

- `class SessionRecoveryPage extends StatelessWidget`
  <sub>class · features/auth/session_recovery_page.dart:5</sub>
    - `const SessionRecoveryPage({ super.key, required this.message, required this.onRetry, required this.onLogin, });`  <sub>:6</sub>
    - `Widget build(BuildContext context) => …`  <sub>:17</sub>
