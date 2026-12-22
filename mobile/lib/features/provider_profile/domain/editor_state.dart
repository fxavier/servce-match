import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable, listEquals, setEquals;

import '../../../core/network/generated/models/models.dart';

enum PhotoStatus {
  /// Já no perfil do servidor (só temos o URL, sem `imageId`).
  existing,
  uploading,

  /// Enviada; [PortfolioPhoto.imageId] vai no `PUT`.
  uploaded,
  failed,
}

/// Uma foto do portefólio no editor.
@immutable
class PortfolioPhoto {
  const PortfolioPhoto({
    required this.localId,
    required this.status,
    this.url,
    this.imageId,
    this.bytes,
    this.fileName,
    this.contentType,
    this.error,
  });

  /// Identifica o item na lista (estável entre tentativas de envio).
  final String localId;
  final PhotoStatus status;
  final String? url;
  final String? imageId;
  final Uint8List? bytes;
  final String? fileName;
  final String? contentType;

  /// Último erro de envio (para [PhotoStatus.failed]).
  final Object? error;

  /// Identidade de conteúdo para comparar com o estado gravado.
  String get contentKey => switch (status) {
    PhotoStatus.existing => 'u:$url',
    PhotoStatus.uploaded => 'i:$imageId',
    _ => 'l:$localId',
  };

  PortfolioPhoto copyWith({
    PhotoStatus? status,
    String? imageId,
    Object? error,
    bool clearError = false,
  }) => PortfolioPhoto(
    localId: localId,
    status: status ?? this.status,
    url: url,
    imageId: imageId ?? this.imageId,
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
    error: clearError ? null : error ?? this.error,
  );
}

/// Estado do editor do perfil do prestador. Os IDs de categoria derivam de
/// `categoryNames` por nome (o contrato não devolve os IDs) — ver
/// `ProviderProfileEditor`.
@immutable
class EditorState {
  const EditorState({
    required this.profile,
    required this.categories,
    required this.provinces,
    required this.zoneLabels,
    this.unmatchedCategories = const [],
    required this.headline,
    required this.bio,
    required this.categoryIds,
    required this.regionCodes,
    required this.photos,
    required this.baseline,
    this.saving = false,
    this.saveError,
    this.saved = false,
    this.pickFailed = false,
    this.unsupportedPhoto = false,
    this.headlineMissing = false,
  });

  /// O que o servidor devolveu por último (estado de verificação, etc.).
  final ProviderProfile profile;
  final List<Category> categories;
  final List<Province> provinces;

  /// Rótulos dos distritos já gravados (recurso se a lista de regiões não
  /// os trouxer).
  final Map<String, String> zoneLabels;

  /// Nomes em `categoryNames` que o catálogo (`GET /v1/categories`, só
  /// ativas e de topo) não tem: não se conseguem reenviar, logo o `PUT`
  /// remove-os. Avisa-se antes de guardar.
  final List<String> unmatchedCategories;
  final String headline;
  final String bio;
  final Set<String> categoryIds;
  final Set<String> regionCodes;
  final List<PortfolioPhoto> photos;
  final EditorBaseline baseline;
  final bool saving;

  /// Erro do último `PUT` (422 de limite do plano incluído): mostra-se com
  /// `problemMessage`.
  final Object? saveError;
  final bool saved;
  final bool pickFailed;

  /// A foto escolhida não é JPEG, PNG nem WebP (verificado pelos bytes).
  final bool unsupportedPhoto;

  /// Tentou guardar sem frase de destaque (mostra o erro no campo).
  final bool headlineMissing;

  bool get hasUploading => photos.any((p) => p.status == PhotoStatus.uploading);
  bool get hasFailedPhoto => photos.any((p) => p.status == PhotoStatus.failed);
  int get existingPhotoCount =>
      photos.where((p) => p.status == PhotoStatus.existing).length;

  List<String> get photoIdsToSend => [
    for (final p in photos)
      if (p.status == PhotoStatus.uploaded) p.imageId!,
  ];

  bool get dirty =>
      headline.trim() != baseline.headline ||
      bio.trim() != baseline.bio ||
      !setEquals(categoryIds, baseline.categoryIds) ||
      !setEquals(regionCodes, baseline.regionCodes) ||
      !listEquals([for (final p in photos) p.contentKey], baseline.photoKeys);

  bool get canSave => !saving && !hasUploading && !hasFailedPhoto;

  EditorState copyWith({
    ProviderProfile? profile,
    Map<String, String>? zoneLabels,
    String? headline,
    String? bio,
    Set<String>? categoryIds,
    Set<String>? regionCodes,
    List<PortfolioPhoto>? photos,
    EditorBaseline? baseline,
    bool? saving,
    Object? saveError,
    bool clearSaveError = false,
    bool? saved,
    bool? pickFailed,
    bool? unsupportedPhoto,
    bool? headlineMissing,
  }) => EditorState(
    profile: profile ?? this.profile,
    categories: categories,
    provinces: provinces,
    zoneLabels: zoneLabels ?? this.zoneLabels,
    unmatchedCategories: unmatchedCategories,
    headline: headline ?? this.headline,
    bio: bio ?? this.bio,
    categoryIds: categoryIds ?? this.categoryIds,
    regionCodes: regionCodes ?? this.regionCodes,
    photos: photos ?? this.photos,
    baseline: baseline ?? this.baseline,
    saving: saving ?? this.saving,
    saveError: clearSaveError ? null : saveError ?? this.saveError,
    saved: saved ?? this.saved,
    pickFailed: pickFailed ?? this.pickFailed,
    unsupportedPhoto: unsupportedPhoto ?? this.unsupportedPhoto,
    headlineMissing: headlineMissing ?? this.headlineMissing,
  );
}

/// Valores gravados no servidor, para saber se há alterações por guardar.
@immutable
class EditorBaseline {
  const EditorBaseline({
    required this.headline,
    required this.bio,
    required this.categoryIds,
    required this.regionCodes,
    required this.photoKeys,
  });

  final String headline;
  final String bio;
  final Set<String> categoryIds;
  final Set<String> regionCodes;
  final List<String> photoKeys;
}
