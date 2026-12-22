/// The one place that decides which implementation backs each contract.
///
/// Today everything is the in-memory demo. The backend phase replaces [Services.demo]
/// with Firebase-backed services; screens don't change.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/places.dart';
import 'contracts.dart';
import 'mock/demo_db.dart';
import 'mock/mock_activity.dart';
import 'mock/mock_auth.dart';
import 'mock/mock_lists.dart';
import 'mock/mock_messages.dart';
import 'mock/mock_properties.dart';
import 'mock/mock_settings.dart';
import 'mock/mock_users.dart';

class Services {
  const Services({
    required this.auth,
    required this.users,
    required this.properties,
    required this.rooms,
    required this.favorites,
    required this.recentlyViewed,
    required this.reviews,
    required this.inquiries,
    required this.messages,
    required this.notifications,
    required this.reports,
    required this.verification,
    required this.support,
    required this.settings,
    required this.places,
  });

  factory Services.demo(DemoDb db) => Services(
    auth: MockAuthService(db),
    users: MockUserService(db),
    properties: MockPropertyService(db),
    rooms: MockRoomService(db),
    favorites: MockFavoriteService(db),
    recentlyViewed: MockRecentlyViewedService(db),
    reviews: MockReviewService(db),
    inquiries: MockInquiryService(db),
    messages: MockMessageService(db),
    notifications: MockNotificationService(db),
    reports: MockReportService(db),
    verification: MockVerificationService(db),
    support: MockSupportService(db),
    settings: MockSettingsService(db),
    places: db.places,
  );

  final AuthService auth;
  final UserService users;
  final PropertyService properties;
  final RoomService rooms;
  final FavoriteService favorites;
  final RecentlyViewedService recentlyViewed;
  final ReviewService reviews;
  final InquiryService inquiries;
  final MessageService messages;
  final NotificationService notifications;
  final ReportService reports;
  final VerificationService verification;
  final SupportService support;
  final SettingsService settings;

  /// Cities and landmarks for suggestions. Bundled with the app, not fetched.
  final Places places;
}

/// Set in `main.dart` once the demo data has loaded.
final servicesProvider = Provider<Services>((ref) => throw StateError('servicesProvider must be overridden'));
