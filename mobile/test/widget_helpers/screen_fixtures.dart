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
import 'package:mobile/features/info/presentation/faq_screen.dart';
import 'package:mobile/features/info/presentation/how_it_works_screen.dart';
import 'package:mobile/features/info/presentation/pricing_screen.dart';
import 'package:mobile/features/proposals/presentation/proposals_screen.dart';
import 'package:mobile/features/regions/data/regions_repository.dart';
import 'package:mobile/features/requests/data/request_repository.dart';
import 'package:mobile/features/requests/presentation/create_request_draft.dart';
import 'package:mobile/features/requests/presentation/create_request_screen.dart';
import 'package:mobile/features/subscription/presentation/checkout_controller.dart';
import 'package:mobile/features/subscription/presentation/subscription_providers.dart';
import 'package:mobile/features/subscription/presentation/subscription_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mobile/core/config/version_gate.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/authentication/presentation/login_screen.dart';
import 'package:mobile/features/authentication/presentation/register_screen.dart';
import 'package:mobile/shared/widgets/brand_splash.dart';

import 'package:mobile/core/theme/theme_mode_controller.dart';
import 'package:mobile/features/account/presentation/account_screen.dart';
import 'package:mocktail/mocktail.dart';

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
    when(listCategories).thenAnswer((_) async => const [_category]);
    when(
      () => searchProviders(
        categoryId: any(named: 'categoryId'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).thenAnswer(
      (_) async => const ProviderSummaryPage(
        items: [
          ProviderSummary(
            id: 'v1',
            displayName: 'Canalizações Matola',
            ratingAvg: 4.7,
            ratingCount: 38,
            verified: true,
          ),
        ],
        page: PageMeta(),
      ),
    );
    when(listSubscriptionPlans).thenAnswer(
      (_) async => const [
        SubscriptionPlan(
          id: 'pl1',
          code: 'starter',
          name: 'Starter',
          price: Money(amountCents: 150000, currency: 'MZN'),
          interval: PlanInterval.monthly,
          maxCategories: 3,
          maxAreas: 2,
          active: true,
        ),
      ],
    );
    when(() => getRequest(any())).thenAnswer(
      (_) async => ServiceRequest(
        id: 'r1',
        customerId: 'c1',
        title: 'Fuga de água na cozinha',
        description: 'A torneira pinga desde ontem.',
        category: _category,
        address: const Address(line1: 'Av. Julius Nyerere', city: 'Maputo'),
        status: RequestStatus.inNegotiation,
        proposalCount: 2,
        createdAt: DateTime.utc(2026, 12, 20),
      ),
    );
    when(
      () => listRequestProposals('r1', cursor: any(named: 'cursor')),
    ).thenAnswer(
      (_) async => ProposalPage(
        items: [
          Proposal(
            id: 'p1',
            requestId: 'r1',
            providerId: 'v1',
            providerSummary: const ProviderSummary(
              id: 'v1',
              displayName: 'Canalizações Matola',
              ratingAvg: 4.7,
              ratingCount: 38,
              verified: true,
              premiumBadge: true,
            ),
            price: const Money(amountCents: 120000, currency: 'MZN'),
            description: 'Substituo a torneira e o vedante no mesmo dia.',
            leadTimeDays: 1,
            status: ProposalStatus.sent,
            createdAt: DateTime.utc(2026, 12, 21, 9),
          ),
          Proposal(
            id: 'p2',
            requestId: 'r1',
            providerId: 'v2',
            providerSummary: const ProviderSummary(
              id: 'v2',
              displayName: 'João Sitoe',
              ratingAvg: 4.1,
              ratingCount: 7,
            ),
            price: const Money(amountCents: 1234550, currency: 'MZN'),
            leadTimeDays: 3,
            status: ProposalStatus.expired,
            createdAt: DateTime.utc(2026, 12, 21, 14),
          ),
        ],
        page: const PageMeta(),
      ),
    );
    when(
      () => listRequestProposals('empty', cursor: any(named: 'cursor')),
    ).thenAnswer((_) async => const ProposalPage(items: [], page: PageMeta()));
  }
}

