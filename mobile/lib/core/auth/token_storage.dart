import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Armazenamento do *refresh token* (e do *id token*, usado só como
/// `id_token_hint` no logout) em Keychain (iOS) / Keystore-
/// `EncryptedSharedPreferences` (Android), via `flutter_secure_storage`.
///
/// ADR-0009: nunca em `SharedPreferences` não cifradas nem em ficheiro. O
/// *access token* **não** passa por aqui — vive só em memória, dentro do
/// `AuthState` (ver `auth_controller.dart`).
class SecureTokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const _refreshTokenKey = 'servimatch.refresh_token';
  static const _idTokenKey = 'servimatch.id_token';
  static const _nativeKey = 'servimatch.native_session';

  Future<void> saveSession({
    required String? refreshToken,
    required String? idToken,
    bool native = false,
  }) async {
    if (native) {
      await _storage.write(key: _nativeKey, value: 'true');
      await _storage.delete(key: _idTokenKey);
    } else {
      await _storage.delete(key: _nativeKey);
    }
    if (refreshToken != null) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
    if (idToken != null) {
      await _storage.write(key: _idTokenKey, value: idToken);
    }
  }

  Future<String?> readRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<String?> readIdToken() => _storage.read(key: _idTokenKey);

  /// A sessão veio de `/auth/native/**`: o *refresh token* pertence ao client
  /// do BFF, por isso renova-se e revoga-se por lá (ADR-0021 D2).
  Future<bool> isNativeSession() async =>
      await _storage.read(key: _nativeKey) != null;

  Future<void> clear() async {
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _idTokenKey);
    await _storage.delete(key: _nativeKey);
  }
}
