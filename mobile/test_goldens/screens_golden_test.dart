import 'package:flutter/material.dart';
import 'package:mobile/core/config/version_gate.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/shared/widgets/brand_splash.dart';

import 'golden_harness.dart';

/// Goldens dos ecrãs principais na matriz completa (claro/escuro ×
/// 360×640/412×915 × texto 1x/2x).
void main() {
  goldenMatrix(
    'screen_splash',
    () => const BrandSplash(),
    scrollable: false,
  );

  goldenMatrix(
    'screen_update_required',
    () => const VersionGate(child: SizedBox.shrink()),
    scrollable: false,
    overrides: [
      versionStatusProvider.overrideWith(
        (ref) async => const VersionStatus(
          status: AppUpdateState.updateRequired,
          storeUrl: 'https://play.google.com/store/apps/details?id=pt.servimatch',
        ),
      ),
    ],
  );
}
