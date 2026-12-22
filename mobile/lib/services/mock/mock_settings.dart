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

/// DEMO: nothing is sent anywhere. The reference only exists on this phone.
class MockSupportService implements SupportService {
  MockSupportService(this._db);

  final DemoDb _db;

  @override
  Future<String> sendContactMessage({
    required String name,
    required String email,
    required SupportTopic topic,
    required String message,
  }) async {
    await _db.simulate();
    if (message.trim().length < 10) throw const ServiceException('Add a few more details so we can help.');
    return 'SN-${_db.newId('x').substring(2, 8).toUpperCase()}';
  }
}
