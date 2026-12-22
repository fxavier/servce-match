import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/brand_splash.dart';
import '../../../shared/widgets/inline_notice.dart';

/// Início de sessão via RFC 8252: `AuthController.login()` delega no
/// *system browser* (ASWebAuthenticationSession/Custom Tabs) através do
/// `flutter_appauth` — nunca um `WebView` embebido (ADR-0009). O CTA fica
/// em baixo, ao alcance do polegar.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isLoggingIn = false;

  Future<void> _login() async {
    setState(() => _isLoggingIn = true);
    await ref.read(authControllerProvider.notifier).login();
    if (mounted) setState(() => _isLoggingIn = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final reason = switch (ref.watch(authControllerProvider)) {
      AuthStateUnauthenticated(:final reason) => reason,
      _ => null,
    };

    final statusMessage = switch (reason) {
      AuthUnauthenticatedReason.cancelledByUser => l10n.authCancelled,
      AuthUnauthenticatedReason.sessionExpired => l10n.authSessionExpired,
      AuthUnauthenticatedReason.error => l10n.commonGenericErrorMessage,
      _ => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xxxl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandWordmark(),
                    const SizedBox(height: AppSpacing.xxxl),
                    Text(l10n.authLoginTitle, style: text.headlineMedium),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.authLoginSubtitle,
                      style: text.bodyLarge?.copyWith(color: colors.muted),
                    ),
                    if (statusMessage != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      InlineNotice(message: statusMessage),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: AppButton(
                key: const Key('loginButton'),
                label: l10n.authLoginButton,
                icon: Icons.login_rounded,
                loading: _isLoggingIn,
                expand: true,
                onPressed: _login,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
