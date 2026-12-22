import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/auth_exceptions.dart';
import '../../../core/auth/models/user_role.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/web_link.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/segmented_choice.dart';
import 'password_field.dart';

/// Carateres que o Keycloak recusa em nomes (igual ao BFF).
final _namePattern = RegExp(
  r'''^[^<>&"$%!#?§;*~/\\|^=\[\]{}()\x00-\x1f\x7f]{1,255}$''',
);

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// A mesma política do realm e do BFF (`web/bff/src/passwordPolicy.ts`), para
/// avisar antes de enviar. Quem decide é o servidor.
final _passwordPattern = RegExp(
  r'^(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[^\p{L}\p{Nd}]).{10,}$',
  dotAll: true,
  unicode: true,
);

/// Criar conta sem sair da app (ADR-0021): o BFF cria-a no Keycloak e a
/// sessão começa logo, com a password escrita uma só vez. A password vive só
/// no campo deste ecrã e nos dois pedidos encadeados.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.customer;
  bool _submitting = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .register(
            name: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
            role: _role,
          );
      // Deixa o gestor de passwords do sistema oferecer-se para guardar.
      TextInput.finishAutofillContext();
      if (mounted) _close();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Volta ao login, que segue para onde o utilizador estava.
  void _close() => context.canPop() ? context.pop() : context.go(homePath);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final error = _error;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(key: const Key('registerBack'), onPressed: _close),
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
                Text(l10n.registerTitle, style: text.headlineMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.registerSubtitle,
                  style: text.bodyLarge?.copyWith(color: colors.muted),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.registerRoleLabel, style: text.labelMedium),
                const SizedBox(height: AppSpacing.sm),
                SegmentedChoice<UserRole>(
                  options: const [UserRole.customer, UserRole.provider],
                  selected: _role,
                  labelOf:
                      (role) =>
                          role == UserRole.provider
                              ? l10n.registerRoleProvider
                              : l10n.registerRoleCustomer,
                  optionKeyOf: (role) => Key('registerRole_${role.name}'),
                  onChanged:
                      _submitting
                          ? null
                          : (role) => setState(() => _role = role),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _role == UserRole.provider
                      ? l10n.registerRoleProviderHelp
                      : l10n.registerRoleCustomerHelp,
                  style: text.bodySmall?.copyWith(color: colors.muted),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  fieldKey: const Key('registerName'),
                  label: l10n.registerName,
                  controller: _name,
                  required: true,
                  enabled: !_submitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator:
                      (value) =>
                          _namePattern.hasMatch((value ?? '').trim())
                              ? null
                              : l10n.registerNameError,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  fieldKey: const Key('registerEmail'),
                  label: l10n.registerEmail,
                  controller: _email,
                  required: true,
                  enabled: !_submitting,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.newUsername,
                    AutofillHints.email,
                  ],
                  validator:
                      (value) =>
                          _emailPattern.hasMatch((value ?? '').trim())
                              ? null
                              : l10n.registerEmailError,
                ),
                const SizedBox(height: AppSpacing.lg),
                PasswordField(
                  fieldKey: const Key('registerPassword'),
                  controller: _password,
                  autofillHint: AutofillHints.newPassword,
                  helper: l10n.registerPasswordHelp,
                  enabled: !_submitting,
                  onSubmitted: _submit,
                  validator:
                      (value) =>
                          _passwordPattern.hasMatch(value ?? '')
                              ? null
                              : l10n.registerPasswordHelp,
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _notice(l10n, error),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  key: const Key('registerSubmit'),
                  label: l10n.authRegisterButton,
                  loading: _submitting,
                  expand: true,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(AppLocalizations l10n, Object error) {
    if (error is RegisterSignInException) {
      return InlineNotice(
        message: l10n.registerSignInFailed,
        child: AppButton(
          key: const Key('registerGoToLogin'),
          label: l10n.registerGoToLogin,
          variant: AppButtonVariant.ghost,
          onPressed:
              () => context.canPop() ? context.pop() : context.go(loginPath),
        ),
      );
    }
    final problem = mapProblem(error);
    return switch (problem.type?.split('/').last) {
      'native-auth-disabled' => InlineNotice(
        message: l10n.registerUnavailable,
        child: AppButton(
          key: const Key('registerOpenWeb'),
          label: l10n.registerOpenWeb,
          variant: AppButtonVariant.ghost,
          onPressed: () => openWebPage(ref, '/registar'),
        ),
      ),
      // O servidor explica a regra que falhou, em português e sem PII.
      'weak-password' => InlineNotice(
        message: problem.detail ?? l10n.registerPasswordHelp,
      ),
      _ => InlineNotice(message: problemMessage(l10n, problem)),
    };
  }
}
