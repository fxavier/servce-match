import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class MockServiMatchApi extends Mock implements ServiMatchApi {}

const categoryPlumbing = Category(
  id: 'cat-plumbing',
  slug: 'canalizacao',
  name: 'Canalização',
  active: true,
);
const categoryElectric = Category(
  id: 'cat-electric',
  slug: 'eletricidade',
  name: 'Eletricidade',
  active: true,
);
const categoryLeaks = Category(
  id: 'cat-leaks',
  parentId: 'cat-plumbing',
  slug: 'fugas',
  name: 'Fugas',
  active: true,
);

const provinces = [
  Province(
    code: 'MZ-MPM',
    name: 'Cidade de Maputo',
    districts: [
      District(code: 'MOZ.011.001', name: 'KaMpfumo'),
      District(code: 'MOZ.011.002', name: 'Nlhamankulu'),
    ],
  ),
  Province(
    code: 'MZ-G',
    name: 'Gaza',
    districts: [District(code: 'MOZ.005.001', name: 'Xai-Xai')],
  ),
];

ProviderSummary summary(
  String id,
  String name, {
  double rating = 4.6,
  int count = 12,
  bool verified = false,
  bool premium = false,
  String? headline,
}) => ProviderSummary(
  id: id,
  displayName: name,
  headline: headline,
  ratingAvg: rating,
  ratingCount: count,
  verified: verified,
  premiumBadge: premium,
);

ProviderSummaryPage page(List<ProviderSummary> items, {String? next}) =>
    ProviderSummaryPage(items: items, page: PageMeta(nextCursor: next));

final searchResults = [
  summary(
    'p1',
    'Mariana Cossa',
    rating: 4.8,
    count: 31,
    verified: true,
    premium: true,
    headline: 'Canalizadora há 12 anos',
  ),
  summary('p2', 'Joaquim Sitoe', rating: 3.9, count: 5),
  summary('p3', 'Ana Machava', rating: 4.5, count: 9, verified: true),
];

ProviderProfile profile({
  String id = 'p1',
  List<String> categoryNames = const ['Canalização'],
  int ratingCount = 31,
}) => ProviderProfile(
  id: id,
  displayName: 'Mariana Cossa',
  headline: 'Canalizadora há 12 anos',
  ratingAvg: 4.8,
  ratingCount: ratingCount,
  verified: true,
  premiumBadge: true,
  bio: 'Reparações e instalações em Maputo e arredores.',
  categoryNames: categoryNames,
  zones: const [
    ProviderZone(regionCode: 'MOZ.011.001', label: 'KaMpfumo, Maputo'),
  ],
  location: const GeoPoint(lat: -25.96, lon: 32.57),
  ratingDistribution: const RatingDistribution(
    fiveStars: 24,
    fourStars: 5,
    threeStars: 1,
    twoStars: 1,
    oneStar: 0,
  ),
  portfolioImageUrls: const [],
  memberSince: DateTime.utc(2025, 3, 14),
);

ReviewWithAuthor review(String id, String author, {int rating = 5}) =>
    ReviewWithAuthor(
      id: id,
      authorName: author,
      authorAvatarSeed: id,
      targetId: 'p1',
      rating: rating,
      comment: 'Trabalho rápido e limpo.',
      createdAt: DateTime.utc(2026, 11, 3),
      providerResponse: id == 'r1' ? 'Obrigada pela confiança!' : null,
    );

ReviewWithAuthorPage reviewsPage(
  List<ReviewWithAuthor> items, {
  String? next,
}) => ReviewWithAuthorPage(items: items, page: PageMeta(nextCursor: next));

/// API falsa com respostas por omissão (categorias, regiões, pesquisa,
/// perfil e avaliações); cada teste pode sobrepor com `when`.
MockServiMatchApi defaultApi() {
  final api = MockServiMatchApi();
  when(() => api.listCategories(parentId: any(named: 'parentId'))).thenAnswer(
    (_) async => const [categoryPlumbing, categoryElectric, categoryLeaks],
  );
  when(api.listRegions).thenAnswer((_) async => provinces);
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
  ).thenAnswer((_) async => page(searchResults));
  when(() => api.getProvider(any())).thenAnswer((_) async => profile());
  when(
    () => api.listProviderReviews(
      any(),
      limit: any(named: 'limit'),
      cursor: any(named: 'cursor'),
    ),
  ).thenAnswer(
    (_) async =>
        reviewsPage([review('r1', 'Mariana C.'), review('r2', 'Rui M.')]),
  );
  return api;
}

List<Override> apiOverrides(MockServiMatchApi api) => [
  serviMatchApiProvider.overrideWithValue(api),
  isOnlineProvider.overrideWithValue(true),
];
