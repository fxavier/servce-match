import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';

/// `.eyebrow` do web: Plex Mono, maiúsculas, tracking largo. [accent] usa
/// o tom `signal` (como os eyebrows de painel do web).
class EyebrowText extends StatelessWidget {
  const EyebrowText(this.text, {this.accent = false, super.key});

  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Text(
      text.toUpperCase(),
      style: AppTypography.eyebrow(
        accent ? colors.toneText(AppTone.signal) : colors.muted,
      ),
    );
  }
}
