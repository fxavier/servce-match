import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:mobile/core/network/signed_upload.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder({this.status = 200, this.error});
  final int status;
  final DioExceptionType? error;
  RequestOptions? seen;
  List<int> sentBody = const [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen = options;
    if (requestStream != null) {
      sentBody = [for (final chunk in await requestStream.toList()) ...chunk];
    }
    if (error != null) {
      throw DioException(requestOptions: options, type: error!);
    }
    return ResponseBody.fromString('', status);
  }

  @override
  void close({bool force = false}) {}
}

/// Antes do `expiresAt` dos alvos de teste (2026-03-01).
DateTime _before() => DateTime.utc(2026, 2, 1);

UploadTarget _target() => UploadTarget(
  imageId: 'img-1',
  uploadUrl: 'https://storage.example/bucket/obj?X-Sig=abc',
  headers: const {'Content-Type': 'image/jpeg', 'Content-Length': '3'},
  expiresAt: DateTime.utc(2026, 3, 1),
);

void main() {
  test('PUT ao URL assinado só com os cabeçalhos do alvo, sem Authorization',
      () async {
    final adapter = _Recorder();
    final id = await SignedUploader(adapter: adapter, now: _before).upload(
      _target(),
      Uint8List.fromList([1, 2, 3]),
    );

    expect(id, 'img-1');
    final request = adapter.seen!;
    expect(request.method, 'PUT');
    expect(
      request.uri.toString(),
      'https://storage.example/bucket/obj?X-Sig=abc',
    );
    final names = request.headers.keys.map((k) => k.toLowerCase()).toSet();
    expect(names, {'content-type', 'content-length'});
    expect(request.headers['Content-Type'], 'image/jpeg');
    expect(request.headers['Content-Length'], '3');
    expect(adapter.sentBody, [1, 2, 3]);
  });

  test('o Dio do upload não tem URL base nem interceptor de autenticação', () {
    final dio = SignedUploader().dio;
    expect(dio.options.baseUrl, isEmpty);
    expect(dio.interceptors.whereType<AuthInterceptor>(), isEmpty);
  });

  test('storage recusa (403) -> UnexpectedApiException com o código', () async {
    final uploader = SignedUploader(
      adapter: _Recorder(status: 403),
      now: _before,
    );
    await expectLater(
      uploader.upload(_target(), Uint8List(3)),
      throwsA(
        isA<UnexpectedApiException>().having(
          (e) => e.statusCode,
          'statusCode',
          403,
        ),
      ),
    );
  });

  test('sem rede -> OfflineException', () async {
    final uploader = SignedUploader(
      adapter: _Recorder(error: DioExceptionType.connectionError),
      now: _before,
    );
    await expectLater(
      uploader.upload(_target(), Uint8List(3)),
      throwsA(isA<OfflineException>()),
    );
  });

  UploadTarget target({DateTime? expiresAt, int? max}) => UploadTarget(
    imageId: 'img-1',
    uploadUrl: 'https://storage.example/o',
    headers: const {'Content-Type': 'image/jpeg'},
    expiresAt: expiresAt ?? DateTime.utc(2026, 3, 1, 12),
    maxSizeBytes: max,
  );
  final now = DateTime.utc(2026, 3, 1, 10);

  test('URL expirado: falha antes de qualquer pedido', () async {
    final adapter = _Recorder();
    final uploader = SignedUploader(adapter: adapter, now: () => now);
    await expectLater(
      uploader.upload(
        target(expiresAt: now.subtract(const Duration(seconds: 1))),
        Uint8List(3),
      ),
      throwsA(
        isA<UploadRejectedException>().having(
          (e) => e.reason,
          'reason',
          UploadRejection.expired,
        ),
      ),
    );
    expect(adapter.seen, isNull);
  });

  test('ficheiro acima de maxSizeBytes: falha antes de qualquer pedido', () async {
    final adapter = _Recorder();
    final uploader = SignedUploader(adapter: adapter, now: () => now);
    await expectLater(
      uploader.upload(target(max: 2), Uint8List(3)),
      throwsA(
        isA<UploadRejectedException>().having(
          (e) => e.reason,
          'reason',
          UploadRejection.tooLarge,
        ),
      ),
    );
    expect(adapter.seen, isNull);
  });

  test('dentro do prazo e do limite: envia (e maxSizeBytes ausente não limita)',
      () async {
    final adapter = _Recorder();
    final uploader = SignedUploader(adapter: adapter, now: () => now);
    expect(await uploader.upload(target(max: 3), Uint8List(3)), 'img-1');
    expect(await uploader.upload(target(), Uint8List(9999)), 'img-1');
    expect(adapter.seen, isNotNull);
  });
}
