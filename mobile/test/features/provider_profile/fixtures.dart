import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/core/network/signed_upload.dart';
import 'package:mobile/features/provider_profile/data/portfolio_photo_picker.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ServiMatchApi {}

class MockUploader extends Mock implements SignedUploader {}

class FakePicker implements PortfolioPhotoPicker {
  PickedPhoto? next;

  @override
  Future<PickedPhoto?> pick() async => next;
}

class FakeUpdate extends Fake implements UpdateProviderProfile {}

class FakeCreateUpload extends Fake implements CreateUpload {}

class FakeUploadTarget extends Fake implements UploadTarget {}

void registerProfileFallbacks() {
  registerFallbackValue(FakeUpdate());
  registerFallbackValue(FakeCreateUpload());
  registerFallbackValue(FakeUploadTarget());
  registerFallbackValue(Uint8List(0));
}

const categories = [
  Category(
    id: 'c-plumb',
    slug: 'canalizacao',
    name: 'Canalização',
    active: true,
  ),
  Category(
    id: 'c-elec',
    slug: 'eletricidade',
    name: 'Eletricidade',
    active: true,
  ),
  Category(id: 'c-paint', slug: 'pintura', name: 'Pintura', active: true),
];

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
    districts: [District(code: 'MOZ.007.001', name: 'Bilene')],
  ),
];

ProviderProfile profile({
  String? headline = 'Canalizador de confiança',
  String bio = 'Dez anos de experiência em Maputo.',
  List<String> categoryNames = const ['Canalização'],
  List<ProviderZone> zones = const [
    ProviderZone(regionCode: 'MOZ.011.001', label: 'KaMpfumo'),
  ],
  List<String> photos = const [],
  bool? verified = true,
}) => ProviderProfile(
  id: 'p1',
  displayName: 'Ana Machava',
  headline: headline,
  ratingAvg: 4.6,
  ratingCount: 12,
  verified: verified,
  bio: bio,
  categoryNames: categoryNames,
  zones: zones,
  location: const GeoPoint(lat: -25.96, lon: 32.57),
  ratingDistribution: const RatingDistribution(
    fiveStars: 8,
    fourStars: 3,
    threeStars: 1,
    twoStars: 0,
    oneStar: 0,
  ),
  portfolioImageUrls: photos,
  memberSince: DateTime.utc(2025, 3, 1),
);

UploadTarget target(String imageId) => UploadTarget(
  imageId: imageId,
  uploadUrl: 'https://storage.example/$imageId',
  headers: const {'Content-Type': 'image/jpeg'},
  expiresAt: DateTime.utc(2100),
  maxSizeBytes: 5 * 1024 * 1024,
);

PickedPhoto pickedPhoto() => PickedPhoto(
  bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
  contentType: 'image/jpeg',
  fileName: 'obra.jpg',
);

/// Servidor falso do editor: devolve [profile] e ecoa o `PUT`.
MockApi apiWith({ProviderProfile? mine}) {
  final api = MockApi();
  when(api.getMyProviderProfile).thenAnswer((_) async => mine ?? profile());
  when(() => api.listCategories()).thenAnswer((_) async => categories);
  when(api.listRegions).thenAnswer((_) async => provinces);
  return api;
}

List<Override> overridesFor(
  MockApi api, {
  MockUploader? uploader,
  FakePicker? picker,
}) => [
  serviMatchApiProvider.overrideWithValue(api),
  signedUploaderProvider.overrideWithValue(uploader ?? MockUploader()),
  portfolioPhotoPickerProvider.overrideWithValue(picker ?? FakePicker()),
  isOnlineProvider.overrideWithValue(true),
];
