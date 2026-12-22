import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_state.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/regions/data/regions_repository.dart';
import 'package:mobile/features/requests/data/request_repository.dart';
import 'package:mobile/features/requests/presentation/create_request_screen.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

/// Com sessão: publicar como visitante está em `guest_access_test.dart`.
class _SignedIn extends AuthController {
  @override
  AuthState build() => AuthState.authenticated(
    user: const AppUser(subject: 'sub-1'),
    accessToken: 't',
    accessTokenExpiry: DateTime.utc(2100),
  );
}

class _FakeCreateServiceRequest extends Fake implements CreateServiceRequest {}

const _provinces = [
  Province(
    code: 'MZ-MPM',
    name: 'Cidade de Maputo',
    districts: [District(code: 'MOZ.011.001', name: 'KaMpfumo')],
  ),
  Province(
    code: 'MZ-G',
    name: 'Gaza',
    districts: [District(code: 'MOZ.007.001', name: 'Bilene')],
  ),
];

void main() {
  setUpAll(() => registerFallbackValue(_FakeCreateServiceRequest()));

  late _MockServiMatchApi api;

  setUp(() {
    api = _MockServiMatchApi();
    when(
      () => api.createRequest(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(Exception('stop before navigation')); // sem router neste teste
  });

  Future<void> pump(
    WidgetTester tester, {
    Future<List<Province>> Function()? regions,
    bool online = true,
    String? initialCategoryId,
  }) async {
    await pumpApp(
      tester,
      CreateRequestScreen(initialCategoryId: initialCategoryId),
      overrides: [
        authControllerProvider.overrideWith(_SignedIn.new),
        serviMatchApiProvider.overrideWithValue(api),
        isOnlineProvider.overrideWithValue(online),
        categoriesProvider.overrideWith(
          (ref) async => const [
            Category(
              id: 'cat-1',
              slug: 'canalizacao',
              name: 'Canalização',
              active: true,
            ),
          ],
        ),
        regionsProvider.overrideWith(
          (ref) => regions == null ? Future.value(_provinces) : regions(),
        ),
      ],
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> pick(WidgetTester tester, String key, String label) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('wizardNextButton')));
    await tester.pumpAndSettle();
  }

  /// Passos 1 e 2 preenchidos; fica no passo da morada.
  Future<void> toAddressStep(WidgetTester tester) async {
    await pick(tester, 'categoryField', 'Canalização');
    await next(tester);
    await tester.enterText(find.byKey(const Key('titleField')), 'Fuga de água');
    await next(tester);
  }

  Future<void> fillAddressText(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('cityField')), 'Maputo');
    await tester.enterText(
      find.byKey(const Key('line1Field')),
      'Av. 24 de Julho',
    );
    await tester.enterText(
      find.byKey(const Key('line2Field')),
      'Perto da escola',
    );
  }

  void expectNothingSent() => verifyNever(
    () =>
        api.createRequest(any(), idempotencyKey: any(named: 'idempotencyKey')),
  );

  Finder errorIn(String key) => find.descendant(
    of: find.byKey(Key(key)),
    matching: find.text('Campo obrigatório.'),
  );

  testWidgets('sem categoria não avança e mostra o erro (caso de erro)', (
    tester,
  ) async {
    await pump(tester);
    await next(tester);

    expect(errorIn('categoryField'), findsOneWidget);
    expect(find.textContaining('Passo 1 de 4'), findsOneWidget);
  });

  testWidgets(
    '?categoryId pré-seleciona a categoria quando o catálogo carrega',
    (tester) async {
      await pump(tester, initialCategoryId: 'cat-1');
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('categoryField')),
          matching: find.text('Canalização'),
        ),
        findsOneWidget,
      );
      await next(tester);
      // Avançou: a categoria pré-selecionada passou a validação.
      expect(find.textContaining('Passo 2 de 4'), findsOneWidget);
    },
  );

  testWidgets('?categoryId desconhecido é ignorado (caso de erro)', (
    tester,
  ) async {
    await pump(tester, initialCategoryId: 'nao-existe');
    await tester.pumpAndSettle();
    await next(tester);

    expect(errorIn('categoryField'), findsOneWidget);
    expect(find.textContaining('Passo 1 de 4'), findsOneWidget);
  });

  testWidgets('escolher a província filtra os distritos', (tester) async {
    await pump(tester);
    await toAddressStep(tester);

    await pick(tester, 'provinceField', 'Gaza');
    await tester.tap(find.byKey(const Key('districtField')));
    await tester.pumpAndSettle();

    expect(find.text('Bilene'), findsWidgets);
    expect(find.text('KaMpfumo'), findsNothing);
  });

  testWidgets('sem distrito mostra o erro de obrigatório e não avança', (
    tester,
  ) async {
    await pump(tester);
    await toAddressStep(tester);
    await fillAddressText(tester);
    await pick(tester, 'provinceField', 'Gaza');

    await next(tester);

    expect(errorIn('districtField'), findsOneWidget);
    expect(find.byKey(const Key('submitRequestButton')), findsNothing);
    expectNothingSent();
  });

  testWidgets(
    'dois envios depois de uma falha usam a mesma Idempotency-Key',
    (tester) async {
      await pump(tester);
      await pick(tester, 'categoryField', 'Canalização');
      await next(tester);
      await tester.enterText(
        find.byKey(const Key('titleField')),
        'Fuga de água',
      );
      await next(tester);
      await fillAddressText(tester);
      await pick(tester, 'provinceField', 'Gaza');
      await pick(tester, 'districtField', 'Bilene');
      await next(tester);

      // setUp faz createRequest falhar: é a falha de rede a repetir.
      await tester.tap(find.byKey(const Key('submitRequestButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submitRequestButton')));
      await tester.pumpAndSettle();

      final keys = verify(
        () => api.createRequest(
          any(),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
        ),
      ).captured;
      expect(keys, hasLength(2));
      expect(keys[0], isNotEmpty);
      expect(keys[0], keys[1]);
    },
  );

  group('criado mas não publicado', () {
    ServiceRequest created() => ServiceRequest(
      id: 'req-1',
      customerId: 'c',
      title: 'Fuga de água',
      status: RequestStatus.draft,
      createdAt: DateTime.utc(2026, 1, 1),
    );

    Future<void> toReview(WidgetTester tester) async {
      when(
        () => api.createRequest(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => created());
      when(
        () => api.publishRequest(any()),
      ).thenThrow(Exception('publish falhou'));
      await pump(tester);
      await pick(tester, 'categoryField', 'Canalização');
      await next(tester);
      await tester.enterText(
        find.byKey(const Key('titleField')),
        'Fuga de água',
      );
      await next(tester);
      await fillAddressText(tester);
      await pick(tester, 'provinceField', 'Gaza');
      await pick(tester, 'districtField', 'Bilene');
      await next(tester);
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('submitRequestButton')));
      await tester.pumpAndSettle();
    }

    testWidgets('conteúdo igual: o retry só volta a publicar o mesmo id', (
      tester,
    ) async {
      await toReview(tester);
      await submit(tester);
      await submit(tester);

      verify(
        () => api.createRequest(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      verify(() => api.publishRequest('req-1')).called(2);
    });

    testWidgets('conteúdo alterado: cria outro pedido com chave nova', (
      tester,
    ) async {
      await toReview(tester);
      await submit(tester);

      await tester.binding.handlePopRoute(); // recua para a morada
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('cityField')), 'Matola');
      await next(tester);
      await submit(tester);

      final keys = verify(
        () => api.createRequest(
          any(),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
        ),
      ).captured;
      expect(keys, hasLength(2));
      expect(keys[0], isNot(keys[1]));
    });
  });

  testWidgets(
    'caminho principal: rever e publicar envia regionCode, provinceCode e MZ',
    (tester) async {
      await pump(tester);
      await pick(tester, 'categoryField', 'Canalização');
      await next(tester);
      await tester.enterText(
        find.byKey(const Key('titleField')),
        'Fuga de água',
      );
      await tester.tap(find.byKey(const Key('urgency_urgent')));
      await next(tester);
      await fillAddressText(tester);
      await pick(tester, 'provinceField', 'Gaza');
      await pick(tester, 'districtField', 'Bilene');
      await next(tester);

      // Passo "Rever" mostra o resumo.
      expect(find.text('Fuga de água'), findsOneWidget);
      expect(find.text('Bilene, Gaza'), findsOneWidget);

      await tester.tap(find.byKey(const Key('submitRequestButton')));
      await tester.pump();

      final input =
          verify(
                () => api.createRequest(
                  captureAny(),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as CreateServiceRequest;
      expect(input.categoryId, 'cat-1');
      expect(input.urgency, UrgencyLevel.urgent);
      expect(input.address.regionCode, 'MOZ.007.001');
      expect(input.address.provinceCode, 'MZ-G');
      expect(input.address.country, 'MZ');
      expect(input.address.line1, 'Av. 24 de Julho');
      expect(input.address.line2, 'Perto da escola');
    },
  );

  testWidgets('mudar de província limpa o distrito escolhido', (tester) async {
    await pump(tester);
    await toAddressStep(tester);
    await fillAddressText(tester);
    await pick(tester, 'provinceField', 'Cidade de Maputo');
    await pick(tester, 'districtField', 'KaMpfumo');
    await pick(tester, 'provinceField', 'Gaza');

    expect(
      find.descendant(
        of: find.byKey(const Key('districtField')),
        matching: find.text('KaMpfumo'),
      ),
      findsNothing,
    );
    await next(tester);
    expect(errorIn('districtField'), findsOneWidget);
    expectNothingSent();
  });

  testWidgets('regiões a carregar: seguinte não rebenta nem avança', (
    tester,
  ) async {
    final never = Completer<List<Province>>();
    await pump(tester, regions: () => never.future);
    await pick(tester, 'categoryField', 'Canalização');
    await next(tester);
    await tester.enterText(find.byKey(const Key('titleField')), 'Fuga de água');
    await tester.tap(find.byKey(const Key('wizardNextButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byKey(const Key('cityField')), 'Maputo');

    await tester.tap(find.byKey(const Key('wizardNextButton')));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('submitRequestButton')), findsNothing);
    expectNothingSent();
  });

  testWidgets('regiões com erro: não avança e retry recarrega', (tester) async {
    var calls = 0;
    await pump(
      tester,
      regions: () async {
        calls++;
        if (calls == 1) throw Exception('offline');
        return _provinces;
      },
    );
    await toAddressStep(tester);
    await tester.enterText(find.byKey(const Key('cityField')), 'Maputo');
    await next(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('submitRequestButton')), findsNothing);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('provinceField')), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('o rascunho sobrevive a sair do ecrã e voltar', (tester) async {
    final container = ProviderContainer(
      overrides: [
        serviMatchApiProvider.overrideWithValue(api),
        isOnlineProvider.overrideWithValue(true),
        categoriesProvider.overrideWith(
          (ref) async => const [
            Category(id: 'cat-1', slug: 'c', name: 'Canalização', active: true),
          ],
        ),
        regionsProvider.overrideWith((ref) async => _provinces),
      ],
    );
    addTearDown(container.dispose);

    await pumpApp(tester, const CreateRequestScreen(), container: container);
    await tester.pumpAndSettle();
    await pick(tester, 'categoryField', 'Canalização');
    await next(tester);
    await tester.enterText(find.byKey(const Key('titleField')), 'Fuga de água');
    await tester.pump();

    // Sai do assistente…
    await pumpApp(tester, const Text('outro ecrã'), container: container);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('titleField')), findsNothing);
    // …e volta: mesmo passo, mesmo título.
    await pumpApp(tester, const CreateRequestScreen(), container: container);
    await tester.pumpAndSettle();

    expect(find.textContaining('Passo 2 de 4'), findsOneWidget);
    expect(find.text('Fuga de água'), findsOneWidget);
  });

  testWidgets('sem rede: publicar fica desativado com explicação', (
    tester,
  ) async {
    await pump(tester, online: false);
    await toAddressStep(tester);
    await fillAddressText(tester);
    await pick(tester, 'provinceField', 'Gaza');
    await pick(tester, 'districtField', 'Bilene');
    await next(tester);

    expect(
      find.textContaining('Sem ligação à internet. Liga-te'),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const Key('submitRequestButton')),
      warnIfMissed: false,
    );
    await tester.pump();
    expectNothingSent();
  });
}
