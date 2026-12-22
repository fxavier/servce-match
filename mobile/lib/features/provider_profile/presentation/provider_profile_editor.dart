import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../data/portfolio_photo_picker.dart';
import '../data/provider_profile_repository.dart';
import '../domain/editor_state.dart';

const _uuid = Uuid();

/// Estado e ações do editor. O plano nunca é calculado aqui: o servidor
/// responde `422` com o motivo (limite de categorias, distritos ou fotos) e
/// a UI mostra-o tal como vem.
class ProviderProfileEditor extends AutoDisposeAsyncNotifier<EditorState> {
  bool _disposed = false;

  /// `Idempotency-Key` da intenção "guardar" em curso: criada à primeira
  /// tentativa, reutilizada em cada retry (rede, timeout), descartada com
  /// uma resposta definitiva do servidor ou quando o conteúdo muda.
  String? _saveKey;

  @override
  Future<EditorState> build() async {
    ref.onDispose(() => _disposed = true);
    final repo = ref.read(providerProfileRepositoryProvider);
    final results = await Future.wait<Object>([
      repo.getMine(),
      repo.listCategories(),
      repo.listRegions(),
    ]);
    return _fromProfile(
      results[0] as ProviderProfile,
      results[1] as List<Category>,
      results[2] as List<Province>,
    );
  }

  /// O contrato devolve `categoryNames` (não os IDs): casa-se por nome com o
  /// catálogo. Melhor esforço — ver o relatório de lacunas do contrato.
  EditorState _fromProfile(
    ProviderProfile profile,
    List<Category> categories,
    List<Province> provinces,
  ) {
    final categoryIds = {
      for (final c in categories)
        if (profile.categoryNames.contains(c.name)) c.id,
    };
    final regionCodes = {for (final z in profile.zones) z.regionCode};
    final photos = [
      for (final url in profile.portfolioImageUrls)
        PortfolioPhoto(
          localId: _uuid.v4(),
          status: PhotoStatus.existing,
          url: url,
        ),
    ];
    final headline = profile.headline?.trim() ?? '';
    final bio = profile.bio.trim();
    return EditorState(
      profile: profile,
      categories: categories,
      provinces: provinces,
      zoneLabels: {for (final z in profile.zones) z.regionCode: z.label},
      headline: headline,
      bio: bio,
      categoryIds: categoryIds,
      regionCodes: regionCodes,
      photos: photos,
      baseline: EditorBaseline(
        headline: headline,
        bio: bio,
        categoryIds: categoryIds,
        regionCodes: regionCodes,
        photoKeys: [for (final p in photos) p.contentKey],
      ),
    );
  }

  EditorState? get _current => state.valueOrNull;

  void _edit(EditorState Function(EditorState s) change) {
    final s = _current;
    if (s == null) return;
    _saveKey = null; // outro conteúdo = outra intenção
    state = AsyncData(
      change(s).copyWith(
        saved: false,
        clearSaveError: true,
        pickFailed: false,
        headlineMissing: false,
      ),
    );
  }

  void setHeadline(String value) => _edit((s) => s.copyWith(headline: value));

  void setBio(String value) => _edit((s) => s.copyWith(bio: value));

  void setCategories(Set<String> ids) =>
      _edit((s) => s.copyWith(categoryIds: ids));

  void setRegions(Set<String> codes) =>
      _edit((s) => s.copyWith(regionCodes: codes));

  void removePhoto(String localId) => _edit(
    (s) => s.copyWith(
      photos: [
        for (final p in s.photos)
          if (p.localId != localId) p,
      ],
    ),
  );

  Future<void> addPhoto() async {
    final picker = ref.read(portfolioPhotoPickerProvider);
    PickedPhoto? picked;
    try {
      picked = await picker.pick();
    } on PlatformException {
      _setIfLoaded((s) => s.copyWith(pickFailed: true));
      return;
    }
    if (picked == null || _disposed) return;
    final photo = PortfolioPhoto(
      localId: _uuid.v4(),
      status: PhotoStatus.uploading,
      bytes: picked.bytes,
      fileName: picked.fileName,
      contentType: picked.contentType,
    );
    _edit((s) => s.copyWith(photos: [...s.photos, photo]));
    await _upload(photo.localId);
  }

  /// Retry de um envio falhado: novo `POST /v1/uploads` (novo alvo e nova
  /// chave), nunca o alvo anterior.
  Future<void> retryPhoto(String localId) async {
    _replacePhoto(
      localId,
      (p) => p.copyWith(status: PhotoStatus.uploading, clearError: true),
    );
    await _upload(localId);
  }

  Future<void> _upload(String localId) async {
    final photo =
        _current?.photos.where((p) => p.localId == localId).firstOrNull;
    if (photo == null || photo.bytes == null) return;
    try {
      final imageId = await ref
          .read(providerProfileRepositoryProvider)
          .uploadPortfolioPhoto(
            bytes: photo.bytes!,
            contentType: photo.contentType ?? 'image/jpeg',
            fileName: photo.fileName,
            idempotencyKey: _uuid.v4(),
          );
      _replacePhoto(
        localId,
        (p) => p.copyWith(status: PhotoStatus.uploaded, imageId: imageId),
      );
    } catch (e) {
      _replacePhoto(
        localId,
        (p) => p.copyWith(status: PhotoStatus.failed, error: e),
      );
    }
  }

  void _replacePhoto(
    String localId,
    PortfolioPhoto Function(PortfolioPhoto) f,
  ) {
    _setIfLoaded(
      (s) => s.copyWith(
        photos: [for (final p in s.photos) p.localId == localId ? f(p) : p],
      ),
    );
  }

  void _setIfLoaded(EditorState Function(EditorState s) f) {
    final s = _current;
    if (s == null || _disposed) return;
    state = AsyncData(f(s));
  }

  /// `PUT /v1/providers/me` (substituição total). Falhas ficam em
  /// [EditorState.saveError] para a UI as mostrar junto do botão.
  Future<bool> save() async {
    final s = _current;
    if (s == null || !s.canSave) return false;
    if (s.headline.trim().isEmpty) {
      state = AsyncData(s.copyWith(headlineMissing: true));
      return false;
    }
    final key = _saveKey ??= _uuid.v4();
    state = AsyncData(
      s.copyWith(saving: true, clearSaveError: true, saved: false),
    );
    try {
      final bio = s.bio.trim();
      final profile = await ref
          .read(providerProfileRepositoryProvider)
          .update(
            UpdateProviderProfile(
              headline: s.headline.trim(),
              bio: bio.isEmpty ? null : bio,
              categoryIds: s.categoryIds.toList(),
              regionCodes: s.regionCodes.toList(),
              portfolioImageIds: s.photoIdsToSend,
            ),
            idempotencyKey: key,
          );
      _saveKey = null;
      if (_disposed) return true;
      final fresh = _fromProfile(profile, s.categories, s.provinces);
      state = AsyncData(fresh.copyWith(saved: true));
      return true;
    } catch (e) {
      final cause = unwrapAppException(e);
      // Resposta definitiva do servidor (4xx/5xx): a intenção acabou. Sem
      // rede ou resposta ilegível: o retry reutiliza a chave.
      if (cause is ServerProblemException) _saveKey = null;
      _setIfLoaded((c) => c.copyWith(saving: false, saveError: e));
      return false;
    }
  }
}

final providerProfileEditorProvider =
    AutoDisposeAsyncNotifierProvider<ProviderProfileEditor, EditorState>(
      ProviderProfileEditor.new,
    );
