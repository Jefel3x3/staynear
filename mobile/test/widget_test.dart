import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staynear/app.dart';
import 'package:staynear/models/activity.dart';
import 'package:staynear/models/enums.dart';
import 'package:staynear/models/property.dart';
import 'package:staynear/models/search.dart';
import 'package:staynear/models/user.dart';
import 'package:staynear/router/router.dart';
import 'package:staynear/router/routes.dart';
import 'package:staynear/services/contracts.dart';
import 'package:staynear/services/mock/demo_db.dart';
import 'package:staynear/services/services.dart';
import 'package:staynear/state/favorites.dart';
import 'package:staynear/state/messages.dart';
import 'package:staynear/state/session.dart';
import 'package:staynear/utils/filter_properties.dart';
import 'package:staynear/utils/format.dart';
import 'package:staynear/utils/listing_form.dart';
import 'package:staynear/utils/validators.dart';
import 'package:staynear/widgets/auth_widgets.dart';
import 'package:staynear/widgets/common.dart';
import 'package:staynear/widgets/property_cards.dart';

/// Loads the bundled demo data straight from disk, with no simulated delay.
/// The page's vertical list, not the photo carousels inside it.
final verticalList = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);

DemoDb loadDb({DateTime? now}) {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('assets/demo/$name').readAsStringSync()) as Map<String, dynamic>;
  return DemoDb.fromJson(
    read('fixtures.json'),
    read('places.json'),
    now: now,
    latency: () => Duration.zero,
    demoReplies: false,
  );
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
      expect(find.text('Hi, Ramon'), findsOneWidget);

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

    /// Opens the first listing by tapping its photo, below the pills and above the text.
    Future<void> openFirstListing(WidgetTester tester) async {
      final card = find.byType(PropertyPhotoCard).first;
      await tester.tapAt(tester.getTopLeft(card) + const Offset(40, 140));
      await tester.pumpAndSettle();
    }

    testWidgets('a listing opens from search and shows its rooms', (tester) async {
      await pumpApp(tester);
      await openFirstListing(tester);
      expect(find.text('Send inquiry'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('About this place'), 300, scrollable: verticalList.first);
      expect(find.text('About this place'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Rooms and prices'), 300, scrollable: verticalList.first);
      expect(find.text('Rooms and prices'), findsOneWidget);
    });

    testWidgets('a guest who taps the heart is asked to sign in', (tester) async {
      await pumpApp(tester);
      await openFirstListing(tester);
      final heart = find.bySemanticsLabel(RegExp(r'^(Save |Remove .* from saved)'));
      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(find.text('Try a demo account'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Signing in brings them back to the listing, where saving now works.
      await tester.tap(find.text('Renter'));
      await tester.pumpAndSettle();
      expect(find.text('Try a demo account'), findsNothing);
      final wasSaved = find.bySemanticsLabel(RegExp(r'^Remove .* from saved')).evaluate().isNotEmpty;
      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(wasSaved ? RegExp(r'^Save ') : RegExp(r'^Remove .* from saved')), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('filters narrow the results and show as chips', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Filters'));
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
      expect(find.text('Hi, Lea'), findsOneWidget);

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

  group('renter activity', () {
    /// A listed place Andrea has no open inquiry for.
    Property freshListing(DemoDb db) => db.properties.firstWhere(
      (p) =>
          db.isListed(p) &&
          p.ownerId != 'u-andrea' &&
          !db.inquiries.any((i) => i.propertyId == p.id && i.renterId == 'u-andrea' && i.isOpen),
    );

    test('an inquiry opens a chat and tells the owner; one open inquiry per place', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final p = freshListing(db);
      final notices = db.notifications.length;

      final inquiry = await services.inquiries.create(
        propertyId: p.id,
        roomId: null,
        renterId: 'u-andrea',
        message: '  Hello! Is the room still open for January?  ',
        moveInDate: null,
        occupants: 2,
      );
      expect(inquiry.status, InquiryStatus.pending);
      expect(inquiry.message, 'Hello! Is the room still open for January?');
      final chat = db.messages.where((m) => m.conversationId == inquiry.conversationId).last;
      expect(chat.text, 'Inquiry sent — Occupants: 2\n\nHello! Is the room still open for January?');
      expect(db.notifications.length, notices + 1);
      expect(db.notifications.any((n) => n.userId == p.ownerId && n.type == NotificationType.inquiry), isTrue);
      expect((await services.inquiries.listForRenter('u-andrea')).first.id, inquiry.id);

      await expectLater(
        services.inquiries.create(
          propertyId: p.id,
          roomId: null,
          renterId: 'u-andrea',
          message: 'Asking again about the same place.',
          moveInDate: null,
          occupants: 1,
        ),
        throwsA(isA<ServiceException>()),
      );
      await expectLater(
        services.inquiries.create(
          propertyId: p.id,
          roomId: null,
          renterId: p.ownerId,
          message: 'Asking about my own place.',
          moveInDate: null,
          occupants: 1,
        ),
        throwsA(isA<ServiceException>()),
      );

      final withdrawn = await services.inquiries.withdraw(inquiry.id, 'u-andrea');
      expect(withdrawn.status, InquiryStatus.withdrawn);
      expect(withdrawn.isOpen, isFalse);
      final last = db.messages.where((m) => m.conversationId == inquiry.conversationId).last;
      expect(last.type, MessageType.system);
      // Withdrawn, so a new inquiry is allowed again.
      await services.inquiries.create(
        propertyId: p.id,
        roomId: null,
        renterId: 'u-andrea',
        message: 'Back again, still interested in a room.',
        moveInDate: null,
        occupants: 1,
      );
    });

    test('a report is stored and counted on the listing', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final p = freshListing(db);
      await services.reports.create(
        targetType: ReportTarget.property,
        targetId: p.id,
        reporterId: 'u-andrea',
        reason: ReportReason.wrongPrice,
        details: 'The owner asked for ₱2,000 more on the phone.',
      );
      expect(db.reports.first.targetId, p.id);
      expect(db.propertyById(p.id)!.reportCount, p.reportCount + 1);
    });

    test('profile edits trim, clear blanks and keep the ID check', () async {
      final db = loadDb();
      final users = Services.demo(db).users;
      final saved = await users.update('u-andrea', fullName: 'Andrea V. Santos', phoneNumber: '', city: '  ');
      expect(saved.fullName, 'Andrea V. Santos');
      expect(saved.phoneNumber, isNull);
      expect(saved.city, isNull);

      final certified = db.userById('u-andrea')!.renterProfile?.certified ?? false;
      final updated = await users.updateRenterProfile(
        'u-andrea',
        RenterProfile(
          budgetMonthly: 6500,
          occupation: Occupation.employed,
          occupationDetail: '  Nurse, night shift ',
          schoolOrWorkplace: '',
          preferredMoveIn: null,
          occupants: 1,
          presentation: 'Quiet, works nights.',
          certified: !certified,
        ),
      );
      expect(updated.renterProfile!.occupationDetail, 'Nurse, night shift');
      expect(updated.renterProfile!.budgetMonthly, 6500);
      expect(updated.renterProfile!.certified, certified, reason: 'Only StayNear sets the ID check');
    });

    test('profile and inquiry rules match the website', () {
      expect(validatePhone(''), isNull);
      expect(validatePhone('0917 555 0142'), isNull);
      expect(validatePhone('+63 917-555-0142'), isNull);
      expect(validatePhone('12345'), isNotNull);
      expect(normalizePhone('0917-555 0142'), '+63 917 555 0142');
      expect(normalizePhone(''), isNull);
      expect(validateBudget('400'), 'Budgets start at ₱500.');
      expect(validateBudget('5000'), isNull);
      expect(validateOccupants()('11'), 'Up to 10 people.');
      expect(validateOccupants()('0'), 'At least 1 person.');
      expect(validateInquiryMessage('Too short'), isNotNull);
      expect(validateInquiryMessage('Hi, is this still available for June?'), isNull);
      expect(validateReportDetails('short'), isNotNull);
      expect(maxLength(5)('123456'), 'Keep it under 5 characters.');
    });
  });

  group('renter screens', () {
    late DemoDb db;

    Future<ProviderContainer> signedInAsAndrea(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      db = loadDb();
      await tester.pumpWidget(
        ProviderScope(overrides: [servicesProvider.overrideWithValue(Services.demo(db))], child: const StayNearApp()),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(StayNearApp)));
      // Not awaited directly: the mock's delay only passes as the test clock is pumped.
      final signIn = container.read(sessionProvider.notifier).signInAsDemo('u-andrea');
      await tester.pump();
      await tester.pumpAndSettle();
      await signIn;
      expect(container.read(sessionProvider).user?.id, 'u-andrea');
      return container;
    }

    Future<void> open(WidgetTester tester, ProviderContainer container, String path) async {
      container.read(routerProvider).push(path);
      await tester.pumpAndSettle();
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> letSnackBarsGo(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    }

    testWidgets('an inquiry is sent from a listing, then withdrawn from My inquiries', (tester) async {
      final container = await signedInAsAndrea(tester);
      final p = db.properties.firstWhere(
        (p) =>
            db.isListed(p) &&
            p.rooms.any((r) => r.isAvailable) &&
            !db.inquiries.any((i) => i.propertyId == p.id && i.renterId == 'u-andrea' && i.isOpen),
      );
      await open(tester, container, Routes.property(p.id));
      await tapAndSettle(tester, find.text('Send inquiry'));
      expect(find.text('Send an inquiry'), findsOneWidget);
      final greeting = find.textContaining('Hi! I’m Andrea and I’m interested in ${p.name}.');
      await tester.scrollUntilVisible(greeting, 300, scrollable: verticalList.last);
      expect(greeting, findsOneWidget);

      await tapAndSettle(tester, find.text('Send inquiry').last);
      expect(find.text('Inquiry sent. We’ll let you know when the owner replies.'), findsOneWidget);
      expect(find.widgetWithText(ArrowPillButton, 'Open chat'), findsOneWidget);
      expect(find.widgetWithText(ArrowPillButton, 'Send inquiry'), findsNothing);
      expect(db.inquiries.first.propertyId, p.id);
      await letSnackBarsGo(tester);

      await open(tester, container, Routes.renterInquiries);
      expect(find.text('My inquiries'), findsOneWidget);
      expect(find.text(p.name), findsOneWidget);
      expect(find.text('Waiting for the owner'), findsWidgets);

      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Withdraw').first);
      expect(find.text('Withdraw this inquiry?'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Withdraw'));
      expect(find.text('Inquiry withdrawn. The owner is told in the chat.'), findsOneWidget);
      expect(db.inquiries.firstWhere((i) => i.propertyId == p.id).status, InquiryStatus.withdrawn);
      expect(find.text(p.name), findsNothing, reason: 'It moved to Closed');

      // The filter chips sit at the top of the list.
      await tester.scrollUntilVisible(find.textContaining('Closed'), -300, scrollable: verticalList.first);
      await tapAndSettle(tester, find.textContaining('Closed'));
      expect(find.text(p.name), findsOneWidget);
      expect(find.text('You withdrew this inquiry.'), findsWidgets);
      await letSnackBarsGo(tester);
    });

    testWidgets('the Saved tab lists the hearted places', (tester) async {
      await signedInAsAndrea(tester);
      final ids = db.favorites['u-andrea']!;
      final listed = [for (final id in ids) db.propertyById(id)!].where((p) => p.status == ListingStatus.active);
      expect(listed, isNotEmpty);
      await tapAndSettle(tester, find.byTooltip('Saved'));
      expect(find.textContaining('you’ve saved'), findsOneWidget);
      expect(find.text(listed.first.name), findsOneWidget);
    });

    testWidgets('profile changes are checked, saved and reach the session', (tester) async {
      final container = await signedInAsAndrea(tester);
      await open(tester, container, Routes.account);
      expect(find.text('Profile & settings'), findsOneWidget);
      final save = find.widgetWithText(FilledButton, 'Save profile');
      expect(tester.widget<FilledButton>(save).onPressed, isNull, reason: 'Nothing changed yet');

      final phone = find.widgetWithText(TextFormField, 'Mobile number (optional)');
      await tester.enterText(phone, '12345');
      await tester.pump();
      await tapAndSettle(tester, save);
      expect(find.text('Use a mobile number like 0917 555 0142.'), findsOneWidget);

      await tester.enterText(phone, '0917-555 0142');
      await tapAndSettle(tester, save);
      expect(find.text('Profile saved'), findsOneWidget);
      expect(db.userById('u-andrea')!.phoneNumber, '+63 917 555 0142');
      expect(container.read(sessionProvider).user!.phoneNumber, '+63 917 555 0142');
      expect(find.text('+63 917 555 0142'), findsOneWidget);
      await letSnackBarsGo(tester);
    });
  });

  group('owner services', () {
    test('a listing goes from draft to review, is copied, then deleted', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final values = ListingValues.empty;
      expect(listingErrors(values).keys, containsAll([ListingField.name, ListingField.pin, ListingField.rooms]));

      final draft = await services.properties.create(
        'u-ramon',
        ListingValues(
          name: 'Banilad Bedspace',
          type: values.type,
          category: values.category,
          genderPolicy: values.genderPolicy,
          furnishing: values.furnishing,
          floorArea: '',
          description: '',
          province: '',
          city: '',
          barangay: '',
          street: '',
          landmark: '',
          pin: null,
          rooms: const [],
          monthlyRent: '5000',
          securityDeposit: '5000',
          advancePayment: '5000',
          minimumStay: '6',
          amenities: const {},
          hasCurfew: false,
          curfewTime: '22:00',
          visitors: values.visitors,
          pets: values.pets,
          smoking: values.smoking,
          otherRules: '',
          photos: const [],
        ).toDraft(db.places.cities),
        submit: false,
      );
      expect(draft.status, ListingStatus.draft);
      expect(draft.ownerId, 'u-ramon');
      expect(isReadyToSubmit(draft), isFalse);
      expect((await services.properties.listByOwner('u-ramon')).first.id, draft.id);

      // A complete listing goes to review, since the demo asks for it.
      final live = db.properties.firstWhere((p) => p.id == 'sn-001');
      expect(isReadyToSubmit(live), isTrue);
      final sent = await services.properties.update(draft.id, live.draft, submit: true);
      expect(sent.status, ListingStatus.pending);
      expect(sent.rooms.every((r) => r.id.isNotEmpty), isTrue);

      final copy = await services.properties.duplicate('sn-002');
      expect(copy.name, 'Lahug Garden Studios (copy)');
      expect(copy.status, ListingStatus.draft);
      expect(copy.rooms.every((r) => r.occupied == 0 && r.status == RoomStatus.available), isTrue);

      expect(db.favorites['u-andrea'], contains('sn-002'));
      await services.properties.delete('sn-002');
      expect(db.propertyById('sn-002'), isNull);
      expect(db.favorites['u-andrea'], isNot(contains('sn-002')));
    });

    test('a full room closes itself, and savers hear when one opens', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final p = db.propertyById('sn-002')!;
      final reserved = p.rooms.firstWhere((r) => r.status == RoomStatus.reserved);

      final full = await services.rooms.save(p.id, reserved.copyWith(status: RoomStatus.available, occupied: 2));
      expect(full.rooms.firstWhere((r) => r.id == reserved.id).status, RoomStatus.full);

      final opened = await services.rooms.save(p.id, reserved.copyWith(status: RoomStatus.available, occupied: 1));
      expect(opened.rooms.firstWhere((r) => r.id == reserved.id).status, RoomStatus.available);
      final notice = db.notifications.firstWhere((n) => n.title == '${reserved.name} at ${p.name} is free again');
      expect(notice.userId, 'u-andrea');

      final added = await services.rooms.save(p.id, emptyRoom.copyWith(name: 'Room 9'));
      expect(added.rooms.last.id, isNotEmpty);
      final removed = await services.rooms.remove(p.id, added.rooms.last.id);
      expect(removed.rooms.any((r) => r.name == 'Room 9'), isFalse);

      expect(roomErrors(name: '', price: '100', capacity: '2', occupied: '3'), {
        'name': 'Name the room, e.g. “Room 2A”.',
        'price': 'At least ₱500.',
        'occupied': 'Can’t be more than the capacity.',
      });
    });

    test('verification needs documents and puts the owner in review', () async {
      final db = loadDb();
      final services = Services.demo(db);
      await services.users.enableOwner('u-andrea');
      expect(
        () => services.verification.submit(
          kind: VerificationKind.owner,
          subjectId: 'u-andrea',
          submittedBy: 'u-andrea',
          documents: const [],
        ),
        throwsA(isA<ServiceException>()),
      );
      await services.verification.submit(
        kind: VerificationKind.owner,
        subjectId: 'u-andrea',
        submittedBy: 'u-andrea',
        documents: const [VerificationDocument(label: 'Government ID', fileName: 'id.jpg')],
      );
      expect((await services.users.getById('u-andrea'))!.ownerVerificationStatus, VerificationStatus.pending);
      final requests = await services.verification.listForSubmitter('u-andrea');
      expect(requests.single.documents.single.fileName, 'id.jpg');

      await services.verification.submit(
        kind: VerificationKind.property,
        subjectId: 'sn-004',
        submittedBy: 'u-ramon',
        documents: const [VerificationDocument(label: 'Barangay permit', fileName: 'permit.pdf')],
      );
      expect(db.propertyById('sn-004')!.verificationStatus, VerificationStatus.pending);
    });

    test('owners see a renter’s card only after an inquiry, and the phone once accepted', () async {
      final db = loadDb();
      final services = Services.demo(db);
      final accepted = await services.users.getRenterCard('u-andrea', 'u-ramon');
      expect(accepted?.fullName, isNotEmpty);
      expect(accepted?.phoneNumber, isNotNull);
      final pending = await services.users.getRenterCard('u-paolo', 'u-ramon');
      expect(pending, isNotNull);
      expect(pending?.phoneNumber, isNull);
      final stranger = db.users.firstWhere(
        (u) => u.ownerEnabled && u.id != 'u-ramon' && !db.inquiries.any((i) => i.renterId == 'u-paolo'),
        orElse: () => db.users.firstWhere((u) => u.id == 'u-bea'),
      );
      expect(await services.users.getRenterCard('u-paolo', stranger.id), isNull);
    });
  });

  group('owner screens', () {
    late DemoDb db;

    Future<ProviderContainer> signedInAsRamon(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      db = loadDb();
      await tester.pumpWidget(
        ProviderScope(overrides: [servicesProvider.overrideWithValue(Services.demo(db))], child: const StayNearApp()),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(StayNearApp)));
      // Not awaited directly: the mock's delay only passes as the test clock is pumped.
      final signIn = container.read(sessionProvider.notifier).signInAsDemo('u-ramon');
      await tester.pump();
      await tester.pumpAndSettle();
      await signIn;
      container.read(routerProvider).go(Routes.ownerHome);
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> open(WidgetTester tester, ProviderContainer container, String path) async {
      container.read(routerProvider).push(path);
      await tester.pumpAndSettle();
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> letSnackBarsGo(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    }

    testWidgets('the overview counts the listings and lists what needs doing', (tester) async {
      await signedInAsRamon(tester);
      expect(find.text('Hi, Ramon'), findsOneWidget);
      expect(find.text('Live listings'), findsOneWidget);
      expect(find.text('3 inquiries waiting for your answer'), findsOneWidget);
      expect(find.text('Kamputhaw Room for Rent needs changes before it can go live'), findsOneWidget);
      expect(find.text('Mabolo Shared House is still a draft'), findsOneWidget);
      await letSnackBarsGo(tester);
    });

    testWidgets('an inquiry is accepted from the Inquiries tab', (tester) async {
      await signedInAsRamon(tester);
      await tapAndSettle(tester, find.byTooltip('Inquiries'));
      expect(find.textContaining('Waiting for you'), findsWidgets);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Accept').first);
      expect(find.textContaining('’s inquiry?'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Accept').last);
      expect(find.textContaining('They get a message in the chat.'), findsOneWidget);
      expect(db.inquiries.where((i) => i.status == InquiryStatus.accepted), hasLength(2));
      await letSnackBarsGo(tester);
    });

    testWidgets('a new listing is saved as a draft, then deleted from My properties', (tester) async {
      final container = await signedInAsRamon(tester);
      await letSnackBarsGo(tester);
      await open(tester, container, Routes.ownerNewProperty);
      expect(find.text('Add a property'), findsOneWidget);
      expect(find.text('2 of 6 sections complete'), findsOneWidget);

      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Save draft'));
      expect(find.text('Name the place before saving the draft.'), findsOneWidget);
      expect(find.text('Give the place a name of at least 3 characters.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Listing name'), 'Banilad Bedspace');
      await tester.pump();
      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Save draft'));
      expect(find.textContaining('Draft saved'), findsOneWidget);
      final saved = db.properties.firstWhere((p) => p.name == 'Banilad Bedspace');
      expect(saved.status, ListingStatus.draft);
      expect(find.text('Edit listing'), findsOneWidget);
      expect(find.text('All changes saved'), findsOneWidget);

      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Submit for review'));
      expect(find.textContaining('Some details are missing. Start with “Basics”'), findsOneWidget);
      expect(find.text('Write at least 40 characters: what’s nearby, what’s shared, who it suits.'), findsOneWidget);
      await letSnackBarsGo(tester);

      await open(tester, container, Routes.ownerProperties);
      expect(find.text('My properties'), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('More actions for Banilad Bedspace'));
      await tapAndSettle(tester, find.text('Delete'));
      expect(find.text('Delete Banilad Bedspace?'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete listing'));
      expect(find.text('Banilad Bedspace was deleted'), findsOneWidget);
      expect(db.properties.any((p) => p.name == 'Banilad Bedspace'), isFalse);
      await letSnackBarsGo(tester);
    });

    testWidgets('a room is added from the Rooms page', (tester) async {
      final container = await signedInAsRamon(tester);
      await letSnackBarsGo(tester);
      await open(tester, container, Routes.ownerRooms);
      expect(find.text('Slots taken'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Add room').first);
      expect(find.text('Add a room'), findsOneWidget);

      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Add room'));
      expect(find.text('Name the room, e.g. “Room 2A”.'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Room name'), 'Room 9');
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Add room'));
      expect(find.textContaining('Room 9 added to'), findsOneWidget);
      expect(db.properties.where((p) => p.rooms.any((r) => r.name == 'Room 9')), hasLength(1));
      await letSnackBarsGo(tester);
    });
  });

  group('messaging services', () {
    late DemoDb db;
    late Services services;

    setUp(() {
      db = loadDb();
      services = Services.demo(db);
    });

    Conversation chat(String id) => db.conversations.firstWhere((c) => c.id == id);

    test('a message updates the chat and tells the other person; reading clears both', () async {
      final sent = await services.messages.sendMessage('c-1', 'u-andrea', text: '  Is parking free?  ');
      expect(sent.text, 'Is parking free?');
      expect(sent.type, MessageType.text);
      expect(chat('c-1').lastMessage?.text, 'Is parking free?');
      expect(chat('c-1').unreadFor('u-ramon'), 1);
      final note = db.notifications.first;
      expect(note.userId, 'u-ramon');
      expect(note.type, NotificationType.message);
      expect(note.link, '/messages/c-1');
      expect(note.body, '“Is parking free?”');

      await services.messages.markRead('c-1', 'u-ramon');
      expect(chat('c-1').unreadFor('u-ramon'), 0);
      expect(
        db.messages.where((m) => m.conversationId == 'c-1' && m.senderId == 'u-andrea').every((m) => m.readAt != null),
        isTrue,
      );
      expect(db.notifications.where((n) => n.link == '/messages/c-1' && n.userId == 'u-ramon' && !n.read), isEmpty);
    });

    test('photos send without text; empty and outside messages are refused', () async {
      final photo = await services.messages.sendMessage('c-1', 'u-andrea', attachmentUrl: '/tmp/room.jpg');
      expect(photo.type, MessageType.image);
      expect(db.notifications.first.title, 'sent you a photo');
      await expectLater(
        services.messages.sendMessage('c-1', 'u-andrea', text: '   '),
        throwsA(isA<ServiceException>()),
      );
      await expectLater(services.messages.sendMessage('c-1', 'u-paolo', text: 'Hi'), throwsA(isA<ServiceException>()));
    });

    test('older messages load a page at a time, oldest first', () async {
      final latest = await services.messages.getMessages('c-1', limit: 3);
      expect(latest.messages, hasLength(3));
      expect(latest.nextCursor, isNotNull);
      final older = await services.messages.getMessages('c-1', cursor: latest.nextCursor, limit: 10);
      expect(older.messages, hasLength(4));
      expect(older.nextCursor, isNull);
      final all = [...older.messages, ...latest.messages];
      for (var i = 1; i < all.length; i++) {
        expect(all[i].createdAt.isBefore(all[i - 1].createdAt), isFalse);
      }
    });

    test('a blocked chat takes no messages until it is unblocked', () async {
      await services.messages.block('c-2', 'u-ramon');
      expect(chat('c-2').blockedBy, ['u-ramon']);
      await expectLater(
        services.messages.sendMessage('c-2', 'u-paolo', text: 'Hello?'),
        throwsA(isA<ServiceException>()),
      );
      await services.messages.unblock('c-2', 'u-ramon');
      expect(chat('c-2').blockedBy, isEmpty);
      await services.messages.sendMessage('c-2', 'u-paolo', text: 'Hello?');
    });

    test('one chat per renter and place; owners can’t message themselves', () async {
      final again = await services.messages.startConversation(
        propertyId: 'sn-001',
        renterId: 'u-andrea',
        ownerId: 'u-ramon',
      );
      expect(again.id, 'c-1');
      final fresh = await services.messages.startConversation(
        propertyId: 'sn-003',
        renterId: 'u-andrea',
        ownerId: 'u-ramon',
      );
      expect(fresh.lastMessage, isNull);
      expect(db.conversations, hasLength(7));
      await expectLater(
        services.messages.startConversation(propertyId: 'sn-003', renterId: 'u-ramon', ownerId: 'u-ramon'),
        throwsA(isA<ServiceException>()),
      );
    });

    test('chat lists and notifications update live', () async {
      final lists = <List<Conversation>>[];
      final notes = <List<AppNotification>>[];
      final a = services.messages.watchConversations('u-ramon').listen(lists.add);
      final b = services.notifications.watch('u-ramon').listen(notes.add);
      await services.messages.sendMessage('c-1', 'u-andrea', text: 'Hi again');
      await pumpEventQueue();
      expect(lists.last.first.id, 'c-1');
      expect(notes.last.first.title, 'sent you a message');
      await services.notifications.markAllRead('u-ramon');
      await pumpEventQueue();
      expect(notes.last.every((n) => n.read), isTrue);
      await a.cancel();
      await b.cancel();
    });

    test('notification links map to app screens', () {
      String? path(String link, [Workspace workspace = Workspace.renter]) => appPathForLink(link, workspace: workspace);
      expect(path('/messages/c-1'), Routes.conversation('c-1'));
      expect(path('/messages'), Routes.messages);
      expect(path('/messages', Workspace.owner), Routes.ownerMessages);
      expect(path('/renter/inquiries'), Routes.renterInquiries);
      expect(path('/owner/inquiries?tab=closed'), Routes.ownerInquiries);
      expect(path('/properties/sn-010'), Routes.property('sn-010'));
      expect(path('/owner/verification'), Routes.ownerVerification);
      expect(path('/account'), Routes.account);
      expect(path('/admin/reports'), isNull);
    });
  });

  group('messaging screens', () {
    late DemoDb db;

    Future<ProviderContainer> signedInAs(WidgetTester tester, String userId) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      db = loadDb();
      await tester.pumpWidget(
        ProviderScope(overrides: [servicesProvider.overrideWithValue(Services.demo(db))], child: const StayNearApp()),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(StayNearApp)));
      final signIn = container.read(sessionProvider.notifier).signInAsDemo(userId);
      await tester.pump();
      await tester.pumpAndSettle();
      await signIn;
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> letSnackBarsGo(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    }

    testWidgets('a renter reads a chat, which clears it, and replies', (tester) async {
      final container = await signedInAs(tester, 'u-andrea');
      container.read(routerProvider).go(Routes.messages);
      await tester.pumpAndSettle();
      expect(find.text('Messages'), findsWidgets);
      expect(find.text('Ramon C.'), findsOneWidget);
      expect(find.text('Unread · 1'), findsOneWidget);

      await tapAndSettle(tester, find.text('Ramon C.'));
      expect(find.textContaining('See you Saturday'), findsWidgets);
      // The safety note sits above the oldest message, at the top of the thread.
      await tester.scrollUntilVisible(
        find.textContaining('Don’t send a deposit'),
        300,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.up),
      );
      expect(db.conversations.firstWhere((c) => c.id == 'c-1').unreadFor('u-andrea'), 0);

      await tester.enterText(find.widgetWithText(TextField, 'Message Ramon'), 'Can I visit at 10?');
      await tester.pump();
      await tapAndSettle(tester, find.byTooltip('Send'));
      expect(find.text('Can I visit at 10?'), findsOneWidget);
      expect(db.messages.last.text, 'Can I visit at 10?');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('You: Can I visit at 10?'), findsOneWidget);
      expect(find.text('Unread · 0'), findsOneWidget);
    });

    testWidgets('an owner opens a chat from a notification and accepts the inquiry there', (tester) async {
      final container = await signedInAs(tester, 'u-ramon');
      container.read(routerProvider).push(Routes.notifications);
      await tester.pumpAndSettle();
      expect(find.text('Mark all as read'), findsOneWidget);
      await tapAndSettle(tester, find.textContaining('sent you 2 messages'));
      expect(find.text('Accept inquiry'), findsOneWidget);
      expect(db.notifications.firstWhere((n) => n.id == 'n-6').read, isTrue);

      await tapAndSettle(tester, find.text('Accept inquiry'));
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Accept'));
      expect(db.inquiries.firstWhere((i) => i.id == 'i-2').status, InquiryStatus.accepted);
      expect(find.textContaining('accepted the inquiry'), findsOneWidget);
      expect(find.text('Accept inquiry'), findsNothing);
      await letSnackBarsGo(tester);
    });

    testWidgets('Message owner on a listing opens an empty chat; blocking closes it', (tester) async {
      final container = await signedInAs(tester, 'u-andrea');
      container.read(routerProvider).push(Routes.property('sn-003'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Message owner'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Message owner'));
      expect(find.textContaining('Say hello.'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Conversation options'));
      await tapAndSettle(tester, find.text('Block Ramon C.'));
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Block'));
      expect(find.textContaining('You blocked Ramon C.'), findsOneWidget);
      expect(find.byTooltip('Send'), findsNothing);

      await letSnackBarsGo(tester);
      await tapAndSettle(tester, find.widgetWithText(OutlinedButton, 'Unblock'));
      expect(find.byTooltip('Send'), findsOneWidget);
      await letSnackBarsGo(tester);
    });
  });

  group('help and profile photo', () {
    test('a contact message gets a reference; a too-short one is refused', () async {
      final services = Services.demo(loadDb());
      final reference = await services.support.sendContactMessage(
        name: 'Andrea',
        email: 'andrea@example.com',
        topic: SupportTopic.listing,
        message: 'The listing photos do not match the place I visited.',
      );
      expect(reference, matches(RegExp(r'^SN-[0-9A-F]{6}$')));
      await expectLater(
        services.support.sendContactMessage(
          name: 'Andrea',
          email: 'andrea@example.com',
          topic: SupportTopic.general,
          message: 'Hi',
        ),
        throwsA(isA<ServiceException>()),
      );
    });

    test('a profile photo is set, kept on other edits, and removed with an empty value', () async {
      final db = loadDb();
      final services = Services.demo(db);
      await services.users.update('u-andrea', avatarUrl: '/data/photo.jpg');
      expect(db.userById('u-andrea')!.avatarUrl, '/data/photo.jpg');
      await services.users.update('u-andrea', city: 'Cebu City');
      expect(db.userById('u-andrea')!.avatarUrl, '/data/photo.jpg');
      await services.users.update('u-andrea', avatarUrl: '');
      expect(db.userById('u-andrea')!.avatarUrl, isNull);
    });

    Future<ProviderContainer> pumpGuest(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [servicesProvider.overrideWithValue(Services.demo(loadDb()))],
          child: const StayNearApp(),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(StayNearApp)));
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('the menu opens About and Questions; an answer opens', (tester) async {
      final container = await pumpGuest(tester);
      container.read(routerProvider).push(Routes.about);
      await tester.pumpAndSettle();
      expect(find.text('Find a room without scrolling a hundred posts.'), findsOneWidget);
      expect(find.text('For owners'), findsOneWidget);

      container.read(routerProvider).push(Routes.faq);
      await tester.pumpAndSettle();
      expect(find.textContaining('Deposits and rent are agreed directly'), findsNothing);
      await tapAndSettle(tester, find.text('Do I pay through StayNear?'));
      expect(find.textContaining('Deposits and rent are agreed directly'), findsOneWidget);
    });

    testWidgets('the contact form checks its fields, then gives a reference', (tester) async {
      final container = await pumpGuest(tester);
      container.read(routerProvider).push(Routes.contact);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Send message'));
      expect(find.text('Enter your name.'), findsOneWidget);
      expect(find.text('Tell us a bit more (at least 20 characters).'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Your name'), 'Lea Santos');
      await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'lea@example.com');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Message'),
        'How long does it take to review a new listing?',
      );
      await tester.pump();
      await tapAndSettle(tester, find.text('Send message'));
      expect(find.text('Message received'), findsOneWidget);
      expect(find.textContaining('SN-'), findsOneWidget);
    });
  });
}
