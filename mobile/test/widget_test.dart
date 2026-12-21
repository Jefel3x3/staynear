import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staynear/app.dart';
import 'package:staynear/models/enums.dart';
import 'package:staynear/services/mock/demo_db.dart';
import 'package:staynear/services/services.dart';
import 'package:staynear/state/session.dart';
import 'package:staynear/utils/format.dart';

/// Loads the bundled demo data straight from disk, with no simulated delay.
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
      expect(find.text('Search comes in phase 2'), findsOneWidget);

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
      expect(find.text('Search comes in phase 2'), findsOneWidget);

      // Let the welcome message time out before the test ends.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });
}
