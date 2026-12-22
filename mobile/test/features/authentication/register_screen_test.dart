import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/auth_exceptions.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/authentication/presentation/register_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

ServerProblemException _problem(int status, String type, {String? detail}) =>
    ServerProblemException(
      ProblemDetails(
        type: 'https://errors.servimatch.pt/$type',
        title: 't',
        status: status,
        detail: detail,
      ),
      statusCode: status,
    );

void main() {
  late _MockAuthRepository repository;

  setUpAll(() => registerFallbackValue(UserRole.customer));
  setUp(() {
    repository = _MockAuthRepository();
    when(() => repository.restoreSession()).thenAnswer((_) async => null);
  });

  Future<AuthSession> call() => repository.register(
    name: any(named: 'name'),
    email: any(named: 'email'),
    password: any(named: 'password'),
    role: any(named: 'role'),
  );

  Future<void> submit(
    WidgetTester tester, {
    String email = 'ana@b.mz',
    String password = r'Sup3r$ecreto!',
  }) async {
    await pumpApp(
      tester,
      const RegisterScreen(),
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('registerName')), ' Ana ');
    await tester.enterText(find.byKey(const Key('registerEmail')), email);
    await tester.enterText(find.byKey(const Key('registerPassword')), password);
    await tester.ensureVisible(find.byKey(const Key('registerSubmit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('registerSubmit')));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('email inválido e password fraca não saem do dispositivo', (
    tester,
  ) async {
    await submit(tester, email: 'ana@', password: 'semmaiuscula1!');
    expect(find.text('Indica um email válido.'), findsOneWidget);
    verifyNever(call);
  });

  testWidgets('letra acentuada não conta como caráter especial', (
    tester,
  ) async {
    await submit(tester, password: 'Abcdefgh1é');
    verifyNever(call);
  });

  testWidgets('a password começa escondida e pode mostrar-se', (tester) async {
    when(call).thenThrow(const OfflineException());
    await submit(tester);
    bool obscured() =>
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('registerPassword')),
                matching: find.byType(EditableText),
              ),
            )
            .obscureText;
    expect(obscured(), isTrue);
    await tester.ensureVisible(find.byKey(const Key('passwordToggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('passwordToggle')));
    await tester.pump();
    expect(obscured(), isFalse);
  });

  for (final (name, error, expected) in <(String, Object, Finder)>[
    (
      'sem rede',
      const OfflineException(),
      find.text('Verifica a tua ligação e tenta novamente.'),
    ),
    (
      'password recusada pelo servidor',
      _problem(400, 'weak-password', detail: 'Não pode conter o email.'),
      find.text('Não pode conter o email.'),
    ),
    (
      'demasiados pedidos',
      _problem(429, 'too-many-requests'),
      find.textContaining('Demasiados pedidos'),
    ),
    (
      'registo nativo desligado',
      _problem(503, 'native-auth-disabled'),
      find.byKey(const Key('registerOpenWeb')),
    ),
    (
      'login recusado após o registo',
      const RegisterSignInException(),
      find.byKey(const Key('registerGoToLogin')),
    ),
  ]) {
    testWidgets('erro: $name', (tester) async {
      when(call).thenThrow(error);
      await submit(tester);
      expect(expected, findsOneWidget);
      // Nunca revela se o email já tinha conta.
      expect(find.textContaining('já existe'), findsNothing);
      expect(find.textContaining('criada'), findsNothing);
    });
  }
}
