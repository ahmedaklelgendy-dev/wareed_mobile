import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<String?> readRefresh();
  Future<void> writeRefresh(String? token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  static const _key = 'api_token';
  static const _refreshKey = 'api_refresh_token';
  final FlutterSecureStorage _storage;
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<String?> readRefresh() => _storage.read(key: _refreshKey);
  @override
  Future<void> writeRefresh(String? token) => token == null
      ? _storage.delete(key: _refreshKey)
      : _storage.write(key: _refreshKey, value: token);
  @override
  Future<void> clear() async {
    // Logout clears all cache: delete every secure-storage entry, not just
    // the two token keys, so nothing from the previous session survives.
    await _storage.deleteAll();
  }
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._token, this._refreshToken]);
  String? _token;
  String? _refreshToken;
  @override
  Future<String?> read() async => _token;
  @override
  Future<void> write(String token) async => _token = token;
  @override
  Future<String?> readRefresh() async => _refreshToken;
  @override
  Future<void> writeRefresh(String? token) async => _refreshToken = token;
  @override
  Future<void> clear() async {
    _token = null;
    _refreshToken = null;
  }
}
