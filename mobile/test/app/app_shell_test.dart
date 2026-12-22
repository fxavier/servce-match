import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/router.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/theme_mode_controller.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widget_helpers/pump_router_app.dart' show HermeticNetwork;

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;
  late SharedPreferences prefs;

  Future<void> pumpAs(WidgetTester tester, Set<UserRole> roles) async {
    repository = _MockAuthRepository();
    when(() => repository.restoreSession()).thenAnswer(
      (_) async => AuthSession(
        user: AppUser(
          subject: 'sub-1',
          email: 'ana@example.com',
          displayName: 'Ana Machava',
          roles: roles,
        ),
        accessToken: 'token',
        accessTokenExpiry: DateTime.now().add(const Duration(minutes: 5)),
        refreshToken: 'refresh',
        idToken: 'id',
      ),
    );
    when(() => repository.logout()).thenAnswer((_) async {});
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(HermeticNetwork().dio),
          authRepositoryProvider.overrideWithValue(repository),
          sharedPreferencesProvider.overrideWithValue(prefs),
          connectivityStreamProvider.overrideWith(
            (ref) => Stream.value([ConnectivityResult.wifi]),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ref.watch(themeModeProvider),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('pt'),
            routerConfig: ref.watch(goRouterProvider),
          ),
        ),
      ),
    );
    await tester.pump(); // restoreSession
    await tester.pumpAndSettle();
  }

  testWidgets('cliente: separadores Início e Conta (caminho principal)', (
    tester,
  ) async {
    await pumpAs(tester, {UserRole.customer});

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Painel'), findsNothing);

    await tester.tap(find.byKey(const Key('navAccount')));
    await tester.pumpAndSettle();
    expect(find.text('Ana Machava'), findsOneWidget);
    expect(find.byKey(const Key('accountSubscriptionTile')), findsNothing);
    expect(find.byKey(const Key('accountProviderProfileTile')), findsNothing);
  });

  testWidgets('prestador: Painel e Conta, com Subscrição na Conta', (
    tester,
  ) async {
    await pumpAs(tester, {UserRole.provider});

    expect(find.text('Painel'), findsOneWidget);
    await tester.tap(find.byKey(const Key('navAccount')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('accountSubscriptionTile')), findsOneWidget);
    expect(find.byKey(const Key('accountProviderProfileTile')), findsOneWidget);
  });

  testWidgets('Conta: escolher o tema escuro aplica-o e guarda-o', (
    tester,
  ) async {
    await pumpAs(tester, {UserRole.customer});
    await tester.tap(find.byKey(const Key('navAccount')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('theme_dark')));
    await tester.pumpAndSettle();

    final context = tester.element(find.byKey(const Key('theme_dark')));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(prefs.getString('theme_mode'), 'dark');
  });

  testWidgets('Conta: terminar sessão volta ao Início de visitante', (tester) async {
    await pumpAs(tester, {UserRole.customer});
    await tester.tap(find.byKey(const Key('navAccount')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('logoutButton')),
      200,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logoutButton')));
    await tester.pumpAndSettle();

    verify(() => repository.logout()).called(1);
    expect(find.byKey(const Key('guestLoginButton')), findsOneWidget);
    expect(find.byKey(const Key('loginButton')), findsNothing);
    expect(find.text('Ana Machava'), findsNothing);
  });
}
