import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

import '../config/app_environment.dart';
import '../network/app_exception.dart';
import 'auth_exceptions.dart';
import 'models/app_user.dart';
import 'models/auth_session.dart';
import 'models/user_role.dart';
import 'native_auth_api.dart';
import 'token_storage.dart';

/// Fronteira de autenticação da app: RFC 8252 (Authorization Code + PKCE)
/// via *system browser*, com `flutter_appauth` (ADR-0009).
///
/// **Nunca** usa `WebView` embebido — `flutter_appauth` já garante isto ao
/// delegar em `ASWebAuthenticationSession`/Custom Tabs; não há aqui
/// nenhuma dependência de `webview_flutter`.
///
/// O caminho normal é [loginWithPassword]/[register] (ADR-0021): formulário da
/// app e tokens obtidos pelo BFF; [login] é o recurso quando esse está desligado. Essas sessões renovam-se e terminam também pelo BFF.
abstract class AuthRepository {
  Future<AuthSession> login();

  /// Entra com email e password pelo BFF (ADR-0021). Lança [AppException].
  Future<AuthSession> loginWithPassword({
    required String email,
    required String password,
  });

  /// Cria a conta e entra com ela. Lança [RegisterSignInException] se o
  /// registo foi aceite mas as credenciais não servem, ou [AppException].
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });

  /// `null` se não houver sessão para restaurar (primeira utilização, ou
  /// logout anterior, sessão revogada). Lança numa falha temporária (rede,
  /// servidor): a sessão continua guardada e pode tentar-se de novo.
  Future<AuthSession?> restoreSession();

  Future<AuthSession> refresh(String refreshToken);

  Future<void> logout();
}

class AppAuthRepository implements AuthRepository {
  AppAuthRepository({
    required AppEnvironment environment,
    FlutterAppAuth? appAuth,
    SecureTokenStorage? tokenStorage,
    NativeAuthApi? nativeApi,
  }) : _env = environment,
       _appAuth = appAuth ?? const FlutterAppAuth(),
       _storage = tokenStorage ?? SecureTokenStorage(),
       _native = nativeApi ?? NativeAuthApi(environment.bffBaseUrl);

  final AppEnvironment _env;
  final FlutterAppAuth _appAuth;
  final SecureTokenStorage _storage;
  final NativeAuthApi _native;

  @override
  Future<AuthSession> login() async {
    try {
      final response = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          _env.oidcClientId,
          _env.oidcRedirectUri,
          issuer: _env.oidcIssuer,
          allowInsecureConnections: _env.allowInsecureOidc,
          scopes: _env.oidcScopes,
          // Nunca webview embebido: o plugin usa sempre o browser do
          // sistema; isto só controla partilha de cookies com a sessão
          // "normal" do browser (SSO), não o mecanismo em si.
          preferEphemeralSession: false,
        ),
      );
      return _persist(response);
    } on FlutterAppAuthUserCancelledException {
      throw const AuthCancelledException();
    } on PlatformException catch (e) {
      throw AuthFailedException(e.message ?? e.code);
    }
  }

  @override
  Future<AuthSession> loginWithPassword({
    required String email,
    required String password,
  }) async =>
      _persistNative(await _native.login(email: email, password: password));

  @override
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await _native.register(
      name: name,
      email: email,
      password: password,
      role: role,
    );
    try {
      return await loginWithPassword(email: email, password: password);
    } on ServerProblemException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        throw const RegisterSignInException();
      }
      rethrow;
    }
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final refreshToken = await _storage.readRefreshToken();
    if (refreshToken == null) return null;
    try {
      return await refresh(refreshToken);
    } on AuthFailedException {
      // Refresh token inválido/revogado/expirado: limpa e força novo login.
      await _storage.clear();
      return null;
    }
  }

  @override
  Future<AuthSession> refresh(String refreshToken) async {
    if (await _storage.isNativeSession()) return _refreshNative(refreshToken);
    try {
      final response = await _appAuth.token(
        TokenRequest(
          _env.oidcClientId,
          _env.oidcRedirectUri,
          issuer: _env.oidcIssuer,
          allowInsecureConnections: _env.allowInsecureOidc,
          refreshToken: refreshToken,
          scopes: _env.oidcScopes,
        ),
      );
      return _persist(response);
    } on FlutterAppAuthPlatformException catch (e) {
      // Só isto significa sessão terminada; sem rede, a sessão mantém-se.
      if (e.platformErrorDetails.error == 'invalid_grant') {
        throw const AuthFailedException('invalid_grant');
      }
      rethrow;
    }
  }

  Future<AuthSession> _refreshNative(String refreshToken) async {
    try {
      return await _persistNative(await _native.refresh(refreshToken));
    } on ServerProblemException catch (e) {
      const ended = {'session-expired', 'account-not-allowed'};
      if (ended.contains(e.type.split('/').last)) {
        throw AuthFailedException(e.type);
      }
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    final idToken = await _storage.readIdToken();
    final nativeToken =
        await _storage.isNativeSession()
            ? await _storage.readRefreshToken()
            : null;
    // Limpa localmente primeiro: mesmo que a revogação remota falhe (sem
    // rede), a sessão local termina — o utilizador não pode ficar "preso"
    // autenticado por causa de uma falha de rede no logout.
    await _storage.clear();
    try {
      if (nativeToken != null) {
        await _native.logout(nativeToken);
        return;
      }
      await _appAuth.endSession(
        EndSessionRequest(
          idTokenHint: idToken,
          postLogoutRedirectUrl: idToken != null ? _env.oidcRedirectUri : null,
          issuer: _env.oidcIssuer,
          allowInsecureConnections: _env.allowInsecureOidc,
        ),
      );
    } catch (_) {
      // Best-effort: o storage local já está limpo, que é o invariante que
      // importa para o dispositivo. A sessão no Keycloak expira sozinha.
    }
  }

  Future<AuthSession> _persist(TokenResponse response) async {
    final accessToken = response.accessToken;
    if (accessToken == null) {
      throw const AuthFailedException('Resposta sem access_token.');
    }
    await _storage.saveSession(
      refreshToken: response.refreshToken,
      idToken: response.idToken,
    );
    return AuthSession(
      user: _userFromAccessToken(accessToken),
      accessToken: accessToken,
      accessTokenExpiry:
          response.accessTokenExpirationDateTime ??
          JwtDecoder.getExpirationDate(accessToken),
      refreshToken: response.refreshToken,
      idToken: response.idToken,
    );
  }

  Future<AuthSession> _persistNative(NativeTokens tokens) async {
    await _storage.saveSession(
      refreshToken: tokens.refreshToken,
      idToken: null,
      native: true,
    );
    return AuthSession(
      user: _userFromAccessToken(tokens.accessToken),
      accessToken: tokens.accessToken,
      accessTokenExpiry: DateTime.now().add(tokens.expiresIn),
      refreshToken: tokens.refreshToken,
      idToken: null,
    );
  }

  AppUser _userFromAccessToken(String accessToken) {
    final claims = JwtDecoder.decode(accessToken);
    final realmAccess = claims['realm_access'];
    final rolesClaim = realmAccess is Map ? realmAccess['roles'] : null;
    final roles = <UserRole>{
      if (rolesClaim is List)
        for (final r in rolesClaim)
          if (r is String && UserRole.fromWireValue(r) != null)
            UserRole.fromWireValue(r)!,
    };
    return AppUser(
      subject: claims['sub'] as String? ?? '',
      email: claims['email'] as String?,
      displayName:
          claims['name'] as String? ?? claims['preferred_username'] as String?,
      roles: roles,
    );
  }
}
