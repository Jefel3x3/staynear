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
    _issueLink(user, EmailLinkKind.verify);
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

  /* ---------- One-time email links ---------- */

  /// A link stops working after this long, as the emails say.
  static const linkLifetime = Duration(minutes: 30);

  static const _linkPath = {EmailLinkKind.reset: '/reset-password', EmailLinkKind.verify: '/verify-email'};

  final _codes = <String, ({String userId, EmailLinkKind kind, DateTime expiresAt})>{};

  /// The demo inbox: the link the last email of each kind to each address held.
  final _lastLinks = <String, String>{};
  final _secure = Random.secure();

  String _inboxKey(EmailLinkKind kind, String email) => '${kind.name}:${email.trim().toLowerCase()}';

  void _issueLink(User user, EmailLinkKind kind) {
    // A new link replaces any older one of the same kind.
    _codes.removeWhere((_, entry) => entry.userId == user.id && entry.kind == kind);
    final code = [for (var i = 0; i < 16; i++) _secure.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    _codes[code] = (userId: user.id, kind: kind, expiresAt: DateTime.now().add(linkLifetime));
    _lastLinks[_inboxKey(kind, user.email)] = '${_linkPath[kind]}?code=$code';
  }

  User _redeem(String code, EmailLinkKind kind) {
    final entry = _codes[code.trim()];
    final user = entry == null ? null : _db.userById(entry.userId);
    if (entry == null || entry.kind != kind || entry.expiresAt.isBefore(DateTime.now()) || user == null) {
      throw const ServiceException('This link has expired or was already used. Ask for a new one.');
    }
    _codes.remove(code.trim());
    _lastLinks.remove(_inboxKey(kind, user.email));
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _db.simulate();
    // Succeeds either way, so the screen never reveals which emails have accounts.
    final user = _byEmail(email);
    if (user != null) _issueLink(user, EmailLinkKind.reset);
  }

  @override
  Future<void> resetPassword(String code, String newPassword) async {
    await _db.simulate();
    final user = _redeem(code, EmailLinkKind.reset);
    _passwords[user.id] = newPassword;
  }

  @override
  Future<void> sendEmailVerification() async {
    await _db.simulate();
    final user = _db.currentUser;
    if (user == null) throw const ServiceException('Sign in to verify your email.');
    if (!user.emailVerified) _issueLink(user, EmailLinkKind.verify);
  }

  @override
  Future<User> confirmEmailVerification(String code) async {
    await _db.simulate();
    final user = _redeem(code, EmailLinkKind.verify);
    return _db.saveUser(user.copyWith(emailVerified: true));
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _db.simulate();
    final user = _db.currentUser;
    if (user == null) throw const ServiceException('Sign in again to change your password.');
    if (currentPassword != _passwordOf(user)) throw const ServiceException('Your current password isn’t right.');
    if (newPassword == currentPassword) {
      throw const ServiceException('Your new password must be different from your current one.');
    }
    _passwords[user.id] = newPassword;
  }

  @override
  Future<String?> getDemoEmailLink(String email, EmailLinkKind kind) async {
    await _db.simulate();
    return _lastLinks[_inboxKey(kind, email)];
  }
}
