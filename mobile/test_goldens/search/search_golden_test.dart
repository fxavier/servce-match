import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/locale/market_locale.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/features/search/presentation/categories_screen.dart';
import 'package:mobile/features/search/presentation/provider_profile_screen.dart';
import 'package:mobile/features/search/presentation/search_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../test/features/search/search_fixtures.dart';
import '../golden_harness.dart';

/// Goldens dos ecrãs da lane `search` (claro/escuro × 360×640/412×915 ×
/// texto 1x/2x), com a API falsa e sem rede.
void main() {
  setUpAll(() => initializeDateFormatting(kMarketLocale));

  void stubSearch(MockServiMatchApi api, Future<dynamic> Function() answer) {
    when(
      () => api.searchProviders(
        categoryId: any(named: 'categoryId'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        regionCode: any(named: 'regionCode'),
        q: any(named: 'q'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
      ),
    ).thenAnswer((_) async => await answer());
  }

  goldenMatrix(
    'search_results',
    () => const SearchScreen(),
    overrides: apiOverrides(defaultApi()),
    scrollable: false,
  );

  final emptyApi = defaultApi();
  stubSearch(emptyApi, () async => page(const []));
  goldenMatrix(
    'search_empty',
    () => const SearchScreen(initialCategoryId: 'cat-plumbing'),
    overrides: apiOverrides(emptyApi),
    scrollable: false,
  );

  final offlineApi = defaultApi();
  stubSearch(offlineApi, () async => throw const OfflineException());
  goldenMatrix(
    'search_offline',
    () => const SearchScreen(),
    overrides: apiOverrides(offlineApi),
    scrollable: false,
  );

  goldenMatrix(
    'search_categories',
    () => const CategoriesScreen(),
    overrides: apiOverrides(defaultApi()),
    scrollable: false,
  );

  goldenMatrix(
    'search_profile',
    () => const ProviderProfileScreen(providerId: 'p1'),
    overrides: apiOverrides(defaultApi()),
    scrollable: false,
  );
}
