import '../../models/enums.dart';
import '../../models/property.dart';
import '../../models/search.dart';
import '../../utils/filter_properties.dart';
import '../contracts.dart';
import 'demo_db.dart';

/// DEMO: listings from the in-memory fixtures. Mirrors `src/services/mock/properties.ts`.
class MockPropertyService implements PropertyService {
  MockPropertyService(this._db);

  final DemoDb _db;

  @override
  Future<Paginated<Property>> search(PropertySearchParams params) async {
    await _db.simulate();
    final matches = _db.properties.where((p) => _db.isListed(p) && matchesFilters(p, params.filters)).toList();
    final sorted = sortProperties(matches, params.sort, params.filters);
    final start = (params.page - 1) * params.pageSize;
    return Paginated(
      items: sorted.skip(start).take(params.pageSize).toList(),
      total: sorted.length,
      page: params.page,
      pageSize: params.pageSize,
    );
  }

  @override
  Future<Property?> getById(String id) async {
    await _db.simulate();
    return _db.propertyById(id);
  }

  @override
  Future<Property?> getListing(String id, String? viewerId) async {
    await _db.simulate();
    final property = _db.propertyById(id);
    if (property == null) return null;
    if (property.ownerId == viewerId) return property;
    return _db.isListed(property) ? property : null;
  }

  @override
  Future<void> recordView(String id, String? viewerId) async {
    final index = _db.properties.indexWhere((p) => p.id == id);
    if (index < 0) return;
    final property = _db.properties[index];
    if (property.status != ListingStatus.active || property.ownerId == viewerId) return;
    _db.properties[index] = property.copyWith(viewCount: property.viewCount + 1);
  }

  @override
  Future<List<Property>> getMany(List<String> ids) async {
    await _db.simulate();
    // Keep the caller's order (e.g. most recently saved first).
    return [for (final id in ids) ?_db.propertyById(id)];
  }

  @override
  Future<List<Property>> listByOwner(String ownerId) async {
    await _db.simulate();
    return _db.properties.where((p) => p.ownerId == ownerId).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }
}
