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

  /// Pass `null` to clear an optional field: `copyWith(city: null)`. Leave it out to keep it.
  PropertyFilters copyWith({
    String? query,
    Object? province = _keep,
    Object? city = _keep,
    Set<PropertyType>? types,
    Object? minPrice = _keep,
    Object? maxPrice = _keep,
    Set<RoomType>? roomTypes,
    Set<Amenity>? amenities,
    bool? availableOnly,
    Set<Furnishing>? furnishing,
    Object? gender = _keep,
    Object? near = _keep,
  }) => PropertyFilters(
    query: query ?? this.query,
    province: province == _keep ? this.province : province as String?,
    city: city == _keep ? this.city : city as String?,
    types: types ?? this.types,
    minPrice: minPrice == _keep ? this.minPrice : minPrice as int?,
    maxPrice: maxPrice == _keep ? this.maxPrice : maxPrice as int?,
    roomTypes: roomTypes ?? this.roomTypes,
    amenities: amenities ?? this.amenities,
    availableOnly: availableOnly ?? this.availableOnly,
    furnishing: furnishing ?? this.furnishing,
    gender: gender == _keep ? this.gender : gender as GenderPolicy?,
    near: near == _keep ? this.near : near as NearbyQuery?,
  );

  /// Every filter cleared, keeping the text query.
  PropertyFilters cleared() => PropertyFilters(query: query);
}

const _keep = Object();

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
