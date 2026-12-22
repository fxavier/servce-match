import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/signed_upload.dart';

/// Operações do contrato usadas pelo editor do perfil do prestador, sobre o
/// cliente gerado.
class ProviderProfileRepository {
  ProviderProfileRepository(this._ref);

  final Ref _ref;

  Future<ProviderProfile> getMine() =>
      _ref.read(serviMatchApiProvider).getMyProviderProfile();

  Future<List<Category>> listCategories() =>
      _ref.read(serviMatchApiProvider).listCategories();

  Future<List<Province>> listRegions() =>
      _ref.read(serviMatchApiProvider).listRegions();

  Future<ProviderProfile> update(
    UpdateProviderProfile body, {
    required String idempotencyKey,
  }) => _ref
      .read(serviMatchApiProvider)
      .updateMyProviderProfile(body, idempotencyKey: idempotencyKey);

  /// Pede um alvo **novo** (`POST /v1/uploads`) e envia os bytes para o URL
  /// pré-assinado. Cada tentativa tem a sua `Idempotency-Key`: um retry tem
  /// de obter outro alvo, nunca reutilizar um possivelmente expirado.
  /// Devolve o `imageId` a referenciar em `portfolioImageIds`.
  Future<String> uploadPortfolioPhoto({
    required Uint8List bytes,
    required String contentType,
    String? fileName,
    required String idempotencyKey,
  }) async {
    final target = await _ref
        .read(serviMatchApiProvider)
        .createUpload(
          CreateUpload(
            purpose: UploadPurpose.providerPortfolio,
            fileName: fileName,
            contentType: contentType,
            contentLength: bytes.length,
          ),
          idempotencyKey: idempotencyKey,
        );
    return _ref.read(signedUploaderProvider).upload(target, bytes);
  }
}

final providerProfileRepositoryProvider = Provider<ProviderProfileRepository>(
  (ref) => ProviderProfileRepository(ref),
);
