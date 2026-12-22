import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Esqueleto com a forma dos cartões (`Skeleton.tsx`), nunca um spinner
/// centrado. Pulsa devagar; fica estático com `disableAnimations`. Para
/// leitores de ecrã é um único "A carregar...".
class SkeletonList extends StatefulWidget {
  const SkeletonList({this.count = 3, super.key});

  final int count;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.pulse,
    lowerBound: 0.5,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surface2,
          borderRadius: AppRadii.smAll,
        ),
      ),
    );

    return Semantics(
      label: AppLocalizations.of(context).commonLoading,
      excludeSemantics: true,
      child: FadeTransition(
        opacity: _pulse,
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: widget.count,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadii.lgAll,
              border: Border.all(color: colors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.card),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(0.75, AppSpacing.lg),
                  const SizedBox(height: AppSpacing.md),
                  bar(1, AppSpacing.md),
                  const SizedBox(height: AppSpacing.sm),
                  bar(0.6, AppSpacing.md),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
