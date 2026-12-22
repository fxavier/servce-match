import 'package:flutter/material.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../../../shared/widgets/status_badge.dart';

/// Avatar do prestador: a fotografia quando existe, senão as iniciais.
/// Nunca mostra o id; é decorativo (o nome vem ao lado).
class ProviderAvatar extends StatelessWidget {
  const ProviderAvatar({
    required this.name,
    this.imageUrl,
    this.large = false,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials =
        [
          for (final part in parts.take(2))
            if (part.isNotEmpty) part.substring(0, 1).toUpperCase(),
        ].join();
    final diameter = large ? AppSizes.iconLg * 2 : AppSizes.touchTarget;
    final url = imageUrl;

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: diameter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.toneBackground(AppTone.accent),
            border: Border.all(color: colors.toneBorder(AppTone.accent)),
          ),
          child: ClipOval(
            child: Stack(
              alignment: Alignment.center,
              fit: StackFit.expand,
              children: [
                Center(
                  child: Text(
                    initials,
                    style: (large ? text.titleLarge : text.titleMedium)
                        ?.copyWith(color: colors.toneText(AppTone.accent)),
                  ),
                ),
                if (url != null && url.isNotEmpty)
                  Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selos "Verificado" / "Premium" do prestador.
class ProviderBadges extends StatelessWidget {
  const ProviderBadges({
    required this.verified,
    required this.premium,
    super.key,
  });

  final bool verified;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!verified && !premium) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        if (verified)
          StatusBadge(label: l10n.search_verified, tone: AppTone.signal),
        if (premium)
          StatusBadge(label: l10n.search_premium, tone: AppTone.accent),
      ],
    );
  }
}

/// Cartão de resultado da pesquisa.
class ProviderCard extends StatelessWidget {
  const ProviderCard({required this.provider, required this.onTap, super.key});

  final ProviderSummary provider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final subtitle = provider.headline ?? provider.companyName;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProviderAvatar(
                name: provider.displayName,
                imageUrl: provider.avatarUrl,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.displayName,
                      style: text.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: text.bodySmall?.copyWith(color: colors.muted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (provider.ratingCount > 0)
            RatingStars(value: provider.ratingAvg, count: provider.ratingCount)
          else
            Text(
              l10n.search_noReviewsYet,
              style: text.bodySmall?.copyWith(color: colors.muted),
            ),
          if ((provider.verified ?? false) ||
              (provider.premiumBadge ?? false)) ...[
            const SizedBox(height: AppSpacing.md),
            ProviderBadges(
              verified: provider.verified ?? false,
              premium: provider.premiumBadge ?? false,
            ),
          ],
        ],
      ),
    );
  }
}
