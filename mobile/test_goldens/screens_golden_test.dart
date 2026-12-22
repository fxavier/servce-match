import 'package:flutter/material.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/config/version_gate.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/authentication/presentation/login_screen.dart';
import 'package:mobile/shared/widgets/brand_splash.dart';

import 'package:mocktail/mocktail.dart';

import 'golden_harness.dart';

class _NoSessionAuthRepository extends Mock implements AuthRepository {
  _NoSessionAuthRepository() {
    when(restoreSession).thenAnswer((_) async => null);
  }
}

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

  goldenMatrix(
    'screen_login',
    () => const LoginScreen(),
    scrollable: false,
    overrides: [
      authRepositoryProvider.overrideWithValue(_NoSessionAuthRepository()),
    ],
  );
}
