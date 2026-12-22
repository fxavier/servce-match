/// O utilizador cancelou o fluxo no *system browser*
/// (`ASWebAuthenticationSession`/Custom Tabs).
class AuthCancelledException implements Exception {
  const AuthCancelledException();
}

/// Falhou a autenticação, ou a sessão guardada já não serve (refresh token
/// revogado/expirado). Numa renovação **apaga** a sessão do dispositivo, por
/// isso nunca representa uma falha de rede ou do servidor.
class AuthFailedException implements Exception {
  const AuthFailedException(this.message);

  final String message;

  @override
  String toString() => 'AuthFailedException: $message';
}

/// O registo foi aceite mas não foi possível entrar com as mesmas credenciais.
/// O servidor não diz porquê (o email pode já ter conta), e a app também não
/// pode sugerir uma coisa nem outra (CLAUDE.md §4, enumeração).
class RegisterSignInException implements Exception {
  const RegisterSignInException();
}
