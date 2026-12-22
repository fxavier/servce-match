import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/route_paths.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/provider_work/presentation/provider_work_paths.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class MockServiMatchApi extends Mock implements ServiMatchApi {}

class FakeCreateProposal extends Fake implements CreateProposal {}

const subscriptionRequired = ServerProblemException(
  ProblemDetails(
    type: 'https://errors.servimatch.pt/subscription-required',
    title: 'Subscrição necessária',
    status: 403,
  ),
  statusCode: 403,
);

const notApproved = ServerProblemException(
  ProblemDetails(
    type: 'https://errors.servimatch.pt/provider-not-approved',
    title: 'Perfil por aprovar',
    status: 403,
  ),
  statusCode: 403,
);

ServerProblemException serverProblem(int status, {String? detail}) =>
    ServerProblemException(
      ProblemDetails(
        type: 'https://errors.servimatch.pt/validation',
        title: 'Erro',
        status: status,
        detail: detail,
      ),
      statusCode: status,
    );

const requestCategory = Category(
  id: 'cat-1',
  slug: 'canalizacao',
  name: 'Canalização',
  active: true,
);

ServiceRequest request(
  String id, {
  String title = 'Fuga de água na cozinha',
  UrgencyLevel urgency = UrgencyLevel.high,
  Address? address,
  String? description = 'A torneira não fecha e há água no chão.',
  List<ImageRef> images = const [],
  int? proposalCount = 2,
  RequestStatus status = RequestStatus.published,
}) => ServiceRequest(
  id: id,
  customerId: 'cust-1',
  category: requestCategory,
  title: title,
  description: description,
  address:
      address ??
      const Address(
        // Mesmo que o servidor trouxesse mais, a app só mostra a zona.
        line1: 'Rua Secreta 12',
        regionCode: 'MOZ.011.001',
        provinceCode: 'MZ-L',
        city: 'Maputo',
      ),
  urgency: urgency,
  status: status,
  images: images,
  proposalCount: proposalCount,
  createdAt: DateTime.utc(2026, 3, 1, 8),
  publishedAt: DateTime.utc(2026, 3, 1, 10),
);

Proposal proposal(
  String id, {
  String requestId = '9f1c2d3e-0000-4000-8000-00000000abcd',
  int cents = 120050,
  ProposalStatus status = ProposalStatus.sent,
}) => Proposal(
  id: id,
  requestId: requestId,
  providerId: 'prov-1',
  price: Money(amountCents: cents, currency: 'MZN'),
  description: 'Troca da torneira e vedação.',
  leadTimeDays: 2,
  status: status,
  createdAt: DateTime.utc(2026, 3, 2, 9),
);

/// API falsa com as regiões já respondidas (o distrito resolve-se por aí).
MockServiMatchApi fakeApi() {
  final api = MockServiMatchApi();
  when(api.listRegions).thenAnswer(
    (_) async => const [
      Province(
        code: 'MZ-L',
        name: 'Maputo Cidade',
        districts: [District(code: 'MOZ.011.001', name: 'KaMpfumo')],
      ),
    ],
  );
  return api;
}

/// Ecrã dentro de um router mínimo: os destinos de outras features são
/// marcadores de texto (`ecrã subscrição`, ...), para provar a navegação.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen,
  ServiMatchApi api, {
  List<Override> overrides = const [],
  ThemeMode themeMode = ThemeMode.light,
}) async {
  Widget marker(String name) => Scaffold(body: Text('ecrã $name'));
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => screen),
      GoRoute(path: subscriptionPath, builder: (_, _) => marker('subscrição')),
      GoRoute(path: myProviderProfilePath, builder: (_, _) => marker('perfil')),
      GoRoute(
        path: providerSendProposalRoutePattern,
        builder: (_, s) => marker('envio ${s.pathParameters['requestId']}'),
      ),
      GoRoute(
        path: providerRequestRoutePattern,
        builder: (_, s) => marker('pedido ${s.pathParameters['requestId']}'),
      ),
      GoRoute(
        path: providerProposalsPath,
        builder: (_, _) => marker('as minhas propostas'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        serviMatchApiProvider.overrideWithValue(api),
        isOnlineProvider.overrideWithValue(true),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
