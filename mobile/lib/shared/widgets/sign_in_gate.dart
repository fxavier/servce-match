import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/route_paths.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/auth/models/auth_state.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_button.dart';
import 'empty_state.dart';

/// Separador privado: sem sessão mostra o convite para entrar e **não**
/// constrói [child] (nenhum pedido autenticado sai).
class SignInGate extends ConsumerWidget {
  const SignInGate({required this.title, required this.child, super.key});

  final String Function(AppLocalizations l10n) title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(
      authControllerProvider.select((s) => s is AuthStateAuthenticated),
    );
    if (signedIn) return child;
    return Scaffold(
      appBar: AppBar(title: Text(title(AppLocalizations.of(context)))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: const [SignInPrompt()],
      ),
    );
  }
}

/// Convite para entrar (o registo está no ecrã de login).
class SignInPrompt extends StatelessWidget {
  const SignInPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.lock_open_rounded,
      title: l10n.signInGateTitle,
      description: l10n.signInGateMessage,
      action: AppButton(
        key: const Key('signInPromptButton'),
        label: l10n.authLoginButton,
        icon: Icons.login_rounded,
        onPressed: () => context.push(loginPath),
      ),
    );
  }
}
