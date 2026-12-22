import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/home/presentation/home_screen.dart';
import 'package:mobile/features/regions/data/regions_repository.dart';
import 'package:mobile/features/requests/data/request_repository.dart';
import 'package:mobile/features/requests/presentation/create_request_draft.dart';
import 'package:mobile/features/requests/presentation/create_request_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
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

class _SessionAuthRepository extends Mock implements AuthRepository {
  _SessionAuthRepository(Set<UserRole> roles) {
    when(restoreSession).thenAnswer(
      (_) async => AuthSession(
        user: AppUser(subject: 's', displayName: 'Ana Machava', roles: roles),
        accessToken: 't',
        accessTokenExpiry: DateTime.utc(2100),
        refreshToken: 'r',
        idToken: 'i',
      ),
    );
  }
}

class _FakeApi extends Mock implements ServiMatchApi {
  _FakeApi() {
    when(getMySubscription).thenAnswer(
      (_) async => Subscription(
        id: 's1',
        providerId: 'p1',
        planId: 'pl1',
        status: SubscriptionStatus.active,
        agreedPrice: const Money(amountCents: 150000, currency: 'MZN'),
        currentPeriodEnd: DateTime.utc(2026, 12, 25),
      ),
    );
  }
}

/// Sessão de cliente/prestador + API falsa + rede ligada.
List<Override> signedIn(Set<UserRole> roles) => [
  authRepositoryProvider.overrideWithValue(_SessionAuthRepository(roles)),
  serviMatchApiProvider.overrideWithValue(_FakeApi()),
  isOnlineProvider.overrideWithValue(true),
];

const _category = Category(
  id: 'c1',
  slug: 'canalizacao',
  name: 'Canalização',
  active: true,
);
const _district = District(code: 'MOZ.011.001', name: 'KaMpfumo');
const _province = Province(
  code: 'MZ-MPM',
  name: 'Cidade de Maputo',
  districts: [_district],
);

class _SeededDraft extends CreateRequestDraftController {
  _SeededDraft(this.seed);
  final CreateRequestDraft seed;
  @override
  CreateRequestDraft build() => seed;
}

/// Assistente "Publicar um pedido" num passo, com dados de exemplo.
List<Override> wizardAt(int step) => [
  ...signedIn({UserRole.customer}),
  categoriesProvider.overrideWith((ref) async => const [_category]),
  regionsProvider.overrideWith((ref) async => const [_province]),
  createRequestDraftProvider.overrideWith(
    () => _SeededDraft(
      CreateRequestDraft(
        step: step,
        category: step == 0 ? null : _category,
        urgency: UrgencyLevel.high,
        title: 'Fuga de água na cozinha',
        description: 'A torneira pinga desde ontem e o chão está molhado.',
        province: _province,
        district: _district,
        city: 'Maputo',
        line1: 'Av. Julius Nyerere, Sommerschield',
      ),
    ),
  ),
];

/// Goldens dos ecrãs principais na matriz completa (claro/escuro ×
/// 360×640/412×915 × texto 1x/2x).
void main() {
  goldenMatrix('screen_splash', () => const BrandSplash(), scrollable: false);

  goldenMatrix(
    'screen_update_required',
    () => const VersionGate(child: SizedBox.shrink()),
    scrollable: false,
    overrides: [
      versionStatusProvider.overrideWith(
        (ref) async => const VersionStatus(
          status: AppUpdateState.updateRequired,
          storeUrl:
              'https://play.google.com/store/apps/details?id=pt.servimatch',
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

  goldenMatrix(
    'screen_home_customer',
    () => const HomeScreen(),
    scrollable: false,
    overrides: signedIn({UserRole.customer}),
  );

  goldenMatrix(
    'screen_home_provider',
    () => const HomeScreen(),
    scrollable: false,
    overrides: signedIn({UserRole.provider}),
  );

  for (final (step, name) in [(0, 'category'), (2, 'address'), (3, 'review')]) {
    goldenMatrix(
      'screen_request_wizard_$name',
      () => const CreateRequestScreen(),
      scrollable: false,
      overrides: wizardAt(step),
    );
  }
}
