/// The one place that decides which implementation backs each contract.
///
/// Today everything is the in-memory demo. The backend phase replaces [Services.demo]
/// with Firebase-backed services; screens don't change.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/places.dart';
import 'contracts.dart';
import 'mock/demo_db.dart';
import 'mock/mock_auth.dart';
import 'mock/mock_settings.dart';

class Services {
  const Services({required this.auth, required this.settings, required this.places});

  factory Services.demo(DemoDb db) =>
      Services(auth: MockAuthService(db), settings: MockSettingsService(db), places: db.places);

  final AuthService auth;
  final SettingsService settings;

  /// Cities and landmarks for suggestions. Bundled with the app, not fetched.
  final Places places;

  // Properties, favorites, inquiries, messaging and notifications are added in the
  // phases that build their screens.
}

/// Set in `main.dart` once the demo data has loaded.
final servicesProvider = Provider<Services>((ref) => throw StateError('servicesProvider must be overridden'));
