import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/app_user.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../subscription/data/subscription_repository.dart';
import 'guest_home.dart';

/// Separador inicial, adaptado ao *role* (ADR-0008): o visitante vê a
/// apresentação ([GuestHome]); o Cliente publica
/// pedidos (CTA fixo ao alcance do polegar); o Prestador vê o estado da
/// subscrição. A lista "Pedidos ativos" do web espera por
/// `listMyRequests` no cliente gerado (lacuna no relatório).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = switch (ref.watch(authControllerProvider)) {
      AuthStateAuthenticated(:final user) => user,
      _ => null,
    };
    if (user == null) return const GuestHome();
    return user.isProvider && !user.isCustomer
        ? _ProviderHome(user: user)
        : _CustomerHome(user: user);
  }
}

/// Primeiro nome, como a saudação do web ("Olá, Ana").
String _firstName(AppUser? user) =>
    (user?.displayName ?? user?.email ?? '').split(' ').first;

class _CustomerHome extends StatelessWidget {
  const _CustomerHome({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: ListView(
                // Espaço para o FAB não tapar o último cartão.
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xxxl * 2,
                ),
                children: [
                  EyebrowText(l10n.homeCustomerEyebrow, accent: true),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.homeCustomerGreeting(_firstName(user)),
                    style: text.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.toneBackground(AppTone.accent),
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Icon(
                              Icons.handyman_outlined,
                              color: colors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(l10n.homeCustomerIntroTitle, style: text.titleLarge),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.homeCustomerIntroMessage,
                          style: text.bodyMedium?.copyWith(color: colors.muted),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          key: const Key('searchProvidersButton'),
                          variant: AppButtonVariant.outline,
                          icon: Icons.search_rounded,
                          label: l10n.homeSearchProvidersCta,
                          onPressed: () => context.push(searchRoutePath),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // CTA principal ao alcance do polegar, com o gradiente do web.
      floatingActionButton: AppButton(
        key: const Key('createRequestButton'),
        icon: Icons.add_rounded,
        label: l10n.homeCreateRequestCta,
        onPressed: () => context.push(newRequestPath()),
      ),
    );
  }
}

/// A Home do prestador lê a subscrição pela camada de dados (uma feature
/// não importa `presentation` de outra).
final _homeSubscriptionProvider = FutureProvider.autoDispose<Subscription?>(
  (ref) => ref.watch(subscriptionRepositoryProvider).getMine(),
);

class _ProviderHome extends ConsumerWidget {
  const _ProviderHome({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final subscription = ref.watch(_homeSubscriptionProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(_homeSubscriptionProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  children: [
                    EyebrowText(l10n.homeProviderEyebrow, accent: true),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.homeCustomerGreeting(_firstName(user)),
                      style: text.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppCard(
                      key: const Key('subscriptionButton'),
                      onTap: () => context.push(subscriptionPath),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.homeProviderSubscriptionLabel,
                                  style: text.bodySmall,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                switch (subscription) {
                                  AsyncData(:final value) when value == null =>
                                    StatusBadge(label: l10n.subscriptionNoneTitle),
                                  AsyncData(:final value?) => Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      StatusBadge.subscription(l10n, value.status),
                                      if (value.currentPeriodEnd != null) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        Text(
                                          l10n.homeProviderPeriodEnd(
                                            formatDateTime(value.currentPeriodEnd!),
                                          ),
                                          style: text.bodySmall,
                                        ),
                                      ],
                                    ],
                                  ),
                                  AsyncError() => StatusBadge(
                                    label: l10n.commonGenericErrorTitle,
                                    tone: AppTone.warning,
                                  ),
                                  _ => const SizedBox(
                                    width: AppSpacing.xxxl * 2,
                                    child: LinearProgressIndicator(),
                                  ),
                                },
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: colors.muted),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    InlineNotice(
                      tone: AppTone.signal,
                      icon: Icons.inbox_outlined,
                      title: l10n.homeProviderComingSoonTitle,
                      message: l10n.homeProviderComingSoonMessage,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
