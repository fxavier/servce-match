import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_environment.dart';
import 'auth_exceptions.dart';
import 'auth_repository.dart';
import 'models/auth_session.dart';
import 'models/auth_state.dart';
import 'models/user_role.dart';

/// Orquestra a sessão da app e serve de ponte para o interceptor HTTP
/// (`core/network`): garante sempre um *access token* fresco, com o
/// *refresh* serializado — pedidos concorrentes esperam pelo mesmo
/// `Future` em vez de disparar vários refreshes (ver skill
/// flutter-feature-slice, secção "Rede").
class AuthController extends Notifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Completer<String?>? _refreshing;

  /// Há sessão guardada, mas no arranque não houve rede para a renovar: o
  /// próximo pedido volta a tentar.
  bool _restorePending = false;

  Future<void> _queue = Future.value();

  /// Uma operação de cada vez sobre a sessão guardada. Uma renovação que
  /// acabasse a meio de um logout ou registo repunha (ou apagava) a sessão
  /// errada.
  Future<T> _exclusive<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Entra com [operation]. Entretanto não se tenta recuperar a sessão
  /// anterior: os pedidos seguem como visitante em vez de esperar.
  Future<void> _signIn(Future<AuthSession> Function() operation) =>
      _exclusive(() async {
        final pending = _restorePending;
        _restorePending = false;
        try {
          state = _authenticated(await operation());
        } catch (_) {
          _restorePending = pending;
          rethrow;
        }
      });

  @override
  AuthState build() {
    // O arranque não pode bloquear a construção do widget tree: começa em
    // `unknown` e resolve-se assim que o secure storage responder.
    Future.microtask(restoreSession);
    return const AuthState.unknown();
  }

  /// Partilha o *single flight* com os pedidos HTTP do arranque: duas
  /// renovações com o mesmo *refresh token* terminam a sessão (ADR-0021 D6).
  Future<void> restoreSession() => _refreshSingleFlight();

  /// Entra com email e password (ADR-0021). As falhas são lançadas para o
  /// formulário as explicar; o estado da sessão não muda.
  Future<void> loginWithPassword({
    required String email,
    required String password,
  }) => _signIn(
    () => _repo.loginWithPassword(email: email, password: password),
  );

  /// Entra pelo browser do sistema (RFC 8252).
  Future<void> login() async {
    try {
      await _signIn(_repo.login);
    } on AuthCancelledException {
      state = const AuthState.unauthenticated(
        reason: AuthUnauthenticatedReason.cancelledByUser,
      );
    } on AuthFailedException {
      state = const AuthState.unauthenticated(
        reason: AuthUnauthenticatedReason.error,
      );
    }
  }

  /// Cria a conta e entra (ADR-0021). As falhas são lançadas para o
  /// formulário as explicar; o estado da sessão não muda.
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) => _signIn(
    () => _repo.register(
      name: name,
      email: email,
      password: password,
      role: role,
    ),
  );

  Future<void> logout() async {
    // Sai já do ecrã; uma renovação em curso acaba primeiro, para se revogar
    // e apagar o *refresh token* mais recente.
    state = const AuthState.unauthenticated(
      reason: AuthUnauthenticatedReason.loggedOut,
    );
    await _exclusive(_repo.logout);
  }

  /// Usado pelo interceptor de autenticação antes de cada pedido: devolve
  /// um *access token* válido, renovando-o se estiver perto de expirar.
  Future<String?> ensureFreshAccessToken() async {
    final current = state;
    if (current is AuthStateAuthenticated) {
      final expiresSoon = current.accessTokenExpiry
          .isBefore(DateTime.now().add(const Duration(seconds: 30)));
      if (!expiresSoon) return current.accessToken;
    } else if (current is! AuthStateUnknown && !_restorePending) {
      return null;
    }
    return _refreshSingleFlight();
  }

  /// Usado pelo interceptor depois de um `401`: o *access token* em
  /// memória parecia válido pela data de expiração mas o servidor
  /// rejeitou-o na mesma (relógio dessincronizado, revogação). Tenta
  /// renovar **uma vez**; se falhar, termina a sessão.
  Future<String?> forceRefresh() => _refreshSingleFlight();

  Future<String?> _refreshSingleFlight() {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<String?>();
    _refreshing = completer;
    _exclusive(_doRefresh).then(completer.complete, onError: completer.completeError);
    completer.future.whenComplete(() => _refreshing = null);
    return completer.future;
  }

  /// Terminou-se a sessão (ou nunca houve): não há nada a renovar.
  bool get _signedOut => state is AuthStateUnauthenticated && !_restorePending;

  Future<String?> _doRefresh() async {
    if (_signedOut) return null;
    try {
      final session = await _repo.restoreSession();
      // Logout a meio: o estado já mudou e o storage é limpo a seguir.
      if (_signedOut) return null;
      if (session == null) {
        _restorePending = false;
        state = AuthState.unauthenticated(
          reason:
              state is AuthStateUnknown
                  ? AuthUnauthenticatedReason.loggedOut
                  : AuthUnauthenticatedReason.sessionExpired,
        );
        return null;
      }
      state = _authenticated(session);
      return session.accessToken;
    } catch (_) {
      // Falha temporária: a sessão continua guardada. Quem está dentro fica
      // dentro; no arranque entra-se como visitante até haver rede.
      if (state is! AuthStateAuthenticated && !_signedOut) {
        _restorePending = true;
        state = const AuthState.unauthenticated(
          reason: AuthUnauthenticatedReason.error,
        );
      }
      return null;
    }
  }

  AuthState _authenticated(AuthSession session) {
    _restorePending = false;
    return AuthState.authenticated(
      user: session.user,
      accessToken: session.accessToken,
      accessTokenExpiry: session.accessTokenExpiry,
    );
  }
}

final appEnvironmentProvider = Provider<AppEnvironment>(
  (ref) => AppEnvironment.fromDartDefines(),
);

/// Implementação real por omissão; os testes sobrepõem este provider com
/// um `AuthRepository` de teste (`ProviderScope(overrides: [...])`).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppAuthRepository(environment: ref.watch(appEnvironmentProvider)),
);

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
