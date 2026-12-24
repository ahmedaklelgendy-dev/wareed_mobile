import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/safe_call.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this.remote);
  final AuthRemoteDataSource remote;

  @override
  Stream<void> get sessionExpired => remote.sessionExpired;

  @override
  Future<Either<Failure, AuthUser>> register(RegisterData data) =>
      safeCall(() => remote.register(data));

  @override
  Future<Either<Failure, AuthUser>> login(String phone, String password) =>
      safeCall(() => remote.login(phone, password));

  @override
  Future<Either<Failure, AuthUser>> guest() => safeCall(remote.guest);

  @override
  Future<Either<Failure, AuthUser?>> restore() => safeCall(remote.restore);

  @override
  Future<Either<Failure, Unit>> logout() => safeCall(() async {
    await remote.logout();
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> requestPasswordReset(String email) =>
      safeCall(() async {
        await remote.requestPasswordReset(email);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> resetPassword(
    String email,
    String code,
    String password,
  ) => safeCall(() async {
    await remote.resetPassword(email, code, password);
    return unit;
  });
}
