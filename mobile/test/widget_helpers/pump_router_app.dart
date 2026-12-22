import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/feature_registry.dart';
import 'package:mobile/app/feature_routes.dart';
import 'package:mobile/app/router.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/theme_mode_controller.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

/// Arranca a app inteira (router de produção) com sessão restaurada para
/// [roles]. Com [registry] injeta um registo de features de teste em vez do
/// real — é assim que se testam separadores ainda sem feature.
Future<void> pumpRouterApp(
  WidgetTester tester,
  Set<UserRole> roles, {
  List<FeatureRoutes>? registry,
  List<Override> overrides = const [],
}) async {
  final repository = _MockAuthRepository();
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
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        sharedPreferencesProvider.overrideWithValue(prefs),
        connectivityStreamProvider.overrideWith(
          (ref) => Stream.value([ConnectivityResult.wifi]),
        ),
        if (registry != null)
          featureRegistryProvider.overrideWithValue(registry),
        ...overrides,
      ],
      child: Consumer(
        builder:
            (context, ref, _) => MaterialApp.router(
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

/// Feature de teste com um único separador cujo ecrã mostra "[label]".
FeatureRoutes fakeTabFeature({
  required String feature,
  required String id,
  required Set<ShellRole> roles,
  required int order,
  required String label,
}) => FeatureRoutes(
  tabs: [
    ShellTab(
      feature: feature,
      id: id,
      roles: roles,
      order: order,
      label: (_) => label,
      icon: Icons.circle_outlined,
      selectedIcon: Icons.circle,
      rootPath: '/test-$feature-$id',
      routes: [
        GoRoute(
          path: '/test-$feature-$id',
          builder:
              (context, state) =>
                  Scaffold(body: Center(child: Text('ecrã $label'))),
        ),
      ],
    ),
  ],
);
