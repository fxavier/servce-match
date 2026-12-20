import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';

/// `GET /v1/regions` — províncias com os respetivos distritos (público).
class RegionsRepository {
  RegionsRepository(this._ref);

  final Ref _ref;

  Future<List<Province>> listRegions() =>
      _ref.read(serviMatchApiProvider).listRegions();
}

final regionsRepositoryProvider = Provider<RegionsRepository>(
  (ref) => RegionsRepository(ref),
);

/// Em cache durante a sessão da app (a lista muda raramente; o servidor
/// publica `Cache-Control: max-age=86400`). Sem `autoDispose` de propósito.
final regionsProvider = FutureProvider<List<Province>>(
  (ref) => ref.watch(regionsRepositoryProvider).listRegions(),
);
