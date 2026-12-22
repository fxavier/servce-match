import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/route_paths.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/search/search_routes.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';

import 'search_fixtures.dart';

/// Router só com as rotas da lane + um destino falso para o assistente de
/// pedidos (que vive noutra feature): mostra o caminho completo recebido.
Future<GoRouter> pumpSearchRouter(
  WidgetTester tester,
  MockServiMatchApi api, {
  required String initialLocation,
}) async {
  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Text('raiz')),
      ),
      ...searchRoutes.routes(rootKey),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: newRequestRoutePath,
        builder:
            (context, state) =>
                Scaffold(body: Text('NOVO ${state.uri.toString()}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: apiOverrides(api),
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
  return router;
}
