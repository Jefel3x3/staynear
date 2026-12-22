import '../../models/enums.dart';
import '../../models/property.dart';
import '../../models/search.dart';
import '../../utils/filter_properties.dart';
import '../contracts.dart';
import 'demo_db.dart';
import 'mock_activity.dart';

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

  /// A submitted listing waits for review unless the platform lets it go straight live.
  ListingStatus get _submittedStatus =>
      _db.settings.requireListingReview ? ListingStatus.pending : ListingStatus.active;

  List<Room> _withRoomIds(List<Room> rooms) => [
    for (final r in rooms) r.id.isEmpty ? r.copyWith(id: _db.newId('r')) : r,
  ];

  Property _find(String id) => _db.propertyById(id) ?? _db.notFound('Listing');

  Property _store(Property property) {
    final i = _db.properties.indexWhere((p) => p.id == property.id);
    if (i < 0) {
      _db.properties.insert(0, property);
    } else {
      _db.properties[i] = property;
    }
    return property;
  }

  @override
  Future<Property> create(String ownerId, PropertyDraft draft, {required bool submit}) async {
    await _db.simulate();
    final now = DateTime.now().toUtc();
    return _store(
      Property(
        id: _db.newId('sn'),
        ownerId: ownerId,
        name: draft.name,
        type: draft.type,
        category: draft.category,
        description: draft.description,
        location: draft.location,
        terms: draft.terms,
        rooms: _withRoomIds(draft.rooms),
        amenities: draft.amenities,
        rules: draft.rules,
        photos: draft.photos,
        floorAreaSqm: draft.floorAreaSqm,
        genderPolicy: draft.genderPolicy,
        furnishing: draft.furnishing,
        status: submit ? _submittedStatus : ListingStatus.draft,
        verificationStatus: VerificationStatus.unverified,
        rejectionReason: null,
        reportCount: 0,
        viewCount: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<Property> update(String id, PropertyDraft draft, {required bool submit}) async {
    await _db.simulate();
    final property = _find(id);
    return _store(
      property.copyWith(
        draft: draft,
        rooms: _withRoomIds(draft.rooms),
        status: submit ? _submittedStatus : property.status,
        rejectionReason: submit ? null : property.rejectionReason,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<Property> duplicate(String id) async {
    await _db.simulate();
    final source = _find(id);
    final now = DateTime.now().toUtc();
    final d = source.draft;
    return _store(
      source.copyWith(
        id: _db.newId('sn'),
        draft: PropertyDraft(
          name: '${source.name} (copy)',
          type: d.type,
          category: d.category,
          description: d.description,
          location: d.location,
          terms: d.terms,
          rooms: d.rooms,
          amenities: d.amenities,
          rules: d.rules,
          photos: d.photos,
          floorAreaSqm: d.floorAreaSqm,
          genderPolicy: d.genderPolicy,
          furnishing: d.furnishing,
        ),
        rooms: [
          for (final r in source.rooms) r.copyWith(id: _db.newId('r'), occupied: 0, status: RoomStatus.available),
        ],
        status: ListingStatus.draft,
        verificationStatus: VerificationStatus.unverified,
        rejectionReason: null,
        reportCount: 0,
        viewCount: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<void> delete(String id) async {
    await _db.simulate();
    _find(id);
    _db.properties.removeWhere((p) => p.id == id);
    for (final ids in _db.favorites.values) {
      ids.remove(id);
    }
    for (final ids in _db.recentlyViewed.values) {
      ids.remove(id);
    }
  }
}

/// DEMO: rooms are stored inside their listing, as on the website.
class MockRoomService implements RoomService {
  MockRoomService(this._db);

  final DemoDb _db;

  @override
  Future<Property> save(String propertyId, Room room) async {
    await _db.simulate();
    final property = _db.propertyById(propertyId) ?? _db.notFound('Listing');
    // Keep status honest: a room can't be "available" when every slot is taken.
    final saved = room.copyWith(
      id: room.id.isEmpty ? _db.newId('r') : room.id,
      status: room.status == RoomStatus.available && room.occupied >= room.capacity ? RoomStatus.full : room.status,
    );
    final rooms = [...property.rooms];
    final i = rooms.indexWhere((r) => r.id == saved.id);
    final wasOpen = i >= 0 && rooms[i].status == RoomStatus.available;
    if (i >= 0) {
      rooms[i] = saved;
    } else {
      rooms.add(saved);
    }
    final updated = property.copyWith(rooms: rooms, updatedAt: DateTime.now().toUtc());
    _db.properties[_db.properties.indexWhere((p) => p.id == propertyId)] = updated;

    if (!wasOpen && saved.status == RoomStatus.available) {
      for (final entry in _db.favorites.entries) {
        if (entry.value.contains(propertyId)) {
          _db.notify(
            entry.key,
            NotificationType.availability,
            '${saved.name} at ${property.name} is free again',
            'You saved this place.',
            '/properties/$propertyId',
            property: updated,
          );
        }
      }
    }
    return updated;
  }

  @override
  Future<Property> remove(String propertyId, String roomId) async {
    await _db.simulate();
    final property = _db.propertyById(propertyId) ?? _db.notFound('Listing');
    final updated = property.copyWith(
      rooms: [
        for (final r in property.rooms)
          if (r.id != roomId) r,
      ],
      updatedAt: DateTime.now().toUtc(),
    );
    _db.properties[_db.properties.indexWhere((p) => p.id == propertyId)] = updated;
    return updated;
  }
}
