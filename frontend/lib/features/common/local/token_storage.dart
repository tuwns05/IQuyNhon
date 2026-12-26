import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../constants/constants.dart';

part 'token_storage.g.dart';

@Riverpod(keepAlive: true)
TokenStorage tokenStorage(Ref ref) {
  return const TokenStorage(FlutterSecureStorage());
}

class TokenStorage {
  const TokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  Future<String?> getAccessToken() {
    return _storage.read(key: Constants.accessTokenKey);
  }

  Future<void> saveAccessToken(String token) {
    return _storage.write(key: Constants.accessTokenKey, value: token);
  }

  Future<String?> getRefreshToken() {
    return _storage.read(key: Constants.refreshTokenKey);
  }

  Future<void> saveRefreshToken(String token) {
    return _storage.write(key: Constants.refreshTokenKey, value: token);
  }

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await saveAccessToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await saveRefreshToken(refreshToken);
    }
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: Constants.accessTokenKey);
    await _storage.delete(key: Constants.refreshTokenKey);
  }
}
