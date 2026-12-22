import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/web_link.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/brand_splash.dart';
import '../../../shared/widgets/inline_notice.dart';
import 'password_field.dart';

/// Entrar com email e password num formulário da app, através do BFF
/// (ADR-0021). O *system browser* (RFC 8252, ADR-0009) fica como recurso para
/// quando o servidor desliga o login nativo — nunca um `WebView` embebido.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.returnTo, super.key});

  /// Destino depois de entrar quando não há ecrã por baixo (rota privada
  /// aberta sem sessão).
  final String? returnTo;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  Object? _error;

  /// Um cancelamento/erro de uma visita anterior a este ecrã já não interessa.
  bool _triedBrowser = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_submitting || !_form.currentState!.validate()) return;
    await _run(() async {
      await ref
          .read(authControllerProvider.notifier)
          .loginWithPassword(
            email: _email.text.trim(),
            password: _password.text,
          );
      // Deixa o gestor de passwords do sistema oferecer-se para guardar.
      TextInput.finishAutofillContext();
    });
  }

  Future<void> _loginInBrowser() async {
    if (_submitting) return;
    await _run(() async {
      await ref.read(authControllerProvider.notifier).login();
      _triedBrowser = true;
    });
  }

  Future<void> _run(Future<void> Function() signIn) async {
    setState(() {
      _submitting = true;
      _triedBrowser = false;
      _error = null;
    });
    try {
      await signIn();
    } catch (error) {
      _error = error;
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    _leaveIfSignedIn();
  }

  Future<void> _register() async {
    await context.push(registerPath);
    if (mounted) _leaveIfSignedIn();
  }

  void _leaveIfSignedIn() {
    // Aberto por cima de outro ecrã (ex. publicar um pedido): volta a ele.
    // Sem nada por baixo, segue para o destino.
    if (ref.read(authControllerProvider) is AuthStateAuthenticated) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        GoRouter.maybeOf(context)?.go(widget.returnTo ?? homePath);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final notice = _notice(l10n);

    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(
          key: const Key('loginClose'),
          onPressed:
              () => context.canPop() ? context.pop() : context.go(homePath),
        ),
      ),
      body: SafeArea(
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BrandWordmark(),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.authLoginTitle, style: text.headlineMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.authLoginSubtitle,
                  style: text.bodyLarge?.copyWith(color: colors.muted),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppTextField(
                  fieldKey: const Key('loginEmail'),
                  label: l10n.registerEmail,
                  controller: _email,
                  required: true,
                  enabled: !_submitting,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  validator:
                      (value) =>
                          (value ?? '').trim().isEmpty
                              ? l10n.loginEmailError
                              : null,
                ),
                const SizedBox(height: AppSpacing.lg),
                PasswordField(
                  fieldKey: const Key('loginPassword'),
                  controller: _password,
                  autofillHint: AutofillHints.password,
                  enabled: !_submitting,
                  onSubmitted: _login,
                  validator:
                      (value) =>
                          (value ?? '').isEmpty
                              ? l10n.loginPasswordError
                              : null,
                ),
                if (notice != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  notice,
                ],
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  key: const Key('loginButton'),
                  label: l10n.authLoginButton,
                  loading: _submitting,
                  expand: true,
                  onPressed: _login,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  key: const Key('registerButton'),
                  label: l10n.authRegisterButton,
                  variant: AppButtonVariant.ghost,
                  expand: true,
                  onPressed: _submitting ? null : _register,
                ),
                // ponytail: sem recuperação de password (não há envio de
                // email); quando houver, este botão passa a abri-la.
                AppButton(
                  key: const Key('loginForgot'),
                  label: l10n.loginForgot,
                  variant: AppButtonVariant.ghost,
                  expand: true,
                  onPressed: () => openWebPage(ref, '/contactos'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget? _notice(AppLocalizations l10n) {
    final error = _error;
    if (error != null) {
      final problem = mapProblem(error);
      return switch (problem.type?.split('/').last) {
        'native-auth-disabled' => InlineNotice(
          message: l10n.loginUnavailable,
          child: AppButton(
            key: const Key('loginInBrowser'),
            label: l10n.loginInBrowser,
            variant: AppButtonVariant.ghost,
            onPressed: _loginInBrowser,
          ),
        ),
        'account-not-allowed' => InlineNotice(message: l10n.loginNotAllowed),
        // A mesma mensagem para email inexistente e password errada.
        _ when problem.kind == ProblemKind.unauthorized => InlineNotice(
          message: l10n.loginInvalid,
        ),
        _ => InlineNotice(message: problemMessage(l10n, problem)),
      };
    }
    final reason = switch (ref.watch(authControllerProvider)) {
      AuthStateUnauthenticated(:final reason)
          when _triedBrowser ||
              reason == AuthUnauthenticatedReason.sessionExpired =>
        reason,
      _ => null,
    };
    final message = switch (reason) {
      AuthUnauthenticatedReason.cancelledByUser => l10n.authCancelled,
      AuthUnauthenticatedReason.sessionExpired => l10n.authSessionExpired,
      AuthUnauthenticatedReason.error => l10n.commonGenericErrorMessage,
      _ => null,
    };
    return message == null ? null : InlineNotice(message: message);
  }
}
