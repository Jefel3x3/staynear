import 'enums.dart';
import 'json.dart';

/// What a renter shares with owners when they send an inquiry.
class RenterProfile {
  const RenterProfile({
    required this.budgetMonthly,
    required this.occupation,
    required this.occupationDetail,
    required this.schoolOrWorkplace,
    required this.preferredMoveIn,
    required this.occupants,
    required this.presentation,
    required this.certified,
  });

  final int budgetMonthly;
  final Occupation occupation;

  /// "BS Nursing, 3rd year" or "Customer support, night shift"
  final String occupationDetail;
  final String schoolOrWorkplace;
  final DateTime? preferredMoveIn;
  final int occupants;
  final String presentation;

  /// Set by StayNear after an ID check. Never set from the app in production.
  final bool certified;

  factory RenterProfile.fromJson(Json json) => RenterProfile(
    budgetMonthly: toInt(json['budgetMonthly']),
    occupation: parseWire(Occupation.values, json['occupation'] as String),
    occupationDetail: json['occupationDetail'] as String,
    schoolOrWorkplace: json['schoolOrWorkplace'] as String,
    preferredMoveIn: parseDateOrNull(json['preferredMoveIn']),
    occupants: toInt(json['occupants']),
    presentation: json['presentation'] as String,
    certified: json['certified'] as bool,
  );

  Json toJson() => {
    'budgetMonthly': budgetMonthly,
    'occupation': occupation.wire,
    'occupationDetail': occupationDetail,
    'schoolOrWorkplace': schoolOrWorkplace,
    'preferredMoveIn': dateToJson(preferredMoveIn),
    'occupants': occupants,
    'presentation': presentation,
    'certified': certified,
  };
}

/// Marks a copyWith argument that wasn't given.
const _keep = Object();

class User {
  const User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.avatarUrl,
    required this.city,
    required this.accountStatus,
    required this.ownerEnabled,
    required this.ownerVerificationStatus,
    required this.isAdmin,
    required this.renterProfile,
    required this.emailVerified,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? city;
  final AccountStatus accountStatus;
  final bool ownerEnabled;
  final VerificationStatus ownerVerificationStatus;

  /// Authorization must come from the backend. Here it only drives the demo.
  final bool isAdmin;
  final RenterProfile? renterProfile;
  final bool emailVerified;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  /// Pass null for [phoneNumber], [city], [avatarUrl] or [renterProfile] to clear it;
  /// leave it out to keep it.
  User copyWith({
    String? fullName,
    Object? phoneNumber = _keep,
    Object? city = _keep,
    Object? avatarUrl = _keep,
    Object? renterProfile = _keep,
    bool? ownerEnabled,
    VerificationStatus? ownerVerificationStatus,
    bool? emailVerified,
    DateTime? updatedAt,
  }) => User(
    id: id,
    fullName: fullName ?? this.fullName,
    email: email,
    phoneNumber: phoneNumber == _keep ? this.phoneNumber : phoneNumber as String?,
    avatarUrl: avatarUrl == _keep ? this.avatarUrl : avatarUrl as String?,
    city: city == _keep ? this.city : city as String?,
    accountStatus: accountStatus,
    ownerEnabled: ownerEnabled ?? this.ownerEnabled,
    ownerVerificationStatus: ownerVerificationStatus ?? this.ownerVerificationStatus,
    isAdmin: isAdmin,
    renterProfile: renterProfile == _keep ? this.renterProfile : renterProfile as RenterProfile?,
    emailVerified: emailVerified ?? this.emailVerified,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory User.fromJson(Json json) => User(
    id: json['id'] as String,
    fullName: json['fullName'] as String,
    email: json['email'] as String,
    phoneNumber: json['phoneNumber'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
    city: json['city'] as String?,
    accountStatus: parseWire(AccountStatus.values, json['accountStatus'] as String),
    ownerEnabled: json['ownerEnabled'] as bool,
    ownerVerificationStatus: parseWire(VerificationStatus.values, json['ownerVerificationStatus'] as String),
    isAdmin: json['isAdmin'] as bool,
    renterProfile: json['renterProfile'] == null ? null : RenterProfile.fromJson(json['renterProfile'] as Json),
    emailVerified: json['emailVerified'] as bool,
    createdAt: parseDate(json['createdAt']),
    updatedAt: parseDate(json['updatedAt']),
  );

  Json toJson() => {
    'id': id,
    'fullName': fullName,
    'email': email,
    'phoneNumber': phoneNumber,
    'avatarUrl': avatarUrl,
    'city': city,
    'accountStatus': accountStatus.wire,
    'ownerEnabled': ownerEnabled,
    'ownerVerificationStatus': ownerVerificationStatus.wire,
    'isAdmin': isAdmin,
    'renterProfile': renterProfile?.toJson(),
    'emailVerified': emailVerified,
    'createdAt': dateToJson(createdAt),
    'updatedAt': dateToJson(updatedAt),
  };
}

/// The part of an owner that is safe to show on a public listing.
class PublicOwner {
  const PublicOwner({
    required this.id,
    required this.fullName,
    required this.avatarUrl,
    required this.verified,
    required this.memberSince,
    required this.responseTime,
  });

  final String id;
  final String fullName;
  final String? avatarUrl;
  final bool verified;
  final DateTime memberSince;
  final String? responseTime;
}

/// What an owner sees about a renter who sent them an inquiry. Never includes the
/// renter's email.
class RenterCard {
  const RenterCard({
    required this.id,
    required this.fullName,
    required this.avatarUrl,
    required this.city,
    required this.memberSince,
    required this.emailVerified,
    required this.profile,
    required this.phoneNumber,
  });

  final String id;
  final String fullName;
  final String? avatarUrl;
  final String? city;
  final DateTime memberSince;
  final bool emailVerified;
  final RenterProfile? profile;

  /// Only for the renter themself, or an owner who accepted one of their inquiries.
  final String? phoneNumber;
}
