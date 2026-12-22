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
    final id = await SignedUploader(adapter: adapter).upload(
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
    final uploader = SignedUploader(adapter: _Recorder(status: 403));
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
    );
    await expectLater(
      uploader.upload(_target(), Uint8List(3)),
      throwsA(isA<OfflineException>()),
    );
  });
}
