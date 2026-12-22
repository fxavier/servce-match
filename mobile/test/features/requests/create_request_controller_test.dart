import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/features/requests/presentation/create_request_controller.dart';
import 'package:mobile/features/requests/presentation/create_request_draft.dart';
import 'package:mocktail/mocktail.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

class _FakeCreateServiceRequest extends Fake implements CreateServiceRequest {}

CreateServiceRequest _input() => const CreateServiceRequest(
  categoryId: 'cat-1',
  title: 'Fuga de água na cozinha',
  address: Address(
    city: 'Maputo',
    regionCode: 'MOZ.011.001',
    provinceCode: 'MZ-MPM',
    country: 'MZ',
  ),
);

ServiceRequest _draft() => ServiceRequest(
  id: 'req-1',
  customerId: 'cust-1',
  title: 'Fuga de água na cozinha',
  status: RequestStatus.draft,
  createdAt: DateTime.utc(2026, 1, 1),
);

ServiceRequest _published() => ServiceRequest(
  id: 'req-1',
  customerId: 'cust-1',
  title: 'Fuga de água na cozinha',
  status: RequestStatus.published,
  createdAt: DateTime.utc(2026, 1, 1),
  publishedAt: DateTime.utc(2026, 1, 1),
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeCreateServiceRequest());
  });

  late _MockServiMatchApi api;
  late ProviderContainer container;

  setUp(() {
    api = _MockServiMatchApi();
    container = ProviderContainer(
      overrides: [serviMatchApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
  });

  test(
    'submit: cria e publica o pedido -> AsyncData (caminho principal)',
    () async {
      when(
        () => api.createRequest(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => _draft());
      when(
        () => api.publishRequest('req-1'),
      ).thenAnswer((_) async => _published());

      final controller = container.read(
        createRequestControllerProvider.notifier,
      );
      await controller.submit(_input(), idempotencyKey: 'k1');

      final state = container.read(createRequestControllerProvider);
      expect(state.hasValue, isTrue);
      expect(state.value?.status, RequestStatus.published);
      verify(() => api.publishRequest('req-1')).called(1);
    },
  );

  test(
    'submit: erro do servidor ao criar -> AsyncError (caso de erro)',
    () async {
      when(
        () => api.createRequest(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenThrow(Exception('falha simulada do servidor'));

      final controller = container.read(
        createRequestControllerProvider.notifier,
      );
      await controller.submit(_input(), idempotencyKey: 'k1');

      final state = container.read(createRequestControllerProvider);
      expect(state.hasError, isTrue);
      verifyNever(() => api.publishRequest(any()));
    },
  );

  group('retry de publicar um pedido já criado', () {
    const conflict = ServerProblemException(
      ProblemDetails(title: 'Conflito', status: 409),
      statusCode: 409,
    );

    Future<AsyncValue<ServiceRequest?>> retry() async {
      await container
          .read(createRequestControllerProvider.notifier)
          .submit(_input(), idempotencyKey: 'k1', createdRequestId: 'req-1');
      return container.read(createRequestControllerProvider);
    }

    test('409: lê o pedido e, se já não é DRAFT, é sucesso', () async {
      when(() => api.publishRequest('req-1')).thenThrow(conflict);
      when(() => api.getRequest('req-1')).thenAnswer((_) async => _published());

      final state = await retry();

      expect(state.value?.status, RequestStatus.published);
      verifyNever(
        () => api.createRequest(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
    });

    test('409 mas continua DRAFT: o erro mantém-se', () async {
      when(() => api.publishRequest('req-1')).thenThrow(conflict);
      when(() => api.getRequest('req-1')).thenAnswer((_) async => _draft());

      expect((await retry()).hasError, isTrue);
    });

    test('outro erro não lê o pedido', () async {
      when(
        () => api.publishRequest('req-1'),
      ).thenThrow(const OfflineException());

      expect((await retry()).hasError, isTrue);
      verifyNever(() => api.getRequest(any()));
    });

    test('o id criado regista-se no rascunho mesmo sem ecrã', () async {
      when(
        () => api.createRequest(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => _draft());
      when(() => api.publishRequest('req-1')).thenThrow(const OfflineException());
      final draft = const CreateRequestDraft();

      await container
          .read(createRequestControllerProvider.notifier)
          .submit(_input(), idempotencyKey: 'k1', draft: draft);

      expect(
        container.read(createRequestDraftProvider).createdRequestId,
        'req-1',
      );
    });
  });
}
