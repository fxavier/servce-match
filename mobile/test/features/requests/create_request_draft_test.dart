import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_state.dart';
import 'package:mobile/features/customer_flow/presentation/my_requests_providers.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/requests/presentation/create_request_draft.dart';

void main() {
  late ProviderContainer container;
  late CreateRequestDraftController draft;
  late StateProvider<String?> subject;

  setUp(() {
    subject = StateProvider<String?>((ref) => 'kc-A');
    container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(() => _FakeAuth(subject)),
      ],
    );
    addTearDown(container.dispose);
    // Sem autoDispose: o rascunho vive enquanto o container.
    draft = container.read(createRequestDraftProvider.notifier);
  });

  test('a chave nasce no primeiro envio e repete-se nos retries', () {
    final first = draft.keyForSubmit();
    expect(first, isNotEmpty);
    expect(draft.keyForSubmit(), first);
  });

  test('mudar de passo mantém a chave; mudar o conteúdo gera outra', () {
    final first = draft.keyForSubmit();
    draft.update((d) => d.copyWith(step: 2));
    expect(draft.keyForSubmit(), first);

    draft.update((d) => d.copyWith(title: 'Outro título'));
    expect(container.read(createRequestDraftProvider).idempotencyKey, isNull);
    expect(draft.keyForSubmit(), isNot(first));
  });

  test('espaços à volta não são mudança de conteúdo (toInput apara)', () {
    draft.update((d) => d.copyWith(title: 'Fuga'));
    final first = draft.keyForSubmit();
    draft.markCreated('req-1', container.read(createRequestDraftProvider));

    draft.update((d) => d.copyWith(title: '  Fuga '));
    expect(draft.keyForSubmit(), first);
    expect(
      container.read(createRequestDraftProvider).createdRequestId,
      'req-1',
    );

    draft.update((d) => d.copyWith(title: 'Fuga grave'));
    expect(container.read(createRequestDraftProvider).createdRequestId, isNull);
  });

  test('4xx descarta a chave (e mantém o pedido criado); 5xx e offline '
      'mantêm-na', () {
    draft.update((d) => d.copyWith(title: 'Fuga'));
    final first = draft.keyForSubmit();
    draft.markCreated('req-1', container.read(createRequestDraftProvider));

    draft.settleSubmit(const OfflineException());
    expect(draft.keyForSubmit(), first);
    draft.settleSubmit(
      const ServerProblemException(
        ProblemDetails(title: 'x', status: 503),
        statusCode: 503,
      ),
    );
    expect(draft.keyForSubmit(), first);

    draft.settleSubmit(
      const ServerProblemException(
        ProblemDetails(title: 'x', status: 422),
        statusCode: 422,
      ),
    );
    expect(container.read(createRequestDraftProvider).idempotencyKey, isNull);
    expect(
      container.read(createRequestDraftProvider).createdRequestId,
      'req-1',
    );
    expect(draft.keyForSubmit(), isNot(first));
  });

  test('reset (depois do sucesso) descarta a chave', () {
    final first = draft.keyForSubmit();
    draft.reset();
    expect(draft.keyForSubmit(), isNot(first));
  });

  test('o rascunho (morada, chave, pedido criado) não sobrevive à troca de '
      'utilizador nem ao logout', () {
    draft.update(
      (d) => d.copyWith(title: 'Fuga', line1: 'Rua A, 1', city: 'Maputo'),
    );
    final key = draft.keyForSubmit();
    draft.markCreated('req-A', container.read(createRequestDraftProvider));
    expect(
      container.read(createRequestDraftProvider).createdRequestId,
      'req-A',
    );

    container.read(subject.notifier).state = 'kc-B';
    var after = container.read(createRequestDraftProvider);
    expect(after.title, isEmpty);
    expect(after.line1, isEmpty);
    expect(after.city, isEmpty);
    expect(after.createdRequestId, isNull);
    expect(after.idempotencyKey, isNull);
    expect(
      container.read(createRequestDraftProvider.notifier).keyForSubmit(),
      isNot(key),
    );

    draft.update((d) => d.copyWith(title: 'B'));
    container.read(subject.notifier).state = null; // logout
    after = container.read(createRequestDraftProvider);
    expect(after.title, isEmpty);
  });

  test('o rascunho de um visitante passa para a conta com que entra', () {
    container.read(subject.notifier).state = null;
    draft = container.read(createRequestDraftProvider.notifier);
    draft.update((d) => d.copyWith(title: 'Fuga', step: 3));

    container.read(subject.notifier).state = 'kc-A';
    final after = container.read(createRequestDraftProvider);
    expect(after.title, 'Fuga');
    expect(after.step, 3);

    container.read(subject.notifier).state = 'kc-B';
    expect(container.read(createRequestDraftProvider).title, isEmpty);
  });

  test('o filtro de estado dos meus pedidos recomeça com o utilizador', () {
    container.read(myRequestsStatusProvider.notifier).state =
        RequestStatus.published;
    container.read(subject.notifier).state = 'kc-B';
    expect(container.read(myRequestsStatusProvider), isNull);
  });
}

class _FakeAuth extends AuthController {
  _FakeAuth(this._subject);

  final StateProvider<String?> _subject;

  @override
  AuthState build() {
    final sub = ref.watch(_subject);
    return sub == null
        ? const AuthState.unauthenticated()
        : AuthState.authenticated(
          user: AppUser(subject: sub),
          accessToken: 't',
          accessTokenExpiry: DateTime.utc(2100),
        );
  }
}
