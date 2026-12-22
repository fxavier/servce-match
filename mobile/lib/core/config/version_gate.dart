import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/brand_splash.dart';
import '../network/generated/models/models.dart';
import '../theme/app_tokens.dart';
import 'version_status_repository.dart';

final versionStatusProvider = FutureProvider<VersionStatus>(
  (ref) => ref.watch(versionStatusRepositoryProvider).check(),
);

/// O aviso de `UPDATE_RECOMMENDED` foi dispensado nesta sessão.
final _recommendedDismissedProvider = StateProvider<bool>((ref) => false);

/// Envolve a app: bloqueia com um ecrã sem saída (só o link para a loja)
/// quando o servidor devolve `UPDATE_REQUIRED` (ADR-0008, §11.4);
/// `UPDATE_RECOMMENDED` mostra um aviso dispensável no topo; `OK` (ou falha
/// ao verificar) deixa passar.
class VersionGate extends ConsumerWidget {
  const VersionGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionStatus = ref.watch(versionStatusProvider);
    return versionStatus.when(
      data: (status) => switch (status.status) {
        AppUpdateState.updateRequired => _UpdateRequiredScreen(status: status),
        AppUpdateState.updateRecommended
            when !ref.watch(_recommendedDismissedProvider) =>
          Column(
            children: [
              _UpdateRecommendedBanner(status: status),
              Expanded(child: child),
            ],
          ),
        _ => child,
      },
      loading: () => const BrandSplash(),
      // Falha ao consultar o endpoint não pode bloquear a app (ver
      // VersionStatusRepository.check, que já intercepta a maioria dos
      // casos) — mas se mesmo assim chegar aqui, falha aberto.
      error: (_, _) => child,
    );
  }
}

Future<void> _openStore(VersionStatus status) async {
  final url = status.storeUrl;
  if (url == null) return;
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

class _UpdateRecommendedBanner extends ConsumerWidget {
  const _UpdateRecommendedBanner({required this.status});

  final VersionStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Material(
      key: const Key('updateRecommendedBanner'),
      color: colors.toneBackground(AppTone.signal),
      shape: Border(
        bottom: BorderSide(color: colors.toneBorder(AppTone.signal)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                status.message ?? l10n.versionUpdateRecommendedMessage,
                style: text.labelMedium,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    key: const Key('updateLaterButton'),
                    onPressed: () => ref
                        .read(_recommendedDismissedProvider.notifier)
                        .state = true,
                    child: Text(l10n.versionUpdateLater),
                  ),
                  if (status.storeUrl != null)
                    TextButton(
                      onPressed: () => _openStore(status),
                      child: Text(l10n.versionUpdateShort),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateRequiredScreen extends StatelessWidget {
  const _UpdateRequiredScreen({required this.status});

  final VersionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.toneBackground(AppTone.accent),
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Icon(
                            Icons.system_update_rounded,
                            size: AppSizes.iconLg,
                            color: colors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        l10n.versionUpdateRequiredTitle,
                        style: text.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        status.message ?? l10n.versionUpdateRequiredMessage,
                        style: text.bodyMedium?.copyWith(color: colors.muted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (status.storeUrl != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppButton(
                  key: const Key('updateNowButton'),
                  label: l10n.versionUpdateButton,
                  icon: Icons.open_in_new_rounded,
                  expand: true,
                  onPressed: () => _openStore(status),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
