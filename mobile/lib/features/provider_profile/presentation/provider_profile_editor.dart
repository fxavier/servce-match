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

  /// Cada `build()` (inclui refresh/invalidate) abre uma geração nova: o
  /// Riverpod reutiliza esta instância, por isso `_disposed` repõe-se aqui e
  /// as operações em voo de uma geração anterior são descartadas.
  int _gen = 0;

  bool _live(int gen) => !_disposed && gen == _gen;

  /// `Idempotency-Key` da intenção "guardar" em curso: criada à primeira
  /// tentativa, reutilizada em cada retry (rede, timeout), descartada com
  /// uma resposta definitiva do servidor ou quando o conteúdo muda.
  String? _saveKey;

  @override
  Future<EditorState> build() async {
    _disposed = false;
    _gen++;
    _saveKey = null;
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
    final known = {for (final c in categories) c.name};
    final unmatched = [
      for (final n in profile.categoryNames)
        if (!known.contains(n)) n,
    ];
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
      unmatchedCategories: unmatched,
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

  /// O estado só conta como "carregado" quando é `AsyncData` limpo: nem a
  /// recarregar, nem em erro (um `AsyncError` conserva o valor anterior,
  /// que o utilizador já descartou e não vê).
  EditorState? get loadedState {
    final v = state;
    return v is AsyncData<EditorState> && !v.isLoading && !v.hasError
        ? v.value
        : null;
  }

  /// A ÚNICA porta de edição: formulário editável, "Guardar" ativo e todas as
  /// ações (`_edit`, `addPhoto`, `retryPhoto`, `save`) só valem com o estado
  /// carregado e sem um `PUT` em curso. O ecrã lê este mesmo getter.
  bool get editable {
    final s = loadedState;
    return s != null && !s.saving;
  }

  void _edit(EditorState Function(EditorState s) change) {
    if (!editable) return;
    final s = loadedState!;
    _saveKey = null; // outro conteúdo = outra intenção
    state = AsyncData(
      change(s).copyWith(
        saved: false,
        clearSaveError: true,
        pickFailed: false,
        unsupportedPhoto: false,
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
    if (!editable) return;
    final gen = _gen;
    final picker = ref.read(portfolioPhotoPickerProvider);
    PickedPhoto? picked;
    try {
      picked = await picker.pick();
    } on PlatformException {
      if (_live(gen)) _setIfLoaded((s) => s.copyWith(pickFailed: true));
      return;
    }
    if (picked == null || !_live(gen) || !editable) return;
    final contentType = sniffImageContentType(picked.bytes);
    if (contentType == null) {
      // Formato que o contrato não admite: rejeita-se aqui, antes de qualquer
      // `POST /v1/uploads`.
      _setIfLoaded((s) => s.copyWith(unsupportedPhoto: true));
      return;
    }
    final photo = PortfolioPhoto(
      localId: _uuid.v4(),
      status: PhotoStatus.uploading,
      bytes: picked.bytes,
      fileName: picked.fileName,
      contentType: contentType,
    );
    _edit((s) => s.copyWith(photos: [...s.photos, photo]));
    await _upload(photo.localId, gen);
  }

  /// Retry de um envio falhado: novo `POST /v1/uploads` (novo alvo e nova
  /// chave), nunca o alvo anterior.
  Future<void> retryPhoto(String localId) async {
    if (!editable) return;
    final gen = _gen;
    _replacePhoto(
      localId,
      (p) => p.copyWith(status: PhotoStatus.uploading, clearError: true),
    );
    await _upload(localId, gen);
  }

  Future<void> _upload(String localId, int gen) async {
    final photo =
        loadedState?.photos.where((p) => p.localId == localId).firstOrNull;
    final contentType = photo?.contentType;
    if (photo == null || photo.bytes == null || contentType == null) return;
    try {
      final imageId = await ref
          .read(providerProfileRepositoryProvider)
          .uploadPortfolioPhoto(
            bytes: photo.bytes!,
            contentType: contentType,
            fileName: photo.fileName,
            idempotencyKey: _uuid.v4(),
          );
      if (!_live(gen)) return;
      _replacePhoto(
        localId,
        (p) => p.copyWith(status: PhotoStatus.uploaded, imageId: imageId),
      );
    } catch (e) {
      if (!_live(gen)) return;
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
    final s = loadedState;
    if (s == null || _disposed) return;
    state = AsyncData(f(s));
  }

  /// `PUT /v1/providers/me` (substituição total). Falhas ficam em
  /// [EditorState.saveError] para a UI as mostrar junto do botão.
  Future<bool> save() async {
    if (!editable) return false;
    final s = loadedState!;
    if (!s.canSave) return false;
    if (s.headline.trim().isEmpty) {
      state = AsyncData(s.copyWith(headlineMissing: true));
      return false;
    }
    final gen = _gen;
    final key = _saveKey ??= _uuid.v4();
    state = AsyncData(
      s.copyWith(saving: true, clearSaveError: true, saved: false),
    );
    try {
      // `bio` não é obrigatório no corpo, mas a substituição é total: vazio
      // envia-se como "" (sem `minLength` no contrato), nunca omitido.
      final bio = s.bio.trim();
      final profile = await ref
          .read(providerProfileRepositoryProvider)
          .update(
            UpdateProviderProfile(
              headline: s.headline.trim(),
              bio: bio,
              categoryIds: s.categoryIds.toList(),
              regionCodes: s.regionCodes.toList(),
              portfolioImageIds: s.photoIdsToSend,
            ),
            idempotencyKey: key,
          );
      if (!_live(gen)) return false;
      _saveKey = null;
      final fresh = _fromProfile(profile, s.categories, s.provinces);
      state = AsyncData(fresh.copyWith(saved: true));
      return true;
    } catch (e) {
      if (!_live(gen)) return false;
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
