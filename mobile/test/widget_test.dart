import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staynear/app.dart';
import 'package:staynear/models/enums.dart';
import 'package:staynear/models/property.dart';
import 'package:staynear/models/search.dart';
import 'package:staynear/services/contracts.dart';
import 'package:staynear/services/mock/demo_db.dart';
import 'package:staynear/services/services.dart';
import 'package:staynear/state/favorites.dart';
import 'package:staynear/state/session.dart';
import 'package:staynear/utils/filter_properties.dart';
import 'package:staynear/utils/format.dart';
import 'package:staynear/utils/validators.dart';
import 'package:staynear/widgets/auth_widgets.dart';

/// Loads the bundled demo data straight from disk, with no simulated delay.
/// The page's vertical list, not the photo carousels inside it.
final verticalList = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);

DemoDb loadDb({DateTime? now}) {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('assets/demo/$name').readAsStringSync()) as Map<String, dynamic>;
  return DemoDb.fromJson(read('fixtures.json'), read('places.json'), now: now, latency: () => Duration.zero);
}

void main() {
  group('demo data', () {
    test('every fixture parses into the app models', () {
      final db = loadDb();
      expect(db.users, hasLength(13));
      expect(db.properties, hasLength(18));
      expect(db.conversations, hasLength(6));
      expect(db.messages, hasLength(20));
      expect(db.inquiries, hasLength(6));
      expect(db.notifications, hasLength(9));
      expect(db.places.cities, isNotEmpty);
      expect(db.places.landmarks, isNotEmpty);
      expect(db.demoIds['renter'], 'u-andrea');
      expect(db.demoIds['owner'], 'u-ramon');
    });

    test('dates move with the clock, so relative times stay true', () {
      final exportedAt = DateTime.parse(
        (jsonDecode(File('assets/demo/fixtures.json').readAsStringSync()) as Map)['exportedAt'] as String,
      );
      final early = loadDb(now: exportedAt);
      final later = loadDb(now: exportedAt.add(const Duration(days: 30)));
      final a = early.messages.first.createdAt;
      final b = later.messages.first.createdAt;
      expect(b.difference(a), const Duration(days: 30));
    });

    test('every listing photo is bundled', () {
      for (final p in loadDb().properties) {
        for (final photo in p.photos) {
          expect(File(photo.url).existsSync(), isTrue, reason: photo.url);
          expect(File(photo.thumb).existsSync(), isTrue, reason: photo.thumb);
        }
      }
    });

    test('starting price uses open rooms first, as on the website', () {
      for (final p in loadDb().properties) {
        final open = p.rooms.where((r) => r.status == RoomStatus.available && r.occupied < r.capacity);
        final prices = (open.isNotEmpty ? open : p.rooms).map((r) => r.price);
        expect(p.startingPrice, prices.isEmpty ? p.terms.monthlyRent : prices.reduce((a, b) => a < b ? a : b));
      }
    });
  });

  group('search rules', () {
    final db = loadDb();
    final all = db.properties;
    List<Property> run(PropertyFilters f) => all.where((p) => matchesFilters(p, f)).toList();

    test('text matches every word, ignoring case and accents', () {
      final city = all.first.location.city;
      expect(
        run(PropertyFilters(query: city.toUpperCase())),
        everyElement(
          predicate<Property>(
            (p) =>
                '${p.name} ${p.location.street} ${p.location.barangay} ${p.location.city} ${p.location.province} ${p.location.region} ${p.location.landmark}'
                    .toLowerCase()
                    .contains(city.toLowerCase()),
          ),
        ),
      );
      expect(run(const PropertyFilters(query: 'zzzz nowhere')), isEmpty);
      expect(normalizeText('Dasmariñas Óslob'), 'dasmarinas oslob');
    });

    test('budget, free rooms and radius filter as on the website', () {
      for (final p in run(const PropertyFilters(minPrice: 3000, maxPrice: 6000))) {
        expect(p.startingPrice, inInclusiveRange(3000, 6000));
      }
      for (final p in run(const PropertyFilters(availableOnly: true))) {
        expect(p.rooms.any((r) => r.isAvailable), isTrue);
      }
      final landmark = db.places.landmarks.first;
      final near = run(
        PropertyFilters(
          near: NearbyQuery(center: landmark, label: landmark.name, radiusKm: 3),
        ),
      );
      for (final p in near) {
        expect(distanceKm(landmark, p.location), lessThanOrEqualTo(3));
      }
    });

    test('recommended puts verified places first; nearest sorts by distance', () {
      final sorted = sortProperties(all, SortOption.recommended, PropertyFilters.empty);
      final firstUnverified = sorted.indexWhere((p) => !p.isVerified);
      expect(sorted.skip(firstUnverified).any((p) => p.isVerified), isFalse);

      final landmark = db.places.landmarks.first;
      final filters = PropertyFilters(
        near: NearbyQuery(center: landmark, label: landmark.name, radiusKm: 10),
      );
      final byDistance = sortProperties(all, SortOption.distance, filters);
      for (var i = 1; i < byDistance.length; i++) {
        expect(
          distanceKm(landmark, byDistance[i - 1].location),
          lessThanOrEqualTo(distanceKm(landmark, byDistance[i].location)),
        );
      }
    });

    test('filter count ignores the text; chips can each be removed', () {
      const f = PropertyFilters(
        query: 'cebu',
        city: 'Cebu City',
        types: {PropertyType.dormitory},
        maxPrice: 5000,
        availableOnly: true,
        amenities: {Amenity.wifi, Amenity.aircon},
      );
      expect(countActiveFilters(f), 6);
      final chips = activeFilterChips(f);
      expect(
        chips.map((c) => c.label),
        containsAll(['“cebu”', 'Cebu City', 'Dormitory', 'Up to ₱5,000', 'Free rooms only', 'Wi-Fi']),
      );
      var next = f;
      for (final chip in chips) {
        next = chip.remove(next);
      }
      expect(countActiveFilters(next), 0);
      expect(next.query, '');
    });
  });

  group('marketplace services', () {
    test('search shows only listed places and pages through them', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final listed = db.properties.where(db.isListed).length;
      final first = await services.properties.search(const PropertySearchParams(pageSize: 5));
      expect(first.total, listed);
      expect(first.items, hasLength(5));
      expect(first.hasMore, isTrue);
      final hidden = db.properties.where((p) => !db.isListed(p)).firstOrNull;
      if (hidden != null) {
        expect(await services.properties.getListing(hidden.id, null), isNull);
        expect(await services.properties.getListing(hidden.id, hidden.ownerId), isNotNull);
      }
    });

    test('a visit counts once per open, but not for the owner', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final p = db.properties.firstWhere((p) => p.status == ListingStatus.active);
      await services.properties.recordView(p.id, 'u-andrea');
      expect(db.propertyById(p.id)!.viewCount, p.viewCount + 1);
      await services.properties.recordView(p.id, p.ownerId);
      expect(db.propertyById(p.id)!.viewCount, p.viewCount + 1);
    });

    test('hearts save and unsave, newest first', () async {
      final db = loadDb();
      final container = ProviderContainer(overrides: [servicesProvider.overrideWithValue(Services.demo(db))]);
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).signInAsDemo('u-andrea');
      container.read(favoritesProvider);
      await Future<void>.delayed(Duration.zero);
      final before = container.read(favoritesProvider);
      final target = db.properties.firstWhere((p) => !before.contains(p.id));

      expect(await container.read(favoritesProvider.notifier).toggle(target.id), isTrue);
      expect(container.read(favoritesProvider).first, target.id);
      expect(db.favorites['u-andrea']!.first, target.id);

      expect(await container.read(favoritesProvider.notifier).toggle(target.id), isFalse);
      expect(container.read(favoritesProvider), isNot(contains(target.id)));
    });
  });

  group('formatting', () {
    test('pesos and relative times match the website', () {
      expect(formatPeso(8500), '₱8,500');
      expect(formatPesoCompact(8500), '₱8.5k');
      expect(formatPesoCompact(12000), '₱12k');
      final now = DateTime.utc(2026, 12, 21, 12);
      expect(formatRelative(now.subtract(const Duration(seconds: 20)), now: now), 'Just now');
      expect(formatRelative(now.subtract(const Duration(minutes: 5)), now: now), '5 min ago');
      expect(formatRelative(now.subtract(const Duration(hours: 3)), now: now), '3 h ago');
      expect(formatRelative(now.subtract(const Duration(days: 1)), now: now), 'Yesterday');
      expect(initials('Andrea Villanueva'), 'AV');
    });
  });

  group('session', () {
    test('owners start in the owner workspace and can switch to renting', () async {
      final container = ProviderContainer(overrides: [servicesProvider.overrideWithValue(Services.demo(loadDb()))]);
      addTearDown(container.dispose);
      container.read(sessionProvider);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(sessionProvider).status, SessionStatus.guest);

      await container.read(sessionProvider.notifier).signInAsDemo('u-ramon');
      expect(container.read(sessionProvider).workspace, Workspace.owner);
      container.read(sessionProvider.notifier).switchWorkspace(Workspace.renter);
      expect(container.read(sessionProvider).workspace, Workspace.renter);

      await container.read(sessionProvider.notifier).signInAsDemo('u-andrea');
      expect(container.read(sessionProvider).workspace, Workspace.renter);
      container.read(sessionProvider.notifier).switchWorkspace(Workspace.owner);
      expect(container.read(sessionProvider).workspace, Workspace.renter, reason: 'Andrea has no owner side');
    });
  });

  group('sign-in rules and email links', () {
    const andrea = 'andrea.demo@staynear.test';

    test('form rules match the website', () {
      expect(validateEmail(' '), 'Enter your email address.');
      expect(validateEmail('andrea@'), 'Enter a valid email address.');
      expect(validateEmail(' $andrea '), isNull);
      expect(validateFullName('Andrea'), 'Enter your first and last name.');
      expect(validateFullName('Andrea Reyes'), isNull);
      expect(validateNewPassword('house'), 'Your password needs: at least 8 characters, a number.');
      expect(validateNewPassword('house1234'), isNull);
      final confirm = validateConfirmPassword(() => 'house1234', emptyMessage: 'Type your password again.');
      expect(confirm(''), 'Type your password again.');
      expect(confirm('house12345'), 'The passwords don’t match.');
      expect(confirm('house1234'), isNull);
    });

    test('a reset link works once and changes the password', () async {
      final auth = Services.demo(loadDb()).auth;
      await auth.sendPasswordReset('nobody@example.com');
      expect(await auth.getDemoEmailLink('nobody@example.com', EmailLinkKind.reset), isNull);

      await auth.sendPasswordReset(andrea.toUpperCase());
      final first = await auth.getDemoEmailLink(andrea, EmailLinkKind.reset);
      await auth.sendPasswordReset(andrea);
      final link = (await auth.getDemoEmailLink(andrea, EmailLinkKind.reset))!;
      expect(link, startsWith('/reset-password?code='));
      expect(link, isNot(first), reason: 'a new link replaces the old one');
      final oldCode = Uri.parse(first!).queryParameters['code']!;
      await expectLater(auth.resetPassword(oldCode, 'house1234'), throwsA(isA<ServiceException>()));

      final code = Uri.parse(link).queryParameters['code']!;
      await auth.resetPassword(code, 'house1234');
      await expectLater(auth.resetPassword(code, 'house5678'), throwsA(isA<ServiceException>()));
      await expectLater(auth.signIn(andrea, 'staynear-demo'), throwsA(isA<ServiceException>()));
      expect((await auth.signIn(andrea, 'house1234')).id, 'u-andrea');
    });

    test('sign-up sends a verify link that confirms the email', () async {
      final db = loadDb();
      final container = ProviderContainer(overrides: [servicesProvider.overrideWithValue(Services.demo(db))]);
      addTearDown(container.dispose);
      final auth = container.read(servicesProvider).auth;
      final ok = await container
          .read(sessionProvider.notifier)
          .register(fullName: 'Lea Santos', email: 'lea@example.com', password: 'house1234', listProperty: true);
      expect(ok, isTrue);
      final session = container.read(sessionProvider);
      expect(session.user!.emailVerified, isFalse);
      expect(session.user!.ownerEnabled, isTrue);
      expect(session.workspace, Workspace.owner);
      await expectLater(
        auth.register(fullName: 'Lea Santos', email: 'LEA@example.com', password: 'house1234'),
        throwsA(isA<ServiceException>()),
      );

      final link = (await auth.getDemoEmailLink('lea@example.com', EmailLinkKind.verify))!;
      final verified = await auth.confirmEmailVerification(Uri.parse(link).queryParameters['code']!);
      expect(verified.emailVerified, isTrue);
      container.read(sessionProvider.notifier).userChanged(verified);
      expect(container.read(sessionProvider).user!.emailVerified, isTrue);
      expect(container.read(sessionProvider).workspace, Workspace.owner);
      expect(await auth.getDemoEmailLink('lea@example.com', EmailLinkKind.verify), isNull);

      // Verified accounts get no new link.
      await auth.sendEmailVerification();
      expect(await auth.getDemoEmailLink('lea@example.com', EmailLinkKind.verify), isNull);
    });

    test('changing the password checks the current one', () async {
      final auth = Services.demo(loadDb()).auth;
      await expectLater(auth.changePassword('staynear-demo', 'house1234'), throwsA(isA<ServiceException>()));
      await auth.signInAsDemo('u-andrea');
      await expectLater(auth.changePassword('wrong', 'house1234'), throwsA(isA<ServiceException>()));
      await expectLater(auth.changePassword('staynear-demo', 'staynear-demo'), throwsA(isA<ServiceException>()));
      await auth.changePassword('staynear-demo', 'house1234');
      expect((await auth.signIn(andrea, 'house1234')).id, 'u-andrea');
    });
  });

  group('app shell', () {
    Future<void> pumpApp(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [servicesProvider.overrideWithValue(Services.demo(loadDb()))],
          child: const StayNearApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('guests see the renting tabs and a sign-in prompt on Saved', (tester) async {
      await pumpApp(tester);
      expect(find.bySemanticsLabel('StayNear'), findsOneWidget);
      expect(find.textContaining('places found'), findsOneWidget);

      await tester.tap(find.byTooltip('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in to see your saved places'), findsOneWidget);
    });

    testWidgets('signing in as the demo owner opens the owner tabs', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Owner'));
      await tester.pumpAndSettle();
      expect(find.text('Overview comes in phase 5'), findsOneWidget);

      // Switch to renting from the menu, and back.
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      expect(find.text('Ramon Dela Cruz'), findsOneWidget);
      await tester.tap(find.text('Renting'));
      await tester.pumpAndSettle();
      expect(find.textContaining('places found'), findsOneWidget);

      // Let the welcome message time out before the test ends.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a listing opens from search and shows its rooms', (tester) async {
      await pumpApp(tester);
      final row = find.byType(Dismissible).first;
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Send inquiry'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Rooms and prices'), 300, scrollable: verticalList.first);
      expect(find.text('Rooms and prices'), findsOneWidget);

      await tester.ensureVisible(find.text('Description'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Description'));
      await tester.pumpAndSettle();
      expect(find.text('About this place'), findsOneWidget);
      expect(find.text('Rooms and prices'), findsNothing);
    });

    testWidgets('a guest who taps the heart is asked to sign in', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byType(Dismissible).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Try a demo account'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Signing in brings them back to the listing, where saving now works.
      await tester.tap(find.text('Renter'));
      await tester.pumpAndSettle();
      expect(find.text('Try a demo account'), findsNothing);
      final wasSaved = find.text('Saved').evaluate().isNotEmpty;
      await tester.tap(find.text(wasSaved ? 'Saved' : 'Add to favorites'));
      await tester.pumpAndSettle();
      expect(find.text(wasSaved ? 'Add to favorites' : 'Saved'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('filters narrow the results and show as chips', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      final switchTile = find.text('Only places with a free room or bed');
      await tester.scrollUntilVisible(switchTile, 300, scrollable: verticalList.last);
      await tester.ensureVisible(switchTile);
      await tester.pumpAndSettle();
      await tester.tap(switchTile);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(RegExp(r'^Show \d+ place')));
      await tester.pumpAndSettle();
      expect(find.text('Free rooms only'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Remove filter: Free rooms only'));
      await tester.pumpAndSettle();
      expect(find.text('Free rooms only'), findsNothing);
    });

    /// A phone-sized window, so the sign-in forms fit without scrolling.
    Future<void> pumpPhone(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await pumpApp(tester);
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);

    testWidgets('email sign-in explains mistakes, then signs in', (tester) async {
      await pumpPhone(tester);
      await tapAndSettle(tester, find.byTooltip('Menu'));
      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Sign in'));
      final submit = find.widgetWithText(FilledButton, 'Sign in');
      await tapAndSettle(tester, submit);
      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);

      await tester.enterText(field('Email'), 'andrea.demo@staynear.test');
      await tester.enterText(field('Password'), 'not-my-password');
      await tapAndSettle(tester, submit);
      expect(find.text('That email and password don’t match an account.'), findsOneWidget);

      await tester.enterText(field('Password'), 'staynear-demo');
      await tapAndSettle(tester, submit);
      expect(find.textContaining('places found'), findsOneWidget);
      expect(find.text('Welcome back, Andrea'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('signing up as an owner leads to confirming the email', (tester) async {
      await pumpPhone(tester);
      await tapAndSettle(tester, find.byTooltip('Menu'));
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Sign up'));
      final submit = find.widgetWithText(FilledButton, 'Create account');
      await tapAndSettle(tester, submit);
      expect(find.text('Enter your full name.'), findsOneWidget);

      await tester.enterText(field('Full name'), 'Lea Santos');
      await tester.enterText(field('Email'), 'lea@example.com');
      await tester.enterText(field('Password'), 'house');
      await tester.pump();
      // Screen readers hear the checklist as one item, each rule marked done or missing.
      final rules = tester.getSemantics(find.byType(PasswordRulesList)).label;
      expect(rules, contains('A letter, done'));
      expect(rules, contains('A number, missing'));
      await tester.enterText(field('Password'), 'house1234');
      await tester.enterText(field('Confirm password'), 'house1243');
      await tapAndSettle(tester, submit);
      expect(find.text('The passwords don’t match.'), findsOneWidget);
      await tester.enterText(field('Confirm password'), 'house1234');
      await tapAndSettle(tester, find.text('I also want to list a property'));
      await tapAndSettle(tester, submit);

      // Becoming an owner mid-way must not wipe the pages underneath.
      expect(find.text('Check your inbox'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      await tapAndSettle(tester, find.text('Verify my email'));
      await tapAndSettle(tester, find.text('Confirm my email'));
      expect(find.text('Email verified'), findsOneWidget);
      await tapAndSettle(tester, find.text('Continue'));
      expect(find.text('Overview comes in phase 5'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Menu'));
      expect(find.text('Lea Santos'), findsOneWidget);
      expect(find.text('Verify your email'), findsNothing);
    });

    testWidgets('a forgotten password can be reset from the email link', (tester) async {
      await pumpPhone(tester);
      await tapAndSettle(tester, find.byTooltip('Menu'));
      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Sign in'));
      await tapAndSettle(tester, find.text('Forgot password?'));
      await tester.enterText(field('Email'), 'andrea.demo@staynear.test');
      await tapAndSettle(tester, find.text('Send reset link'));
      expect(find.text('Check your email'), findsOneWidget);

      await tapAndSettle(tester, find.text('Choose a new password'));
      await tester.enterText(field('New password'), 'house1234');
      await tester.enterText(field('Confirm new password'), 'house1234');
      await tapAndSettle(tester, find.text('Save new password'));
      expect(find.text('Password updated'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Sign in'));

      // Back on the sign-in form, where only the new password works.
      expect(find.text('Welcome back to StayNear.'), findsOneWidget);
      expect(find.text('Password updated. Sign in with your new one.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email'), 'andrea.demo@staynear.test');
      await tester.enterText(field('Password'), 'house1234');
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Sign in'));
      expect(find.textContaining('places found'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });
}
