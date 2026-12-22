import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/requests/presentation/create_request_draft.dart';

void main() {
  late ProviderContainer container;
  late CreateRequestDraftController draft;

  setUp(() {
    container = ProviderContainer();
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

  test('reset (depois do sucesso) descarta a chave', () {
    final first = draft.keyForSubmit();
    draft.reset();
    expect(draft.keyForSubmit(), isNot(first));
  });
}
