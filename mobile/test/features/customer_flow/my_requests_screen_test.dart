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
import 'package:mobile/features/customer_flow/presentation/my_requests_screen.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

ServiceRequest _request(
  String id,
  String title, {
  RequestStatus status = RequestStatus.published,
  int? proposals = 3,
}) => ServiceRequest(
  id: id,
  customerId: 'c1',
  title: title,
  category: const Category(
    id: 'cat',
    slug: 's',
    name: 'Canalização',
    active: true,
  ),
  status: status,
  proposalCount: proposals,
  createdAt: DateTime.utc(2026, 1, 1, 10),
);

void main() {
  late _MockServiMatchApi api;

  setUp(() => api = _MockServiMatchApi());

  Future<void> pump(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const MyRequestsScreen()),
        GoRoute(
          path: proposalsRoutePattern,
          builder:
              (_, state) => Scaffold(
                body: Text('propostas ${state.pathParameters['requestId']}'),
              ),
        ),
        GoRoute(
          path: newRequestRoutePath,
          builder: (_, _) => const Scaffold(body: Text('novo')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serviMatchApiProvider.overrideWithValue(api),
          isOnlineProvider.overrideWithValue(true),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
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

  void stubList({
    String? status,
    String? cursor,
    required ServiceRequestPage page,
  }) {
    when(
      () => api.listMyRequests(status: status, limit: null, cursor: cursor),
    ).thenAnswer((_) async => page);
  }

  testWidgets('lista pedidos com estado pt, contagem do servidor e data', (
    tester,
  ) async {
    stubList(
      page: ServiceRequestPage(
        items: [
          _request('r1', 'Fuga de água', status: RequestStatus.inNegotiation),
          _request('r2', 'Pintar sala', proposals: 0),
        ],
        page: const PageMeta(),
      ),
    );

    await pump(tester);

    expect(find.text('Os meus pedidos'), findsOneWidget);
    expect(find.text('Fuga de água'), findsOneWidget);
    // Badge em pt (e o chip do filtro com o mesmo rótulo), nunca o enum cru.
    expect(find.text('Em negociação'), findsNWidgets(2));
    expect(find.text('IN_NEGOTIATION'), findsNothing);
    expect(find.text('3 propostas'), findsOneWidget);
    expect(find.text('Sem propostas'), findsOneWidget);
    // 10:00 UTC = 12:00 em Maputo.
    expect(find.textContaining('12:00'), findsWidgets);
  });

  testWidgets('o filtro envia o valor de fio do estado', (tester) async {
    stubList(page: const ServiceRequestPage(items: [], page: PageMeta()));
    stubList(
      status: 'IN_NEGOTIATION',
      page: ServiceRequestPage(
        items: [
          _request('r1', 'Fuga de água', status: RequestStatus.inNegotiation),
        ],
        page: const PageMeta(),
      ),
    );

    await pump(tester);
    await tester.tap(find.byKey(const Key('requestFilter_IN_NEGOTIATION')));
    await tester.pumpAndSettle();

    verify(
      () => api.listMyRequests(
        status: 'IN_NEGOTIATION',
        limit: null,
        cursor: null,
      ),
    ).called(1);
    expect(find.text('Fuga de água'), findsOneWidget);
  });

  testWidgets('toque num pedido abre as propostas', (tester) async {
    stubList(
      page: ServiceRequestPage(
        items: [_request('r1', 'Fuga de água')],
        page: const PageMeta(),
      ),
    );
    await pump(tester);

    await tester.tap(find.text('Fuga de água'));
    await tester.pumpAndSettle();

    expect(find.text('propostas r1'), findsOneWidget);
  });

  testWidgets('vazio sem filtro oferece publicar um pedido', (tester) async {
    stubList(page: const ServiceRequestPage(items: [], page: PageMeta()));
    await pump(tester);

    expect(find.text('Ainda não tens pedidos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('emptyNewRequest')));
    await tester.pumpAndSettle();
    expect(find.text('novo'), findsOneWidget);
  });

  testWidgets('vazio com filtro oferece ver todos', (tester) async {
    stubList(page: const ServiceRequestPage(items: [], page: PageMeta()));
    stubList(
      status: 'CANCELLED',
      page: const ServiceRequestPage(items: [], page: PageMeta()),
    );
    await pump(tester);
    final cancelled = find.byKey(const Key('requestFilter_CANCELLED'));
    await tester.ensureVisible(cancelled);
    await tester.pumpAndSettle();
    await tester.tap(cancelled);
    await tester.pumpAndSettle();

    expect(find.text('Sem pedidos para este filtro'), findsOneWidget);
    await tester.tap(find.byKey(const Key('emptyShowAll')));
    await tester.pumpAndSettle();
    expect(find.text('Ainda não tens pedidos'), findsOneWidget);
  });

  testWidgets('pagina por cursor', (tester) async {
    stubList(
      page: ServiceRequestPage(
        items: [_request('r1', 'Fuga de água')],
        page: const PageMeta(nextCursor: 'c2'),
      ),
    );
    stubList(
      cursor: 'c2',
      page: ServiceRequestPage(
        items: [_request('r2', 'Pintar sala')],
        page: const PageMeta(),
      ),
    );
    await pump(tester);

    // O rodapé já está à vista: a 2.ª página junta-se à 1.ª.
    await tester.pumpAndSettle();
    expect(find.text('Pintar sala'), findsOneWidget);
    verify(
      () => api.listMyRequests(status: null, limit: null, cursor: 'c2'),
    ).called(1);
  });

  testWidgets('erro offline mostra o estado e volta a tentar', (tester) async {
    when(
      () => api.listMyRequests(status: null, limit: null, cursor: null),
    ).thenThrow(const OfflineException());
    await pump(tester);
    expect(find.text('Sem ligação à internet'), findsOneWidget);

    stubList(
      page: ServiceRequestPage(
        items: [_request('r1', 'Fuga de água')],
        page: const PageMeta(),
      ),
    );
    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Fuga de água'), findsOneWidget);
  });
}
