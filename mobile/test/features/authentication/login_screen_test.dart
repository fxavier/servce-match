import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_exceptions.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/authentication/presentation/login_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

ServerProblemException _problem(int status, String type) =>
    ServerProblemException(
      ProblemDetails(
        type: 'https://errors.servimatch.pt/$type',
        title: 't',
        status: status,
      ),
      statusCode: status,
    );

void main() {
  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
    // Nenhuma sessão para restaurar no arranque: fica em `unauthenticated`
    // e o ecrã de login é o que se testa.
    when(() => repository.restoreSession()).thenAnswer((_) async => null);
  });

  Future<AuthSession> call() => repository.loginWithPassword(
    email: any(named: 'email'),
    password: any(named: 'password'),
  );

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester, {String password = 'segredo'}) async {
    await pumpApp(
      tester,
      const LoginScreen(),
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    // Deixa o `Future.microtask(restoreSession)` do AuthController resolver.
    await tester.pump();
    await tester.enterText(find.byKey(const Key('loginEmail')), ' a@b.mz ');
    await tester.enterText(find.byKey(const Key('loginPassword')), password);
    await tap(tester, 'loginButton');
  }

  testWidgets('entra com o email e a password escritos (caminho principal)', (
    tester,
  ) async {
    when(call).thenAnswer(
      (_) async => AuthSession(
        user: const AppUser(subject: 'sub-1', roles: {UserRole.customer}),
        accessToken: 'token',
        accessTokenExpiry: DateTime.now().add(const Duration(minutes: 5)),
        refreshToken: 'refresh',
        idToken: null,
      ),
    );
    await submit(tester);
    verify(
      () => repository.loginWithPassword(email: 'a@b.mz', password: 'segredo'),
    ).called(1);
    verifyNever(() => repository.login());
  });

  testWidgets('sem password não faz pedido', (tester) async {
    await submit(tester, password: '');
    expect(find.text('Indica a tua palavra-passe.'), findsOneWidget);
    verifyNever(call);
  });

  for (final (error, message) in <(Object, String)>[
    (
      _problem(401, 'invalid-credentials'),
      'Email ou palavra-passe incorretos.',
    ),
    (
      _problem(403, 'account-not-allowed'),
      'Esta conta não pode ser usada na app.',
    ),
    (
      const OfflineException(),
      'Verifica a tua ligação e tenta novamente.',
    ),
  ]) {
    testWidgets('erro: $message', (tester) async {
      when(call).thenThrow(error);
      await submit(tester);
      expect(find.text(message), findsOneWidget);
      expect(find.byKey(const Key('loginInBrowser')), findsNothing);
    });
  }

  testWidgets('login nativo desligado: oferece o browser, e cancelar explica-se', (
    tester,
  ) async {
    when(call).thenThrow(_problem(503, 'native-auth-disabled'));
    when(() => repository.login()).thenThrow(const AuthCancelledException());
    await submit(tester);
    await tap(tester, 'loginInBrowser');
    verify(() => repository.login()).called(1);
    expect(find.text('Início de sessão cancelado.'), findsOneWidget);
  });
}
