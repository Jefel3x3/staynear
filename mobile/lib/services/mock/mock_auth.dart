import 'dart:math';

import '../../models/enums.dart';
import '../../models/user.dart';
import '../contracts.dart';
import 'demo_db.dart';

/// Demo sign-in. Every fixture account uses the demo password; accounts made in the
/// app keep theirs in memory until it closes.
class MockAuthService implements AuthService {
  MockAuthService(this._db);

  final DemoDb _db;
  final _passwords = <String, String>{};
  final _random = Random();

  User? _byEmail(String email) {
    final wanted = email.trim().toLowerCase();
    for (final u in _db.users) {
      if (u.email.toLowerCase() == wanted) return u;
    }
    return null;
  }

  String _passwordOf(User user) => _passwords[user.id] ?? _db.demoPassword;

  User _start(User user) {
    if (user.accountStatus == AccountStatus.suspended) {
      throw const ServiceException(
        'This account is suspended. Contact StayNear support if you think this is a mistake.',
      );
    }
    _db.sessionUserId = user.id;
    return user;
  }

  @override
  Future<User?> getCurrentUser() async {
    await _db.simulate();
    return _db.currentUser;
  }

  @override
  Future<User> signIn(String email, String password) async {
    await _db.simulate();
    final user = _byEmail(email);
    if (user == null || password != _passwordOf(user)) {
      throw const ServiceException('That email and password don’t match an account.');
    }
    return _start(user);
  }

  @override
  Future<User> register({required String fullName, required String email, required String password}) async {
    await _db.simulate();
    if (_byEmail(email) != null) {
      throw const ServiceException('An account with this email already exists. Try signing in.');
    }
    final now = DateTime.now().toUtc();
    final user = User(
      id: 'u-${_random.nextInt(1 << 32).toRadixString(16).padLeft(8, '0')}',
      fullName: fullName.trim(),
      email: email.trim(),
      phoneNumber: null,
      avatarUrl: null,
      city: null,
      accountStatus: AccountStatus.active,
      ownerEnabled: false,
      ownerVerificationStatus: VerificationStatus.unverified,
      isAdmin: false,
      renterProfile: null,
      emailVerified: false,
      createdAt: now,
      updatedAt: now,
    );
    _db.users.add(user);
    _passwords[user.id] = password;
    return _start(user);
  }

  @override
  Future<void> signOut() async {
    await _db.simulate();
    _db.sessionUserId = null;
  }

  @override
  Future<List<User>> listDemoAccounts() async {
    await _db.simulate();
    // Admin tools stay on the website, so the app offers the renter and the owner.
    final ids = [_db.demoIds['renter'], _db.demoIds['owner']];
    return [for (final id in ids) ?_db.userById(id!)];
  }

  @override
  Future<User> signInAsDemo(String userId) async {
    await _db.simulate();
    final user = _db.userById(userId) ?? _db.notFound('Demo account');
    return _start(user);
  }

  // Password reset, email verification and password change come with the sign-in
  // screens in phase 3.
  @override
  Future<void> sendPasswordReset(String email) => throw UnimplementedError('Phase 3');

  @override
  Future<void> resetPassword(String code, String newPassword) => throw UnimplementedError('Phase 3');

  @override
  Future<void> sendEmailVerification() => throw UnimplementedError('Phase 3');

  @override
  Future<User> confirmEmailVerification(String code) => throw UnimplementedError('Phase 3');

  @override
  Future<void> changePassword(String currentPassword, String newPassword) => throw UnimplementedError('Phase 3');
}