/// Sessão de cliente/prestador + API falsa + rede ligada.
List<Override> signedIn(Set<UserRole> roles) => [
  authRepositoryProvider.overrideWithValue(_SessionAuthRepository(roles)),
  serviMatchApiProvider.overrideWithValue(_FakeApi()),
  isOnlineProvider.overrideWithValue(true),
];

/// Visitante: sem sessão, com a API pública falsa.
final _guest = [
  authRepositoryProvider.overrideWithValue(_NoSessionAuthRepository()),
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

/// Preferência de tema sem SharedPreferences (o ecrã de conta só a lê).
class _SystemTheme extends ThemeModeController {
  @override
  ThemeMode build() => ThemeMode.system;
}

/// Um ecrã principal com os *overrides* que o põem num estado realista.
/// Partilhado pelos goldens (`test_goldens/`) e pelos testes de
/// acessibilidade.
class ScreenCase {
  const ScreenCase(this.name, this.build, {this.overrides = const []});
  final String name;
  final Widget Function() build;
  final List<Override> overrides;
}

final List<ScreenCase> mainScreens = [
  ScreenCase('screen_splash', () => const BrandSplash()),

  ScreenCase(
    'screen_update_required',
    () => const VersionGate(child: SizedBox.shrink()),
    overrides: [
      versionStatusProvider.overrideWith(
        (ref) async => const VersionStatus(
          status: AppUpdateState.updateRequired,
          storeUrl:
              'https://play.google.com/store/apps/details?id=pt.servimatch',
        ),
      ),
    ],
  ),

  ScreenCase(
    'screen_login',
    () => const LoginScreen(),
    overrides: [
      authRepositoryProvider.overrideWithValue(_NoSessionAuthRepository()),
    ],
  ),

  ScreenCase(
    'screen_register',
    () => const RegisterScreen(),
    overrides: _guest,
  ),

  ScreenCase('screen_home_guest', () => const HomeScreen(), overrides: _guest),
  ScreenCase(
    'screen_how_it_works',
    () => const HowItWorksScreen(),
    overrides: _guest,
  ),
  ScreenCase('screen_pricing', () => const PricingScreen(), overrides: _guest),
  ScreenCase('screen_faq', () => const FaqScreen(), overrides: _guest),

  ScreenCase(
    'screen_home_customer',
    () => const HomeScreen(),
    overrides: signedIn({UserRole.customer}),
  ),

  ScreenCase(
    'screen_home_provider',
    () => const HomeScreen(),
    overrides: signedIn({UserRole.provider}),
  ),

  for (final (step, name) in [(0, 'category'), (2, 'address'), (3, 'review')])
    ScreenCase(
      'screen_request_wizard_$name',
      () => const CreateRequestScreen(),
      overrides: wizardAt(step),
    ),

  ScreenCase(
    'screen_proposals',
    () => const ProposalsScreen(requestId: 'r1'),
    overrides: signedIn({UserRole.customer}),
  ),

  ScreenCase(
    'screen_proposals_empty',
    () => const ProposalsScreen(requestId: 'empty'),
    overrides: signedIn({UserRole.customer}),
  ),

  ScreenCase(
    'screen_subscription',
    () => const SubscriptionScreen(),
    overrides: [
      ...signedIn({UserRole.provider}),
      checkoutClockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 22)),
      mySubscriptionProvider.overrideWith(
        (ref) async => Subscription(
          id: 's1',
          providerId: 'p1',
          planId: 'pl1',
          status: SubscriptionStatus.pastDue,
          agreedPrice: const Money(amountCents: 150000, currency: 'MZN'),
          currentPeriodEnd: DateTime.utc(2026, 12, 20),
          graceEndsAt: DateTime.utc(2026, 12, 27, 10),
          payer: const MaskedPayer(
            maskedMsisdn: '+258 84 ••• ••12',
            wallet: PaymentWallet.mpesa,
          ),
        ),
      ),
    ],
  ),

  ScreenCase(
    'screen_subscription_none',
    () => const SubscriptionScreen(),
    overrides: [
      ...signedIn({UserRole.provider}),
      mySubscriptionProvider.overrideWith((ref) async => null),
    ],
  ),
  ScreenCase(
    'screen_account',
    () => const AccountScreen(),
    overrides: [
      ...signedIn({UserRole.provider}),
      themeModeProvider.overrideWith(_SystemTheme.new),
    ],
  ),
];
