import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_exception.dart';
import 'generated/models/models.dart';
import 'interceptors/error_interceptor.dart';

/// Envia um ficheiro para o URL pré-assinado devolvido por
/// `POST /v1/uploads` (`createUpload`).
///
/// Usa um [Dio] **próprio**: sem URL base e **sem** o `AuthInterceptor`, para
/// que o *bearer token* da API nunca seja enviado ao object storage (o
/// destino é outro domínio e a autorização vai na assinatura do URL). Os
/// cabeçalhos do `PUT` são exatamente [UploadTarget.headers] — enviar um
/// conjunto diferente invalida a assinatura.
class SignedUploader {
  /// [adapter] só serve para testes (rede falsa); a configuração do [Dio]
  /// (sem URL base, sem `AuthInterceptor`) é sempre a mesma.
  SignedUploader({HttpClientAdapter? adapter}) : _dio = _newDio(adapter);

  final Dio _dio;

  /// O [Dio] usado no `PUT`, exposto para os testes verificarem que não tem
  /// URL base nem interceptor de autenticação.
  @visibleForTesting
  Dio get dio => _dio;

  static Dio _newDio(HttpClientAdapter? adapter) {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(minutes: 2),
        receiveTimeout: const Duration(seconds: 30),
      ),
    )..interceptors.add(ErrorInterceptor());
    if (adapter != null) dio.httpClientAdapter = adapter;
    return dio;
  }

  /// Faz o `PUT` de [bytes] e devolve o `imageId` a referenciar no recurso
  /// final. Falha logo, sem pedido, com [UploadRejectedException] se [bytes]
  /// excede `maxSizeBytes`; lança [OfflineException] sem rede e
  /// [UnexpectedApiException] (com `statusCode`) se o storage recusar — inclui
  /// URL expirado: o relógio do dispositivo não é autoridade para isso.
  Future<String> upload(UploadTarget target, Uint8List bytes) async {
    final max = target.maxSizeBytes;
    if (max != null && bytes.length > max) {
      throw UploadRejectedException(maxSizeBytes: max);
    }
    try {
      await _dio.putUri<void>(
        Uri.parse(target.uploadUrl),
        data: bytes,
        options: Options(
          headers: Map<String, Object>.of(target.headers),
          responseType: ResponseType.plain,
        ),
      );
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
    return target.imageId;
  }
}

final signedUploaderProvider = Provider<SignedUploader>(
  (ref) => SignedUploader(),
);
