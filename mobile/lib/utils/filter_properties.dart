/// Search rules, ported from `src/features/search/filterProperties.ts` so the app and
/// the website return the same places in the same order. The backend must apply them too.
library;

import '../models/enums.dart';
import '../models/property.dart';
import '../models/search.dart';
import 'format.dart';

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ñ': 'n', 'ç': 'c',
};

/// Lower case without accents, so "Dasmariñas" matches "dasmarinas".
String normalizeText(String text) {
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final char in lower.split('')) {
    out.write(_accents[char] ?? char);
  }
  return out.toString();
}

String _searchableText(Property p) => normalizeText(
  [
    p.name,
    p.location.street,
    p.location.barangay,
    p.location.city,
    p.location.province,
    p.location.region,
    p.location.landmark ?? '',
  ].join(' '),
);

bool matchesFilters(Property property, PropertyFilters filters) {
  final query = normalizeText(filters.query.trim());
  if (query.isNotEmpty) {
    final haystack = _searchableText(property);
    if (!query.split(RegExp(r'\s+')).every(haystack.contains)) return false;
  }
  if (filters.province != null && property.location.province != filters.province) return false;
  if (filters.city != null && property.location.city != filters.city) return false;
  if (filters.types.isNotEmpty && !filters.types.contains(property.type)) return false;

  final price = property.startingPrice;
  if (filters.minPrice != null && price < filters.minPrice!) return false;
  if (filters.maxPrice != null && price > filters.maxPrice!) return false;

  if (filters.roomTypes.isNotEmpty && !property.rooms.any((r) => filters.roomTypes.contains(r.type))) return false;
  if (filters.amenities.isNotEmpty) {
    final available = property.allAmenities.toSet();
    if (!filters.amenities.every(available.contains)) return false;
  }
  if (filters.availableOnly && !property.rooms.any((r) => r.isAvailable)) return false;
  if (filters.furnishing.isNotEmpty && !filters.furnishing.contains(property.furnishing)) return false;
  if (filters.gender != null && property.genderPolicy != filters.gender) return false;
  final near = filters.near;
  if (near != null && distanceKm(near.center, property.location) > near.radiusKm) return false;
  return true;
}

int _flag(bool value) => value ? 1 : 0;

List<Property> sortProperties(List<Property> properties, SortOption sort, PropertyFilters filters) {
  final sorted = [...properties];
  final center = filters.near?.center;
  switch (sort) {
    case SortOption.priceAsc:
      sorted.sort((a, b) => a.startingPrice - b.startingPrice);
    case SortOption.priceDesc:
      sorted.sort((a, b) => b.startingPrice - a.startingPrice);
    case SortOption.newest:
      sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case SortOption.distance:
      if (center != null) {
        sorted.sort((a, b) => distanceKm(center, a.location).compareTo(distanceKm(center, b.location)));
      }
    case SortOption.recommended:
      // Verified first, then places with open rooms, then the most viewed.
      sorted.sort((a, b) {
        final verified = _flag(b.isVerified) - _flag(a.isVerified);
        if (verified != 0) return verified;
        final open = _flag(b.rooms.any((r) => r.isAvailable)) - _flag(a.rooms.any((r) => r.isAvailable));
        if (open != 0) return open;
        return b.viewCount - a.viewCount;
      });
  }
  return sorted;
}

/// Number of filters set, for the "Filters 3" badge. Ignores the text query.
int countActiveFilters(PropertyFilters f) =>
    _flag(f.province != null) +
    _flag(f.city != null) +
    f.types.length +
    _flag(f.minPrice != null) +
    _flag(f.maxPrice != null) +
    f.roomTypes.length +
    f.amenities.length +
    _flag(f.availableOnly) +
    f.furnishing.length +
    _flag(f.gender != null) +
    _flag(f.near != null);

/// One removable chip per filter, labelled as on the website.
class FilterChipData {
  const FilterChipData(this.key, this.label, this.remove);

  final String key;
  final String label;
  final PropertyFilters Function(PropertyFilters) remove;
}

List<FilterChipData> activeFilterChips(PropertyFilters f) {
  final chips = <FilterChipData>[];
  final query = f.query.trim();
  if (query.isNotEmpty) chips.add(FilterChipData('q', '“$query”', (x) => x.copyWith(query: '')));
  if (f.near != null) {
    chips.add(
      FilterChipData('near', 'Within ${f.near!.radiusKm} km of ${f.near!.label}', (x) => x.copyWith(near: null)),
    );
  }
  if (f.city != null) {
    chips.add(FilterChipData('city', f.city!, (x) => x.copyWith(city: null)));
  } else if (f.province != null) {
    chips.add(FilterChipData('province', f.province!, (x) => x.copyWith(province: null)));
  }
  for (final type in f.types) {
    chips.add(FilterChipData('t-${type.wire}', type.label, (x) => x.copyWith(types: {...x.types}..remove(type))));
  }
  if (f.minPrice != null || f.maxPrice != null) {
    final label = f.minPrice != null && f.maxPrice != null
        ? '${formatPeso(f.minPrice!)}–${formatPeso(f.maxPrice!)}'
        : f.minPrice != null
        ? 'From ${formatPeso(f.minPrice!)}'
        : 'Up to ${formatPeso(f.maxPrice!)}';
    chips.add(FilterChipData('price', label, (x) => x.copyWith(minPrice: null, maxPrice: null)));
  }
  if (f.availableOnly) chips.add(FilterChipData('avail', 'Free rooms only', (x) => x.copyWith(availableOnly: false)));
  for (final room in f.roomTypes) {
    chips.add(
      FilterChipData('r-${room.wire}', room.label, (x) => x.copyWith(roomTypes: {...x.roomTypes}..remove(room))),
    );
  }
  for (final amenity in f.amenities) {
    chips.add(
      FilterChipData(
        'a-${amenity.wire}',
        amenity.label,
        (x) => x.copyWith(amenities: {...x.amenities}..remove(amenity)),
      ),
    );
  }
  for (final furnishing in f.furnishing) {
    chips.add(
      FilterChipData(
        'f-${furnishing.wire}',
        furnishing.label,
        (x) => x.copyWith(furnishing: {...x.furnishing}..remove(furnishing)),
      ),
    );
  }
  if (f.gender != null) chips.add(FilterChipData('gender', f.gender!.label, (x) => x.copyWith(gender: null)));
  return chips;
}
