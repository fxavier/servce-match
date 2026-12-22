import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/web_link.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/sign_in_gate.dart';

/// Separador "Conta": identidade, aparência (tema), subscrição (prestador)
/// e terminar sessão. Só leitura de dados locais — sem I/O próprio.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final user = switch (ref.watch(authControllerProvider)) {
      AuthStateAuthenticated(:final user) => user,
      _ => null,
    };
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (user == null)
            const SignInPrompt()
          else
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EyebrowText(
                    user.isProvider
                        ? l10n.accountRoleProvider
                        : l10n.accountRoleCustomer,
                    accent: true,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    user.displayName ?? user.email ?? '',
                    style: text.titleLarge,
                  ),
                  if (user.displayName != null && user.email != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(user.email!, style: text.bodySmall),
                  ],
                ],
              ),
            ),
          if (user?.isProvider ?? false) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              key: const Key('accountProviderProfileTile'),
              padding: EdgeInsets.zero,
              onTap: () => context.push(myProviderProfilePath),
              child: ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: Text(l10n.accountProviderProfile),
                subtitle: Text(l10n.accountProviderProfileHint),
                trailing: Icon(Icons.chevron_right_rounded, color: colors.muted),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              key: const Key('accountSubscriptionTile'),
              padding: EdgeInsets.zero,
              onTap: () => context.push(subscriptionPath),
              child: ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(l10n.accountSubscription),
                subtitle: Text(l10n.accountSubscriptionHint),
                trailing: Icon(Icons.chevron_right_rounded, color: colors.muted),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          EyebrowText(l10n.accountAppearance),
          const SizedBox(height: AppSpacing.md),
          SegmentedChoice<ThemeMode>(
            options: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
            selected: themeMode,
            optionKeyOf: (mode) => Key('theme_${mode.name}'),
            labelOf: (mode) => switch (mode) {
              ThemeMode.system => l10n.themeSystem,
              ThemeMode.light => l10n.themeLight,
              ThemeMode.dark => l10n.themeDark,
            },
            onChanged: (mode) => ref.read(themeModeProvider.notifier).set(mode),
          ),
          const SizedBox(height: AppSpacing.xl),
          EyebrowText(l10n.accountAbout),
          const SizedBox(height: AppSpacing.md),
          for (final (label, path) in [
            (l10n.info_howItWorksTitle, howItWorksPath),
            (l10n.info_pricingTitle, pricingPath),
            (l10n.info_faqTitle, faqPath),
          ])
            ListTile(
              key: Key('info_$path'),
              title: Text(label),
              trailing: Icon(Icons.chevron_right_rounded, color: colors.muted),
              onTap: () => context.push(path),
            ),
          // Texto legal e institucional: uma só fonte, o site.
          for (final (label, path) in [
            (l10n.info_aboutLink, '/sobre'),
            (l10n.info_contactLink, '/contactos'),
            (l10n.info_termsLink, '/termos'),
            (l10n.info_privacyLink, '/privacidade'),
          ])
            ListTile(
              key: Key('web_$path'),
              title: Text(label),
              trailing: Icon(Icons.open_in_new_rounded, color: colors.muted),
              onTap: () => openWebPage(ref, path),
            ),
          if (user != null) ...[
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              key: const Key('logoutButton'),
              label: l10n.authLogout,
              icon: Icons.logout_rounded,
              variant: AppButtonVariant.outline,
              expand: true,
              onPressed:
                  () => ref.read(authControllerProvider.notifier).logout(),
            ),
          ],
          if (kDebugMode) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Design system',
              variant: AppButtonVariant.ghost,
              expand: true,
              onPressed: () => context.push(designSystemRoutePath),
            ),
          ],
        ],
      ),
    );
  }
}
