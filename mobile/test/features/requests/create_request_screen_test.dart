import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/regions/data/regions_repository.dart';
import 'package:mobile/features/requests/data/request_repository.dart';
import 'package:mobile/features/requests/presentation/create_request_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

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

final _created = ServiceRequest(
  id: 'req-1',
  customerId: 'c-1',
  title: 'Fuga de água',
  status: RequestStatus.published,
  createdAt: DateTime.utc(2026, 1, 1),
);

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
    ).thenThrow(Exception('stop before navigation')); // no router in this test
    when(() => api.publishRequest(any())).thenAnswer((_) async => _created);
  });

  Future<void> pump(
    WidgetTester tester, {
    Future<List<Province>> Function()? regions,
  }) async {
    await pumpApp(
      tester,
      const CreateRequestScreen(),
      overrides: [
        serviMatchApiProvider.overrideWithValue(api),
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
    if (regions == null) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
  }

  Future<void> pick(WidgetTester tester, String key, String label) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(label).last);
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> fillCommon(WidgetTester tester) async {
    await pick(tester, 'categoryField', 'Canalização');
    await tester.enterText(find.byKey(const Key('titleField')), 'Fuga de água');
    await tester.enterText(find.byKey(const Key('line1Field')), 'Av. 24 de Julho');
    await tester.enterText(find.byKey(const Key('line2Field')), 'Perto da escola');
    await tester.enterText(find.byKey(const Key('cityField')), 'Maputo');
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('submitRequestButton')));
    await tester.tap(find.byKey(const Key('submitRequestButton')));
    await tester.pump();
  }

  testWidgets('escolher a província filtra os distritos', (tester) async {
    await pump(tester);

    await pick(tester, 'provinceField', 'Gaza');
    await tester.tap(find.byKey(const Key('districtField')));
    await tester.pumpAndSettle();

    expect(find.text('Bilene'), findsWidgets);
    expect(find.text('KaMpfumo'), findsNothing);
  });

  testWidgets('sem distrito mostra o erro de obrigatório e não envia', (
    tester,
  ) async {
    await pump(tester);
    await fillCommon(tester);
    await pick(tester, 'provinceField', 'Gaza');

    await submit(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('districtField')),
        matching: find.text('Campo obrigatório.'),
      ),
      findsOneWidget,
    );
    verifyNever(
      () => api.createRequest(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('com distrito envia regionCode, provinceCode e country MZ', (
    tester,
  ) async {
    await pump(tester);
    await fillCommon(tester);
    await pick(tester, 'provinceField', 'Gaza');
    await pick(tester, 'districtField', 'Bilene');

    await submit(tester);

    final input =
        verify(
              () => api.createRequest(
                captureAny(),
                idempotencyKey: any(named: 'idempotencyKey'),
              ),
            ).captured.single
            as CreateServiceRequest;
    expect(input.address.regionCode, 'MOZ.007.001');
    expect(input.address.provinceCode, 'MZ-G');
    expect(input.address.country, 'MZ');
    expect(input.address.line1, 'Av. 24 de Julho');
    expect(input.address.line2, 'Perto da escola');
  });

  testWidgets('mudar de província limpa o distrito escolhido', (tester) async {
    await pump(tester);
    await fillCommon(tester);
    await pick(tester, 'provinceField', 'Cidade de Maputo');
    await pick(tester, 'districtField', 'KaMpfumo');
    await pick(tester, 'provinceField', 'Gaza');

    await submit(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('districtField')),
        matching: find.text('KaMpfumo'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('districtField')),
        matching: find.text('Campo obrigatório.'),
      ),
      findsOneWidget,
    );
    verifyNever(
      () => api.createRequest(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('regiões a carregar: submeter não rebenta nem envia', (
    tester,
  ) async {
    final never = Completer<List<Province>>();
    await pump(tester, regions: () => never.future);
    await fillCommon(tester);

    await submit(tester);

    expect(tester.takeException(), isNull);
    verifyNever(
      () => api.createRequest(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('regiões com erro: submeter não rebenta e retry recarrega', (
    tester,
  ) async {
    var calls = 0;
    await pump(
      tester,
      regions: () async {
        calls++;
        if (calls == 1) throw Exception('offline');
        return _provinces;
      },
    );
    await fillCommon(tester);

    await submit(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    verifyNever(
      () => api.createRequest(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );

    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('provinceField')), findsOneWidget);
    expect(calls, 2);
  });
}
