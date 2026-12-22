/// DEMO DATA STORE: in memory only.
///
/// Holds a copy of the website's demo fixtures (exported to `assets/demo` by
/// `tool/export_fixtures.mjs`). Every change is lost when the app closes. It exists so
/// the app can be shown before the backend is built; it is not a database and must
/// never ship as one.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../models/activity.dart';
import '../../models/enums.dart';
import '../../models/json.dart';
import '../../models/places.dart';
import '../../models/property.dart';
import '../../models/user.dart';
import '../contracts.dart';

class DemoDb {
  DemoDb._({
    required this.demoIds,
    required this.demoPassword,
    required this.users,
    required this.properties,
    required this.conversations,
    required this.messages,
    required this.inquiries,
    required this.notifications,
    required this.reports,
    required this.reviews,
    required this.verifications,
    required this.favorites,
    required this.recentlyViewed,
    required this.places,
    required this.latency,
    required this.demoReplies,
  });

  /// `renter`, `owner` and `admin` demo account ids.
  final Map<String, String> demoIds;

  /// Every demo account starts with this password.
  final String demoPassword;

  final List<User> users;
  final List<Property> properties;
  final List<Conversation> conversations;
  final List<Message> messages;
  final List<Inquiry> inquiries;
  final List<AppNotification> notifications;
  final List<Report> reports;
  final List<Review> reviews;
  final List<VerificationRequest> verifications;
  final Map<String, List<String>> favorites;
  final Map<String, List<String>> recentlyViewed;
  final Places places;

  /// Signed-in user, as a session would hold it.
  String? sessionUserId;

  PlatformSettings settings = const PlatformSettings(
    announcement: '',
    requireListingReview: true,
    autoHideReportThreshold: 3,
  );

  /// How long a simulated network call takes. Tests pass zero.
  final Duration Function() latency;

  /// Whether the other person sends a labelled auto-reply a few seconds after you write,
  /// to show what a live chat feels like. Tests turn it off.
  final bool demoReplies;

  /// Who is typing in each conversation right now.
  final Map<String, String?> typing = {};

  final _changes = StreamController<String>.broadcast();

  /// Tells listeners that something under [topic] changed, as a backend's live
  /// listeners would. Topics: `messages:<conversation>`, `conversations:<user>`,
  /// `notifications:<user>` and `typing:<conversation>`.
  void emit(String topic) => _changes.add(topic);

  /// Fires each time [topic] changes.
  Stream<void> on(String topic) => _changes.stream.where((t) => t == topic);

  static Future<DemoDb> load(AssetBundle bundle, {DateTime? now, Duration Function()? latency}) async {
    final fixtures = jsonDecode(await bundle.loadString('assets/demo/fixtures.json')) as Json;
    final places = jsonDecode(await bundle.loadString('assets/demo/places.json')) as Json;
    return DemoDb.fromJson(fixtures, places, now: now, latency: latency);
  }

  factory DemoDb.fromJson(
    Json fixtures,
    Json places, {
    DateTime? now,
    Duration Function()? latency,
    bool demoReplies = true,
  }) {
    // The fixtures were written with dates relative to the export. Move them all by the
    // time since then, so "2 h ago" is still true today.
    final exportedAt = DateTime.parse(fixtures['exportedAt'] as String);
    final shift = (now ?? DateTime.now()).difference(exportedAt);
    final data = _shiftDates(fixtures, shift) as Json;
    final demo = data['demo'] as Json;
    final random = Random();

    Map<String, List<String>> idLists(Object? value) => {
      for (final e in (value as Json).entries) e.key: parseStrings(e.value),
    };

    return DemoDb._(
      demoIds: (demo['ids'] as Json).map((k, v) => MapEntry(k, v as String)),
      demoPassword: demo['password'] as String,
      users: parseList(data['users'], User.fromJson),
      properties: parseList(data['properties'], Property.fromJson),
      conversations: parseList(data['conversations'], Conversation.fromJson),
      messages: parseList(data['messages'], Message.fromJson),
      inquiries: parseList(data['inquiries'], Inquiry.fromJson),
      notifications: parseList(data['notifications'], AppNotification.fromJson),
      reports: parseList(data['reports'], Report.fromJson),
      reviews: parseList(data['reviews'], Review.fromJson),
      verifications: parseList(data['verifications'], VerificationRequest.fromJson),
      favorites: idLists(data['favorites']),
      recentlyViewed: idLists(data['recentlyViewed']),
      places: Places.fromJson(places),
      latency: latency ?? () => Duration(milliseconds: 180 + random.nextInt(300)),
      demoReplies: demoReplies,
    );
  }

  static final _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?Z$');

  static Object? _shiftDates(Object? value, Duration shift) => switch (value) {
    String s when _isoDate.hasMatch(s) => DateTime.parse(s).add(shift).toUtc().toIso8601String(),
    Map<String, dynamic> m => {
      for (final e in m.entries) e.key: e.key == 'exportedAt' ? e.value : _shiftDates(e.value, shift),
    },
    List<dynamic> l => [for (final item in l) _shiftDates(item, shift)],
    _ => value,
  };

  /* ---------- Shared rules ---------- */

  /// Waits like a network call would.
  Future<void> simulate() => Future<void>.delayed(latency());

  User? userById(String id) => _firstOrNull(users, (u) => u.id == id);

  Property? propertyById(String id) => _firstOrNull(properties, (p) => p.id == id);

  final _ids = Random();

  /// A new record id such as `i-3f9a1c0b`.
  String newId(String prefix) => '$prefix-${_ids.nextInt(1 << 32).toRadixString(16).padLeft(8, '0')}';

  /// Swaps in a changed copy of a user, stamped with the time of the change.
  User saveUser(User user) {
    final saved = user.copyWith(updatedAt: DateTime.now().toUtc());
    final i = users.indexWhere((u) => u.id == user.id);
    if (i < 0) notFound('Account');
    users[i] = saved;
    return saved;
  }

  User? get currentUser => sessionUserId == null ? null : userById(sessionUserId!);

  /// Open reports against a listing.
  int openReportCount(String propertyId) => reports
      .where((r) => r.targetType == ReportTarget.property && r.targetId == propertyId && r.status == ReportStatus.open)
      .length;

  /// Whether a live listing appears in search: its owner isn't suspended and it hasn't
  /// reached the platform's open-report limit. Same rule as `isListed` on the website.
  bool isListed(Property property) {
    if (property.status != ListingStatus.active) return false;
    if (userById(property.ownerId)?.accountStatus == AccountStatus.suspended) return false;
    final limit = settings.autoHideReportThreshold;
    return limit == null || openReportCount(property.id) < limit;
  }

  Never notFound(String what) => throw ServiceException('$what was not found.');
}

T? _firstOrNull<T>(Iterable<T> items, bool Function(T) test) {
  for (final item in items) {
    if (test(item)) return item;
  }
  return null;
}
