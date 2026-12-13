import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/auth_challenge.dart';
import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'login_challenge_row.dart';
import 'login_credential_field.dart';
import 'login_feedback.dart';
import 'login_route_selector.dart';

/// Grouped unified-auth credential form card (route, student ID, password,
/// optional captcha challenge) plus submit button and privacy footer.
class LoginFormSection extends StatelessWidget {
  const LoginFormSection({
    super.key,
    required this.route,
    required this.account,
    required this.password,
    required this.captcha,
    required this.remember,
    required this.prefilledFromVault,
    required this.busy,
    required this.challengeBusy,
    required this.showPassword,
    required this.needCaptcha,
    required this.challenge,
    required this.error,
    required this.retryPauseActive,
    required this.onChangeRoute,
    required this.onTogglePassword,
    required this.onToggleRemember,
    required this.onRefreshChallenge,
    required this.onSubmit,
    required this.onDemo,
    this.onRetryPreferences,
  });

  final RouteChoice route;
  final TextEditingController account;
  final TextEditingController password;
  final TextEditingController captcha;
  final bool remember;
  final bool prefilledFromVault;
  final bool busy;
  final bool challengeBusy;
  final bool showPassword;
  final bool needCaptcha;
  final LoginChallenge? challenge;
  final String? error;
  final bool retryPauseActive;
  final ValueChanged<RouteChoice> onChangeRoute;
  final VoidCallback onTogglePassword;
  final ValueChanged<bool> onToggleRemember;
  final ValueChanged<String?> onRefreshChallenge;
  final VoidCallback onSubmit;
  final VoidCallback onDemo;
  final VoidCallback? onRetryPreferences;

  Widget _field(
    BuildContext context, {
    required Key key,
    required TextEditingController controller,
    required String placeholder,
    required String label,
    bool obscure = false,
    TextInputAction? textInputAction,
    Iterable<String>? autofillHints,
    ValueChanged<String>? onSubmitted,
  }) => loginCredentialField(
    context: context,
    busy: busy,
    challengeBusy: challengeBusy,
    showPassword: showPassword,
    togglePassword: onTogglePassword,
    key: key,
    controller: controller,
    placeholder: placeholder,
    label: label,
    obscure: obscure,
    textInputAction: textInputAction,
    autofillHints: autofillHints,
    onSubmitted: onSubmitted,
  );

  @override
  Widget build(BuildContext context) {
    final contrasting = CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).primaryContrastingColor,
      context,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: GinkgoSpacing.xs,
            bottom: GinkgoSpacing.md,
          ),
          child: Text(
            '统一身份认证',
            style: GinkgoTypography.subheadline.copyWith(
              fontWeight: FontWeight.w500,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ),
        ClipRSuperellipse(
          borderRadius: GinkgoRadii.borderRadiusDialog,
          child: ColoredBox(
            key: const Key('login-fields'),
            color: GinkgoColors.secondaryGroupedBackground.resolveFrom(context),
            child: Column(
              children: [
                LoginRouteSelector(
                  route: route,
                  onChanged: busy || challengeBusy ? null : onChangeRoute,
                ),
                Container(
                  height: GinkgoSpacing.hairline,
                  margin: GinkgoSpacing.edgeInsetsPage,
                  color: GinkgoSurfaceTokens.dividerColor(context),
                ),
                _field(
                  context,
                  key: const Key('login-account'),
                  controller: account,
                  placeholder: '学号',
                  label: '学号',
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                ),
                Container(
                  height: GinkgoSpacing.hairline,
                  margin: const EdgeInsets.only(
                    left: GinkgoSpacing.touchTarget,
                  ),
                  color: CupertinoColors.separator.resolveFrom(context),
                ),
                _field(
                  context,
                  key: const Key('login-password'),
                  controller: password,
                  placeholder: '密码',
                  label: '密码',
                  obscure: true,
                  textInputAction: needCaptcha
                      ? TextInputAction.next
                      : TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => onSubmit(),
                ),
                if (needCaptcha && challenge?.textSupported == true)
                  _field(
                    context,
                    key: const Key('login-captcha'),
                    controller: captcha,
                    placeholder: '验证码',
                    label: '验证码',
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onSubmit(),
                  ),
                if (needCaptcha)
                  LoginChallengeRow(
                    challenge: challenge,
                    busy: busy,
                    challengeBusy: challengeBusy,
                    onRefresh: onRefreshChallenge,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: GinkgoSpacing.base),
        LoginRememberRow(
          key: const Key('login-remember-row'),
          remember: remember,
          prefilledFromVault: prefilledFromVault,
          busy: busy,
          onChanged: onToggleRemember,
        ),
        if (error != null)
          LoginFeedback(key: const Key('login-error'), message: error!),
        LoginPreferencesSaveFailure(enabled: !busy && !challengeBusy),
        if (onRetryPreferences != null)
          LoginPreferencesRecovery(
            onRetry: busy || challengeBusy ? null : onRetryPreferences,
          ),
        const SizedBox(height: GinkgoSpacing.xl),
        CupertinoButton.filled(
          key: const Key('login-submit'),
          borderRadius: GinkgoRadii.borderRadiusDialog,
          padding: GinkgoSpacing.edgeInsetsCard,
          onPressed:
              busy ||
                  retryPauseActive ||
                  challengeBusy ||
                  (needCaptcha && challenge?.textSupported != true)
              ? null
              : onSubmit,
          child: busy
              ? Semantics(
                  key: const Key('login-busy-status'),
                  liveRegion: true,
                  label: '正在登录',
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(contrasting, BlendMode.srcIn),
                    child: const GinkgoActivity(size: 17),
                  ),
                )
              : Text(
                  '登录',
                  style: GinkgoTypography.headline.copyWith(
                    fontWeight: FontWeight.w600,
                    color: contrasting,
                  ),
                ),
        ),
        const SizedBox(height: GinkgoSpacing.md),
        Text(
          '密码仅发送至学校认证系统；勾选记住密码后才保存到本机安全存储。',
          textAlign: TextAlign.center,
          style: GinkgoTypography.footnote.copyWith(
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        const SizedBox(height: GinkgoSpacing.sm),
        const LoginNetworkNote(),
        CupertinoButton(
          onPressed: busy ? null : onDemo,
          minimumSize: const Size(48, 48),
          child: Text(
            '先看看离线演示',
            style: GinkgoTypography.footnote.copyWith(
              color: CupertinoTheme.of(context).primaryColor,
            ),
          ),
        ),
      ],
    );
  }
}
