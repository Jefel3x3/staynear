import 'enums.dart';
import 'property.dart';

/// Search radius options, in km.
const radiusOptions = [1, 3, 5, 10];

class NearbyQuery {
  const NearbyQuery({required this.center, required this.label, required this.radiusKm});

  final GeoPoint center;

  /// Shown in the UI: "Near University of San Carlos"
  final String label;
  final int radiusKm;
}

/// Everything a renter can filter by. Mirrors `PropertyFilters` on the website.
class PropertyFilters {
  const PropertyFilters({
    this.query = '',
    this.province,
    this.city,
    this.types = const {},
    this.minPrice,
    this.maxPrice,
    this.roomTypes = const {},
    this.amenities = const {},
    this.availableOnly = false,
    this.furnishing = const {},
    this.gender,
    this.near,
  });

  /// Free text: city, municipality, province, barangay or landmark
  final String query;
  final String? province;
  final String? city;
  final Set<PropertyType> types;
  final int? minPrice;
  final int? maxPrice;
  final Set<RoomType> roomTypes;
  final Set<Amenity> amenities;
  final bool availableOnly;
  final Set<Furnishing> furnishing;
  final GenderPolicy? gender;
  final NearbyQuery? near;

  static const empty = PropertyFilters();
}

class PropertySearchParams {
  const PropertySearchParams({
    this.filters = PropertyFilters.empty,
    this.sort = SortOption.recommended,
    this.page = 1,
    this.pageSize = 12,
  });

  final PropertyFilters filters;
  final SortOption sort;
  final int page;
  final int pageSize;
}

class Paginated<T> {
  const Paginated({required this.items, required this.total, required this.page, required this.pageSize});

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;

  bool get hasMore => page * pageSize < total;
}
