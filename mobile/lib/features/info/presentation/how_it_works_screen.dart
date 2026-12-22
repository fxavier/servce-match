import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/how_it_works.dart';

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.info_howItWorksTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            l10n.info_howItWorksIntro,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.of(context).muted,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const HowItWorks(),
        ],
      ),
    );
  }
}
