import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_store.dart';
import '../../domain/entities/auth_user.dart';
import '../models/auth_user_model.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this.api, this.tokens, {this.onSessionRestored});
  final ApiClient api;
  final TokenStore tokens;
  final void Function(Json user)? onSessionRestored;

  Stream<void> get sessionExpired => api.onUnauthorized;

  Future<AuthUserModel> _session(Json body) async {
    await tokens.write(body['token'] as String);
    final refresh = body['refreshToken'] as String?;
    if (refresh != null && refresh.isNotEmpty) {
      await tokens.writeRefresh(refresh);
    }
    return AuthUserModel.fromJson(body['user'] as Json);
  }

  Future<AuthUserModel> register(RegisterData d) async => _session(
    await api.post(
      ApiConstants.register,
      body: {
        'name': d.name,
        'phone': d.phone,
        'email': d.email,
        'password': d.password,
        'bloodType': d.bloodType,
        if (d.governorateId != null) 'governorateId': d.governorateId,
        if (d.districtId != null) 'districtId': d.districtId,
      },
    ),
  );

  Future<AuthUserModel> login(String phone, String password) async => _session(
    await api.post(
      ApiConstants.login,
      body: {'phone': phone, 'password': password},
    ),
  );

  /// Anonymous guest session; same token/user shape as login.
  Future<AuthUserModel> guest() async =>
      _session(await api.post(ApiConstants.guest));

  /// `null` when there is no token. A rejected token is cleared.
  Future<AuthUserModel?> restore() async {
    if (await tokens.read() == null && await tokens.readRefresh() == null) {
      return null;
    }
    try {
      final json = await api.get(ApiConstants.profile);
      final user = AuthUserModel.fromJson(json);
      onSessionRestored?.call(json);
      return user;
    } on ApiException catch (e) {
      if (e.failure is AuthFailure) {
        await tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  Future<void> logout() => tokens.clear();

  /// Generic success whether or not the email has an account.
  Future<void> requestPasswordReset(String email) =>
      api.post(ApiConstants.forgotPassword, body: {'email': email});

  Future<void> resetPassword(String email, String code, String password) =>
      api.post(
        ApiConstants.resetPassword,
        body: {'email': email, 'code': code, 'password': password},
      );
}
