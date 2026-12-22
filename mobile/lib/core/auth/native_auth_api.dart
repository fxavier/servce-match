import 'package:dio/dio.dart';

import '../config/app_environment.dart';
import '../network/app_exception.dart';
import '../network/interceptors/correlation_interceptor.dart';
import '../network/interceptors/error_interceptor.dart';
import 'models/user_role.dart';

typedef NativeTokens =
    ({String accessToken, String refreshToken, Duration expiresIn});

/// Cliente de `/auth/native/**` no BFF (ADR-0021, `docs/api/bff-native.yaml`).
///
/// Tem o seu próprio [Dio]: por aqui passam a password e o *refresh token*,
/// que não podem chegar ao logger nem aos interceptores da API. Lança sempre
/// [AppException].
class NativeAuthApi {
  NativeAuthApi(this._baseUrl, {HttpClientAdapter? adapter})
    : _dio = Dio(
        BaseOptions(
          baseUrl: '$_baseUrl/auth/native',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          contentType: Headers.jsonContentType,
        ),
      )..interceptors.addAll([CorrelationInterceptor(), ErrorInterceptor()]) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final String _baseUrl;
  final Dio _dio;

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) => _post('/register', {
    'name': name,
    'email': email,
    'password': password,
    'role': role.name.toUpperCase(),
  });

  Future<NativeTokens> login({
    required String email,
    required String password,
  }) async =>
      _tokens(await _post('/login', {'email': email, 'password': password}));

  Future<NativeTokens> refresh(String refreshToken) async =>
      _tokens(await _post('/refresh', {'refreshToken': refreshToken}));

  Future<void> logout(String refreshToken) =>
      _post('/logout', {'refreshToken': refreshToken});

  Future<Object?> _post(String path, Map<String, String> body) async {
    if (!AppEnvironment.isAllowedBffUrl(_baseUrl)) {
      throw const UnexpectedApiException('BFF_BASE_URL tem de ser https.');
    }
    try {
      return (await _dio.post<Object?>(path, data: body)).data;
    } on DioException catch (e) {
      throw unwrapAppException(e);
    }
  }

  NativeTokens _tokens(Object? body) => switch (body) {
    {
      'accessToken': final String accessToken,
      'refreshToken': final String refreshToken,
      'expiresIn': final int expiresIn,
    } =>
      (
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresIn: Duration(seconds: expiresIn),
      ),
    _ => throw const UnexpectedApiException('Resposta sem tokens.'),
  };
}
