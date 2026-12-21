import '../contracts.dart';
import 'demo_db.dart';

/// DEMO: saved places, newest first. Mirrors `src/services/mock/favorites.ts`.
class MockFavoriteService implements FavoriteService {
  MockFavoriteService(this._db);

  final DemoDb _db;

  @override
  Future<List<String>> getFavoriteIds(String userId) async {
    await _db.simulate();
    return [...?_db.favorites[userId]];
  }

  @override
  Future<void> add(String userId, String propertyId) async {
    await _db.simulate();
    final list = _db.favorites.putIfAbsent(userId, () => []);
    list
      ..remove(propertyId)
      ..insert(0, propertyId);
  }

  @override
  Future<void> remove(String userId, String propertyId) async {
    await _db.simulate();
    _db.favorites[userId]?.remove(propertyId);
  }
}

/// DEMO: the listings someone opened lately, newest first, at most 12.
class MockRecentlyViewedService implements RecentlyViewedService {
  MockRecentlyViewedService(this._db);

  final DemoDb _db;
  static const _limit = 12;

  @override
  Future<List<String>> list(String userId) async {
    await _db.simulate();
    return [...?_db.recentlyViewed[userId]];
  }

  @override
  Future<void> record(String userId, String propertyId) async {
    final list = _db.recentlyViewed.putIfAbsent(userId, () => []);
    list
      ..remove(propertyId)
      ..insert(0, propertyId);
    if (list.length > _limit) list.removeRange(_limit, list.length);
  }

  @override
  Future<void> remove(String userId, String propertyId) async {
    await _db.simulate();
    _db.recentlyViewed[userId]?.remove(propertyId);
  }

  @override
  Future<void> clear(String userId) async {
    await _db.simulate();
    _db.recentlyViewed.remove(userId);
  }
}
