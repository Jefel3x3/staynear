import '../../models/activity.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../contracts.dart';
import 'demo_db.dart';

/// DEMO: people. Mirrors the read side of `src/services/mock/users.ts`; profile editing
/// arrives with the account screens in phase 4.
class MockUserService implements UserService {
  MockUserService(this._db);

  final DemoDb _db;

  // Same sample reply times as the website.
  static const _responseTimes = {
    'u-ramon': 'Usually replies within an hour',
    'u-teresita': 'Usually replies within a day',
    'u-jun': 'Usually replies within a few hours',
  };

  @override
  Future<User?> getById(String id) async {
    await _db.simulate();
    return _db.userById(id);
  }

  @override
  Future<List<User>> getMany(List<String> ids) async {
    await _db.simulate();
    return [for (final id in ids) ?_db.userById(id)];
  }

  @override
  Future<PublicOwner?> getPublicOwner(String ownerId) async {
    await _db.simulate();
    final user = _db.userById(ownerId);
    if (user == null) return null;
    return PublicOwner(
      id: user.id,
      fullName: user.fullName,
      avatarUrl: user.avatarUrl,
      verified: user.ownerVerificationStatus == VerificationStatus.verified,
      memberSince: user.createdAt,
      responseTime: _responseTimes[user.id],
    );
  }

  @override
  Future<Map<String, String>> getDisplayNames(List<String> ids) async {
    await _db.simulate();
    return {
      for (final id in ids)
        if (_db.userById(id) case final u?) id: _displayName(u.fullName),
    };
  }

  /// "Andrea Reyes" → "Andrea R."
  static String _displayName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.length < 2 ? parts.first : '${parts.first} ${parts.last[0]}.';
  }

  @override
  Future<RenterCard?> getRenterCard(String renterId, String viewerId) async {
    await _db.simulate();
    final renter = _db.userById(renterId);
    final viewer = _db.userById(viewerId);
    if (renter == null || viewer == null) return null;
    // Mirrors the rule the backend must enforce: only the renter, admins, and owners
    // who received an inquiry from this renter may see the profile.
    final asked = _db.inquiries.where((i) => i.renterId == renterId && i.ownerId == viewerId);
    if (renterId != viewerId && !viewer.isAdmin && asked.isEmpty) return null;
    // The phone number only after the owner accepted one of their inquiries.
    final showPhone = renterId == viewerId || asked.any((i) => i.status == InquiryStatus.accepted);
    return RenterCard(
      id: renter.id,
      fullName: renter.fullName,
      avatarUrl: renter.avatarUrl,
      city: renter.city,
      memberSince: renter.createdAt,
      emailVerified: renter.emailVerified,
      profile: renter.renterProfile,
      phoneNumber: showPhone ? renter.phoneNumber : null,
    );
  }

  @override
  Future<User> update(String id, {String? fullName, String? phoneNumber, String? city, String? avatarUrl}) async {
    await _db.simulate();
    final user = _db.userById(id) ?? _db.notFound('Account');
    // Empty text clears a field, as the website's forms send null for blanks.
    return _db.saveUser(
      user.copyWith(
        fullName: fullName?.trim(),
        phoneNumber: phoneNumber == null ? user.phoneNumber : (phoneNumber.isEmpty ? null : phoneNumber),
        city: city == null ? user.city : (city.trim().isEmpty ? null : city.trim()),
        avatarUrl: avatarUrl == null ? user.avatarUrl : (avatarUrl.isEmpty ? null : avatarUrl),
      ),
    );
  }

  @override
  Future<User> updateRenterProfile(String id, RenterProfile profile) async {
    await _db.simulate();
    final user = _db.userById(id) ?? _db.notFound('Account');
    // Certification is decided by StayNear, never by the person editing their profile.
    final kept = RenterProfile(
      budgetMonthly: profile.budgetMonthly,
      occupation: profile.occupation,
      occupationDetail: profile.occupationDetail.trim(),
      schoolOrWorkplace: profile.schoolOrWorkplace.trim(),
      preferredMoveIn: profile.preferredMoveIn,
      occupants: profile.occupants,
      presentation: profile.presentation.trim(),
      certified: user.renterProfile?.certified ?? false,
    );
    return _db.saveUser(user.copyWith(renterProfile: kept));
  }

  @override
  Future<User> enableOwner(String id) async {
    await _db.simulate();
    final user = _db.userById(id) ?? _db.notFound('Account');
    return _db.saveUser(user.copyWith(ownerEnabled: true));
  }
}

/// DEMO: published reviews, newest first.
class MockReviewService implements ReviewService {
  MockReviewService(this._db);

  final DemoDb _db;

  @override
  Future<List<Review>> listForProperty(String propertyId) async {
    await _db.simulate();
    return _db.reviews.where((r) => r.propertyId == propertyId && r.status == ReviewStatus.published).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
