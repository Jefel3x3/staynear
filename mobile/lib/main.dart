import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/mock/demo_db.dart';
import 'services/services.dart';
import 'theme/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the status and navigation bars; screens pad themselves.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemUi);

  // DEMO: the backend phase replaces this with Firebase setup.
  final db = await DemoDb.load(rootBundle);

  runApp(ProviderScope(overrides: [servicesProvider.overrideWithValue(Services.demo(db))], child: const StayNearApp()));
}
