import 'package:equatable/equatable.dart';

import '../../../../core/utils/localized_name.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.bloodType,
    required this.isAvailable,
    required this.notificationsEnabled,
    required this.donationsCount,
    required this.createdAt,
    this.unreadNotifications = 0,
    this.governorateId,
    this.districtId,
    this.governorate,
    this.district,
    this.lastDonationAt,
    this.nextDonationAt,
    this.avatarUrl,
    this.email,
  });
  final int id, donationsCount, unreadNotifications;
  final String name, phone, bloodType;

  /// Null for guests and accounts created before email was required.
  final String? email;
  final bool isAvailable, notificationsEnabled;
  final String? governorateId, districtId, avatarUrl;
  final LocalizedName? governorate, district;

  String? resolvedAvatarUrl(String baseUrl) {
    final raw = avatarUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$cleanBase$cleanPath';
  }

  /// Self-reported by the user. Nothing here verifies a donation.
  final DateTime? lastDonationAt;

  /// Server-computed end of the 60-day donation cooldown, when running.
  final DateTime? nextDonationAt;

  /// Availability is the donor's own switch: after donating it turns
  /// off for the cooldown, and turning it back on early is on their
  /// own responsibility (the profile warns first).
  bool get canDonateNow => isAvailable;

  bool get inDonationCooldown {
    final next =
        nextDonationAt ?? lastDonationAt?.add(const Duration(days: 60));
    return next != null && next.isAfter(DateTime.now());
  }
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    name,
    phone,
    bloodType,
    isAvailable,
    notificationsEnabled,
    donationsCount,
    unreadNotifications,
    createdAt,
    governorateId,
    districtId,
    governorate,
    district,
    lastDonationAt,
    nextDonationAt,
    avatarUrl,
    email,
  ];
}

/// A donation the donor reported themselves ("self reported", unverified).
class DonationRecord extends Equatable {
  const DonationRecord({
    required this.requestId,
    required this.donatedAt,
    required this.bloodType,
    required this.hospitalName,
  });
  final int requestId;
  final DateTime donatedAt;
  final String bloodType, hospitalName;
  @override
  List<Object?> get props => [requestId, donatedAt, bloodType, hospitalName];
}

class ProfileUpdate extends Equatable {
  const ProfileUpdate({
    this.name,
    this.phone,
    this.isAvailable,
    this.notificationsEnabled,
    this.governorateId,
    this.districtId,
    this.bloodType,
    this.lastDonationAt,
    this.clearLastDonationAt = false,
    this.donationsCount,
    this.avatarDataUrl,
    this.clearAvatar = false,
  });
  final String? name, phone, governorateId, districtId, avatarDataUrl;
  final bool? isAvailable, notificationsEnabled;
  final String? bloodType;
  final DateTime? lastDonationAt;
  final bool clearLastDonationAt, clearAvatar;
  final int? donationsCount;
  @override
  List<Object?> get props => [
    name,
    phone,
    isAvailable,
    notificationsEnabled,
    governorateId,
    districtId,
    bloodType,
    lastDonationAt,
    clearLastDonationAt,
    donationsCount,
    avatarDataUrl,
    clearAvatar,
  ];
}
