import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.bloodType,
    this.email,
    this.isGuest = false,
  });
  final int id;
  final String name, phone, bloodType;

  /// Null for guests and accounts created before email was required.
  final String? email;

  /// Anonymous guest session (POST /auth/guest): read-only on the backend.
  final bool isGuest;
  @override
  List<Object?> get props => [id, name, phone, bloodType, email, isGuest];
}

class RegisterData extends Equatable {
  const RegisterData({
    required this.name,
    required this.phone,
    required this.email,
    required this.password,
    required this.bloodType,
    this.governorateId,
    this.districtId,
  });
  final String name, phone, email, password, bloodType;
  final String? governorateId, districtId;
  @override
  List<Object?> get props => [
    name,
    phone,
    email,
    password,
    bloodType,
    governorateId,
    districtId,
  ];
}
