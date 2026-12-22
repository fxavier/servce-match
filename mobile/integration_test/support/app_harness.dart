import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/theme/theme_mode_controller.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/l10n/generated/app_localizations_pt.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

class _FakeAuthRepository extends Mock implements AuthRepository {}

/// Textos em português tal como a app os mostra (ARB pt): os testes afirmam
/// o que o utilizador lê, sem os repetir à mão.
final AppLocalizations strings = AppLocalizationsPt();

/// Valor sintético do *access token* da sessão restaurada. Não é um token
/// real: a sessão é simulada à porta do `AuthRepository`, como nos testes de
/// widgets.
const fakeAccessToken = 'integration-test-access-token';

/// Arranca a app **de produção** (`ServiMatchApp`: router real, registo de
/// features real, ecrãs e repositórios reais) com sessão restaurada para
/// [roles]. Só `dioProvider` troca de transporte: o [backend] responde no
/// lugar da rede. Os restantes *overrides* são plugins de plataforma que não
/// existem num teste (armazenamento seguro, preferências, conectividade).
Future<void> pumpServiMatch(
  WidgetTester tester,
  Set<UserRole> roles,
  FakeBackend backend,
) async {
  // Ecrã de telemóvel (390x844 lógicos), não os 800x600 por omissão.
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  PackageInfo.setMockInitialValues(
    appName: 'ServiMatch',
    packageName: 'pt.servimatch.mobile',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );

  final repository = _FakeAuthRepository();
  when(() => repository.restoreSession()).thenAnswer(
    (_) async => AuthSession(
      user: AppUser(
        subject: 'sub-it-1',
        email: 'ana@example.com',
        displayName: 'Ana Machava',
        roles: roles,
      ),
      accessToken: fakeAccessToken,
      accessTokenExpiry: DateTime.now().add(const Duration(hours: 1)),
      refreshToken: 'integration-test-refresh',
      idToken: 'integration-test-id',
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
        dioProvider.overrideWith(backend.createDio),
      ],
      child: const ServiMatchApp(),
    ),
  );
  await tester.pump(); // restoreSession
  await settle(tester);
}

/// `pumpAndSettle` com margem para ecrãs com animações longas.
Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 30),
);

/// Avança [frames] quadros de 100 ms. Para estados com animação infinita
/// (barra de progresso do "à espera de pagamento"), onde `pumpAndSettle`
/// nunca termina.
Future<void> pumpFrames(WidgetTester tester, [int frames = 5]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapKey(
  WidgetTester tester,
  String key, {
  bool settleAfter = true,
}) async {
  final finder = find.byKey(Key(key));
  expect(finder, findsOneWidget, reason: 'chave "$key"');
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  if (settleAfter) {
    await settle(tester);
  } else {
    await pumpFrames(tester);
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  expect(finder, findsWidgets, reason: 'texto "$text"');
  await tester.ensureVisible(finder.first);
  await tester.pump();
  await tester.tap(finder.first);
  await settle(tester);
}

/// Escolhe [label] num `PickerField` (abre a folha e toca na opção).
Future<void> pickOption(WidgetTester tester, String key, String label) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await settle(tester);
  await tester.tap(find.text(label).last);
  await settle(tester);
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final finder = find.byKey(Key(key));
  expect(finder, findsOneWidget, reason: 'campo "$key"');
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pump();
}

/// Volta um ecrã pelo botão "voltar" da barra.
Future<void> goBack(WidgetTester tester) async {
  // `pageBack` escolhe o botão pela plataforma do anfitrião; a AppBar da app
  // usa sempre o `BackButton` do Material.
  final back = find.byType(BackButton);
  expect(back, findsOneWidget, reason: 'um botão "voltar" no ecrã');
  await tester.tap(back);
  await settle(tester);
}

/// Router da app em execução (para os *deep links* que o contrato ainda não
/// deixa alcançar pela UI; ADR-0008).
GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

/// Todos os pedidos que a app fez ao servidor falso tiveram de ir ao único
/// anfitrião simulado, com `Authorization` nos caminhos protegidos, e nenhum
/// ficou sem rota.
void expectHermetic(FakeBackend backend) {
  expect(
    backend.unhandled,
    isEmpty,
    reason: 'pedidos sem rota no servidor falso',
  );
  expect(backend.requests, isNotEmpty);
  for (final r in backend.requests) {
    expect(r.uri.host, FakeBackend.host, reason: '${r.method} ${r.uri}');
    expect(r.uri.scheme, 'https');
    if (!_isPublic(r)) {
      expect(
        r.headers['authorization'],
        'Bearer $fakeAccessToken',
        reason: '${r.method} ${r.path} sem token',
      );
    }
  }
}

bool _isPublic(RecordedRequest r) {
  final p = r.path;
  if (r.method != 'GET') return false;
  return p == '/v1/app/version-status' ||
      p == '/v1/categories' ||
      p == '/v1/regions' ||
      p == '/v1/subscription-plans' ||
      p == '/v1/search/providers' ||
      (p.startsWith('/v1/providers/') && !p.startsWith('/v1/providers/me'));
}
