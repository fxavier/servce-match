import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/interceptors/error_interceptor.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.retryAfter);
  final String? retryAfter;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode({
      'type': 'https://errors.servimatch.pt/conflict',
      'title': 'Conflito',
      'status': 409,
    }),
    409,
    headers: {
      Headers.contentTypeHeader: ['application/problem+json'],
      if (retryAfter != null) 'retry-after': [retryAfter!],
    },
  );

  @override
  void close({bool force = false}) {}
}

Future<ServerProblemException> _call(String? retryAfter) async {
  final dio =
      Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = _Adapter(retryAfter)
        ..interceptors.add(ErrorInterceptor());
  try {
    await dio.post('/v1/subscriptions/me/payments');
  } on DioException catch (e) {
    return e.error! as ServerProblemException;
  }
  fail('esperava DioException');
}

void main() {
  test('Retry-After em segundos é exposto no ServerProblemException', () async {
    expect((await _call('600')).retryAfter, const Duration(seconds: 600));
  });

  test('Retry-After ausente ou inválido dá null', () async {
    expect((await _call(null)).retryAfter, isNull);
    expect((await _call('amanhã')).retryAfter, isNull);
    expect((await _call('-5')).retryAfter, isNull);
  });
}
