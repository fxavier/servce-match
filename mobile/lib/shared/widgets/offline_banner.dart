import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../connectivity/connectivity_provider.dart';

/// Faixa persistente quando o dispositivo está sem ligação. Colocar no
/// topo de qualquer ecrã com I/O. Tom `warning` (laranja), como o resto da
/// semântica de erro do produto; anunciada aos leitores de ecrã quando
/// aparece.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    final colors = AppColors.of(context);

    return AnimatedSize(
      duration: AppMotion.of(context, AppMotion.transition),
      curve: AppMotion.easeOut,
      child: isOnline
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Material(
                color: colors.toneBackground(AppTone.warning),
                shape: Border(
                  bottom: BorderSide(color: colors.toneBorder(AppTone.warning)),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.wifi_off_rounded,
                          size: AppSizes.iconSm,
                          color: colors.toneBase(AppTone.warning),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context).commonOfflineTitle,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
