import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/features/regions/data/regions_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

void main() {
  late _MockServiMatchApi api;
  late ProviderContainer container;

  setUp(() {
    api = _MockServiMatchApi();
    container = ProviderContainer(
      overrides: [serviMatchApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
  });

  test('regionsProvider devolve as províncias e guarda em cache', () async {
    when(() => api.listRegions()).thenAnswer(
      (_) async => const [
        Province(
          code: 'MZ-MPM',
          name: 'Cidade de Maputo',
          districts: [District(code: 'MOZ.011.001', name: 'KaMpfumo')],
        ),
      ],
    );

    final first = await container.read(regionsProvider.future);
    await container.read(regionsProvider.future);

    expect(first.single.districts.single.code, 'MOZ.011.001');
    verify(() => api.listRegions()).called(1);
  });

  test('regionsProvider propaga o erro da API', () async {
    when(() => api.listRegions()).thenThrow(Exception('offline'));

    await expectLater(
      container.read(regionsProvider.future),
      throwsA(isA<Exception>()),
    );
  });

  test('Province.fromJson tolera campos desconhecidos', () {
    final province = Province.fromJson({
      'code': 'MZ-MPM',
      'name': 'Cidade de Maputo',
      'extra': 1,
      'districts': [
        {'code': 'MOZ.011.001', 'name': 'KaMpfumo', 'extra': true},
      ],
    });
    expect(province.districts.single.name, 'KaMpfumo');
  });
}
