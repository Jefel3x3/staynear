// Saves a picture of every app screen with the demo data, for design reviews.
//
//   flutter test tool/capture_screens_test.dart --update-goldens --dart-define=OUT=before
//
// Pictures go to ../.impeccable/review/app-<OUT>/ (git-ignored). It is a test only so it
// can use Flutter's renderer; it changes nothing in the app. The test renderer has no
// fallback font, so the peso sign (missing from Urbanist) shows as a box here only.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staynear/app.dart';
import 'package:staynear/router/router.dart';
import 'package:staynear/services/mock/demo_db.dart';
import 'package:staynear/services/services.dart';
import 'package:staynear/state/session.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'after');

DemoDb _loadDb() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('assets/demo/$name').readAsStringSync()) as Map<String, dynamic>;
  return DemoDb.fromJson(read('fixtures.json'), read('places.json'), latency: () => Duration.zero, demoReplies: false);
}

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final file in files) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
  }

  await family('Urbanist', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Urbanist-$w.ttf',
  ]);
  await family('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
  await family('packages/lucide_icons_flutter/Lucide', ['packages/lucide_icons_flutter/assets/lucide.ttf']);
  await family('packages/lucide_icons_flutter/Lucide300', [
    'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf',
  ]);
}

/// [role] is null for a guest, else a demo user id; [path] is opened after signing in.
const _screens = <(String, String?, String)>[
  ('guest-explore', null, '/explore'),
  ('guest-saved', null, '/saved'),
  ('guest-menu', null, '/menu'),
  ('map', null, '/map'),
  ('sign-in', null, '/sign-in'),
  ('register', null, '/register'),
  ('forgot-password', null, '/forgot-password'),
  ('about', null, '/about'),
  ('faq', null, '/faq'),
  ('contact', null, '/contact'),
  ('renter-saved', 'u-andrea', '/saved'),
  ('renter-messages', 'u-andrea', '/messages'),
  ('renter-chat', 'u-andrea', '/chat/c-1'),
  ('renter-menu', 'u-andrea', '/menu'),
  ('renter-inquiries', 'u-andrea', '/inquiries'),
  ('renter-recent', 'u-andrea', '/recent'),
  ('notifications', 'u-andrea', '/notifications'),
  ('account', 'u-andrea', '/account'),
  ('list-your-property', 'u-andrea', '/list-your-property'),
  ('owner-home', 'u-ramon', '/owner'),
  ('owner-inquiries', 'u-ramon', '/owner/inquiries'),
  ('owner-messages', 'u-ramon', '/owner/messages'),
  ('owner-menu', 'u-ramon', '/owner/menu'),
  ('owner-properties', 'u-ramon', '/owner/properties'),
  ('owner-editor', 'u-ramon', '/owner/properties/sn-001/edit'),
  ('owner-rooms', 'u-ramon', '/owner/rooms'),
  ('owner-verification', 'u-ramon', '/owner/verification'),
  ('renter-profile', 'u-ramon', '/renters/u-andrea'),
];

/// Draws a second of frames. Not pumpAndSettle: some screens animate without end.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (name, role, path) in _screens) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      // Tests draw elevation as a solid outline unless real shadows are on; the switch must be back before the test ends.
      debugDisableShadows = false;

      final container = ProviderContainer(overrides: [servicesProvider.overrideWithValue(Services.demo(_loadDb()))]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const StayNearApp()));
      await tester.pumpAndSettle();
      if (role != null) {
        // The demo service waits on timers, which only run while frames are drawn.
        var done = false;
        unawaited(container.read(sessionProvider.notifier).signInAsDemo(role).whenComplete(() => done = true));
        for (var i = 0; i < 50 && !done; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(done, isTrue, reason: 'signing in as $role');
        await _frames(tester);
      }
      container.read(routerProvider).go(path);
      await _frames(tester);
      // Let photos decode, then draw them.
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pump();
      }
      await expectLater(find.byType(StayNearApp), matchesGoldenFile('../../.impeccable/review/app-$_out/$name.png'));
      // Let any welcome message or toast time out before the test ends.
      await tester.pump(const Duration(seconds: 6));
      await _frames(tester);
      debugDisableShadows = true;
    });
  }
}
