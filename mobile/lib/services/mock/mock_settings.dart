import '../../models/activity.dart';
import '../contracts.dart';
import 'demo_db.dart';

class MockSettingsService implements SettingsService {
  MockSettingsService(this._db);

  final DemoDb _db;

  @override
  Future<PlatformSettings> get() async {
    await _db.simulate();
    return _db.settings;
  }
}
