import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/home/presentation/home_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockApi extends Mock implements ServiMatchApi {}

void main() {
  late _MockApi api;

  setUpAll(() => initializeDateFormatting(kMarketLocale));

  Future<void> pumpHome(WidgetTester tester, Set<UserRole> roles) async {
    final auth = _MockAuthRepository();
    api = _MockApi();
    when(auth.restoreSession).thenAnswer(
      (_) async => AuthSession(
        user: AppUser(subject: 's', displayName: 'Ana Machava', roles: roles),
        accessToken: 't',
        accessTokenExpiry: DateTime.now().add(const Duration(minutes: 5)),
        refreshToken: 'r',
        idToken: 'i',
      ),
    );
    await pumpApp(
      tester,
      const HomeScreen(),
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        serviMatchApiProvider.overrideWithValue(api),
        isOnlineProvider.overrideWithValue(true),
      ],
    );
  }

  testWidgets('cliente: saudação pelo primeiro nome e CTA "Publicar pedido"', (
    tester,
  ) async {
    await pumpHome(tester, {UserRole.customer});
    await tester.pumpAndSettle();

    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.byKey(const Key('createRequestButton')), findsOneWidget);
    expect(find.text('Publicar pedido'), findsOneWidget);
    expect(find.byKey(const Key('searchProvidersButton')), findsOneWidget);
  });

  testWidgets('prestador: mostra o estado da subscrição com rótulo pt', (
    tester,
  ) async {
    await pumpHome(tester, {UserRole.provider});
    when(() => api.getMySubscription()).thenAnswer(
      (_) async => Subscription(
        id: 's1',
        providerId: 'p1',
        planId: 'pl1',
        status: SubscriptionStatus.pastDue,
        currentPeriodEnd: DateTime.utc(2026, 12, 25),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('createRequestButton')), findsNothing);
    expect(find.byKey(const Key('searchProvidersButton')), findsNothing);
    expect(find.text('Pagamento em atraso'), findsOneWidget);
    expect(find.textContaining('PAST_DUE'), findsNothing);
  });

  testWidgets('prestador: falha ao ler a subscrição não rebenta (caso de erro)', (
    tester,
  ) async {
    await pumpHome(tester, {UserRole.provider});
    when(() => api.getMySubscription()).thenThrow(const OfflineException());
    await tester.pumpAndSettle();

    expect(find.text('Algo correu mal'), findsOneWidget);
    expect(find.byKey(const Key('subscriptionButton')), findsOneWidget);
  });
}
