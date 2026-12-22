import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/auth_exceptions.dart';
import 'package:mobile/core/auth/auth_repository.dart';
import 'package:mobile/core/auth/models/auth_session.dart';
import 'package:mobile/core/auth/models/user_role.dart';
import 'package:mobile/core/auth/native_auth_api.dart';
import 'package:mobile/core/auth/token_storage.dart';
import 'package:mobile/core/config/app_environment.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppAuth extends Mock implements FlutterAppAuth {}

/// BFF falso: responde por caminho e regista os pedidos.
class _Bff implements HttpClientAdapter {
  final calls = <(String, Map<String, dynamic>)>[];
  final replies = <String, (int, Object?)>{};
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path.split('/').last;
    calls.add((path, options.data as Map<String, dynamic>));
    expect(options.uri.path, startsWith('/auth/native/'));
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body) = replies[path]!;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [
          status >= 400 ? 'application/problem+json' : 'application/json',
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(int, Object?) _problem(int status, String type) => (
  status,
  {
    'type': 'https://errors.servimatch.pt/$type',
    'title': 't',
    'status': status,
  },
);

String _jwt(String role) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'none'})}.${part({
    'sub': 'u1',
    'realm_access': {
      'roles': [role],
    },
  })}.x';
}

(int, Object?) _tokens(String refreshToken) => (
  200,
  {
    'accessToken': _jwt('PROVIDER'),
    'refreshToken': refreshToken,
    'expiresIn': 300,
  },
);

void main() {
  late _MockAppAuth appAuth;
  late _Bff bff;
  late SecureTokenStorage storage;
  late AppAuthRepository repository;

  setUpAll(() {
    registerFallbackValue(TokenRequest('c', 'r', issuer: 'i'));
    registerFallbackValue(AuthorizationTokenRequest('c', 'r', issuer: 'i'));
    registerFallbackValue(EndSessionRequest(issuer: 'i'));
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    appAuth = _MockAppAuth();
    bff = _Bff();
    storage = SecureTokenStorage();
    repository = AppAuthRepository(
      environment: AppEnvironment.fromDartDefines(),
      appAuth: appAuth,
      tokenStorage: storage,
      nativeApi: NativeAuthApi('http://bff.test', adapter: bff),
    );
    bff.replies['register'] = (201, {'registered': true});
    bff.replies['login'] = _tokens('rt-1');
  });

  void failRefresh(String error) => when(() => appAuth.token(any())).thenThrow(
    FlutterAppAuthPlatformException(
      code: 'token_failed',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(error: error),
    ),
  );

  Future<AuthSession> register() => repository.register(
    name: 'Ana',
    email: 'a@b.mz',
    password: 'segredo',
    role: UserRole.provider,
  );

  test('registo entra logo e guarda a origem da sessão', () async {
    final session = await register();
    expect(session.user.roles, {UserRole.provider});
    expect(bff.calls.map((c) => c.$1), ['register', 'login']);
    expect(bff.calls.first.$2['role'], 'PROVIDER');
    expect(await storage.readRefreshToken(), 'rt-1');
    expect(await storage.isNativeSession(), isTrue);
  });

  test('entrar com password não regista e usa o caminho nativo', () async {
    await repository.loginWithPassword(email: 'a@b.mz', password: 'segredo');
    expect(bff.calls.map((c) => c.$1), ['login']);
    expect(await storage.readRefreshToken(), 'rt-1');
    expect(await storage.isNativeSession(), isTrue);
    verifyZeroInteractions(appAuth);
  });

  test('401 depois do registo é neutro e não guarda nada', () async {
    bff.replies['login'] = _problem(401, 'invalid-credentials');
    await expectLater(register(), throwsA(isA<RegisterSignInException>()));
    expect(await storage.readRefreshToken(), isNull);
  });

  test('registo recusado não tenta entrar', () async {
    bff.replies['register'] = _problem(400, 'weak-password');
    await expectLater(register(), throwsA(isA<ServerProblemException>()));
    expect(bff.calls.map((c) => c.$1), ['register']);
  });

  test('sessão nativa renova e termina pelo BFF, nunca pelo AppAuth', () async {
    await register();
    bff.replies['refresh'] = _tokens('rt-2');
    expect(await repository.restoreSession(), isNotNull);
    expect(bff.calls.last.$1, 'refresh');
    expect(bff.calls.last.$2, {'refreshToken': 'rt-1'});
    expect(await storage.readRefreshToken(), 'rt-2');

    bff.replies['logout'] = (204, null);
    await repository.logout();
    expect(bff.calls.last.$1, 'logout');
    expect(bff.calls.last.$2, {'refreshToken': 'rt-2'});
    expect(await storage.readRefreshToken(), isNull);
    expect(await storage.isNativeSession(), isFalse);
    verifyZeroInteractions(appAuth);
  });

  test('só o fim da sessão a apaga; rede e servidor em baixo não', () async {
    await register();
    bff.offline = true;
    await expectLater(
      repository.restoreSession(),
      throwsA(isA<OfflineException>()),
    );
    bff.offline = false;
    for (final (status, type) in [
      (429, 'too-many-requests'),
      (502, 'upstream-unavailable'),
      (403, 'browser-not-allowed'),
    ]) {
      bff.replies['refresh'] = _problem(status, type);
      await expectLater(
        repository.restoreSession(),
        throwsA(isA<ServerProblemException>()),
      );
    }
    expect(await storage.readRefreshToken(), 'rt-1');

    for (final (status, type) in [
      (401, 'session-expired'),
      (403, 'account-not-allowed'),
    ]) {
      await register();
      bff.replies['refresh'] = _problem(status, type);
      expect(await repository.restoreSession(), isNull);
      expect(await storage.readRefreshToken(), isNull);
    }
  });

  test('logout sem rede termina a sessão no dispositivo', () async {
    await register();
    bff.offline = true;
    await repository.logout();
    expect(await storage.readRefreshToken(), isNull);
  });

  test('entrar pelo browser repõe o caminho RFC 8252', () async {
    await register();
    when(() => appAuth.authorizeAndExchangeCode(any())).thenAnswer(
      (_) async => AuthorizationTokenResponse(
        _jwt('CUSTOMER'),
        'rt-oidc',
        DateTime.utc(2100),
        'id',
        'Bearer',
        const [],
        null,
        null,
      ),
    );
    await repository.login();
    expect(await storage.isNativeSession(), isFalse);

    bff.calls.clear();
    failRefresh('network');
    await expectLater(
      repository.restoreSession(),
      throwsA(isA<FlutterAppAuthPlatformException>()),
    );
    expect(await storage.readRefreshToken(), 'rt-oidc');
    failRefresh('invalid_grant');
    expect(await repository.restoreSession(), isNull);
    expect(await storage.readRefreshToken(), isNull);
    expect(bff.calls, isEmpty);
  });

  test('release recusa um BFF em claro', () {
    bool allowed(String url) =>
        AppEnvironment.isAllowedBffUrl(url, release: true);
    expect(allowed('http://bff.test'), isFalse);
    expect(allowed('https://bff.test'), isTrue);
  });
}
