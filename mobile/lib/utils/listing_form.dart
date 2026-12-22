/// The listing editor's values, rules and conversions. Ported from
/// `src/features/owner/propertyForm.ts`; the error messages are the website's.
library;

import '../models/enums.dart';
import '../models/places.dart';
import '../models/property.dart';

/* ---------- Rooms ---------- */

/// A new room's starting values, as on the website.
const emptyRoom = Room(
  id: '',
  name: '',
  type: RoomType.private,
  price: 5000,
  capacity: 1,
  occupied: 0,
  status: RoomStatus.available,
  amenities: [],
);

/// Amenities that make sense per room; the rest are set on the whole property.
const roomAmenities = [
  Amenity.aircon,
  Amenity.electricFan,
  Amenity.privateBathroom,
  Amenity.sharedBathroom,
  Amenity.furnished,
  Amenity.wifi,
];

/// The room form's text, checked field by field. Returns field → message.
Map<String, String> roomErrors({
  required String name,
  required String price,
  required String capacity,
  required String occupied,
}) {
  final errors = <String, String>{};
  final n = name.trim();
  if (n.isEmpty) {
    errors['name'] = 'Name the room, e.g. “Room 2A”.';
  } else if (n.length > 40) {
    errors['name'] = 'Keep it under 40 characters.';
  }
  final p = int.tryParse(price.trim());
  if (p == null) {
    errors['price'] = 'Enter the monthly price in pesos.';
  } else if (p < 500) {
    errors['price'] = 'At least ₱500.';
  } else if (p > 500000) {
    errors['price'] = 'That’s above what StayNear lists.';
  }
  final c = int.tryParse(capacity.trim());
  if (c == null) {
    errors['capacity'] = 'Enter how many people fit.';
  } else if (c < 1) {
    errors['capacity'] = 'At least 1.';
  } else if (c > 20) {
    errors['capacity'] = 'Up to 20.';
  }
  final o = int.tryParse(occupied.trim());
  if (o == null) {
    errors['occupied'] = 'Enter how many slots are taken.';
  } else if (o < 0) {
    errors['occupied'] = 'Can’t be negative.';
  } else if (c != null && o > c) {
    errors['occupied'] = 'Can’t be more than the capacity.';
  }
  return errors;
}

/* ---------- Curfew: "22:00" <-> "10:00 PM" ---------- */

String toDisplayTime(String time) {
  final parts = time.split(':');
  final h = int.tryParse(parts.first) ?? 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return '${(h + 11) % 12 + 1}:${m.toString().padLeft(2, '0')} ${h >= 12 ? 'PM' : 'AM'}';
}

String fromDisplayTime(String? display) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(display ?? '');
  if (match == null) return '22:00';
  var hours = int.parse(match[1]!) % 12;
  if (match[3]!.toUpperCase() == 'PM') hours += 12;
  return '${hours.toString().padLeft(2, '0')}:${match[2]}';
}

/* ---------- The listing ---------- */

const maxListingPhotos = 12;

/// Everything the editor shows, with numbers kept as typed so empty fields can say
/// what's missing.
class ListingValues {
  const ListingValues({
    required this.name,
    required this.type,
    required this.category,
    required this.genderPolicy,
    required this.furnishing,
    required this.floorArea,
    required this.description,
    required this.province,
    required this.city,
    required this.barangay,
    required this.street,
    required this.landmark,
    required this.pin,
    required this.rooms,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.advancePayment,
    required this.minimumStay,
    required this.amenities,
    required this.hasCurfew,
    required this.curfewTime,
    required this.visitors,
    required this.pets,
    required this.smoking,
    required this.otherRules,
    required this.photos,
  });

  final String name;
  final PropertyType type;
  final PropertyCategory category;
  final GenderPolicy genderPolicy;
  final Furnishing furnishing;
  final String floorArea;
  final String description;
  final String province;
  final String city;
  final String barangay;
  final String street;
  final String landmark;
  final GeoPoint? pin;

  /// Rooms added in the editor have an empty id until the listing is saved.
  final List<Room> rooms;
  final String monthlyRent;
  final String securityDeposit;
  final String advancePayment;
  final String minimumStay;
  final Set<Amenity> amenities;
  final bool hasCurfew;

  /// "22:00"
  final String curfewTime;
  final VisitorsPolicy visitors;
  final PetsPolicy pets;
  final SmokingPolicy smoking;
  final String otherRules;
  final List<PropertyPhoto> photos;

  /// A new listing's starting values, as on the website.
  static const empty = ListingValues(
    name: '',
    type: PropertyType.boardingHouse,
    category: PropertyCategory.general,
    genderPolicy: GenderPolicy.mixed,
    furnishing: Furnishing.semiFurnished,
    floorArea: '',
    description: '',
    province: '',
    city: '',
    barangay: '',
    street: '',
    landmark: '',
    pin: null,
    rooms: [],
    monthlyRent: '5000',
    securityDeposit: '5000',
    advancePayment: '5000',
    minimumStay: '6',
    amenities: {},
    hasCurfew: false,
    curfewTime: '22:00',
    visitors: VisitorsPolicy.daytimeOnly,
    pets: PetsPolicy.notAllowed,
    smoking: SmokingPolicy.notAllowed,
    otherRules: '',
    photos: [],
  );

  factory ListingValues.fromProperty(Property p) {
    final area = p.floorAreaSqm;
    return ListingValues(
      name: p.name,
      type: p.type,
      category: p.category,
      genderPolicy: p.genderPolicy,
      furnishing: p.furnishing,
      floorArea: area == null ? '' : (area == area.roundToDouble() ? '${area.toInt()}' : '$area'),
      description: p.description,
      province: p.location.province,
      city: p.location.city,
      barangay: p.location.barangay,
      street: p.location.street,
      landmark: p.location.landmark ?? '',
      // Old drafts saved without a pin carry 0,0.
      pin: p.location.lat == 0 && p.location.lng == 0 ? null : GeoPoint(p.location.lat, p.location.lng),
      rooms: p.rooms,
      monthlyRent: '${p.terms.monthlyRent}',
      securityDeposit: '${p.terms.securityDeposit}',
      advancePayment: '${p.terms.advancePayment}',
      minimumStay: '${p.terms.minimumStayMonths}',
      amenities: {...p.amenities},
      hasCurfew: p.rules.curfew != null,
      curfewTime: fromDisplayTime(p.rules.curfew),
      visitors: p.rules.visitors,
      pets: p.rules.pets,
      smoking: p.rules.smoking,
      otherRules: p.rules.other.join('\n'),
      photos: p.photos,
    );
  }

  /// What the service stores. A missing pin falls back to the city centre for drafts.
  PropertyDraft toDraft(List<CityOption> cities, {String country = 'Philippines'}) {
    final cityOption = cities.where((c) => c.city == city).firstOrNull;
    int number(String text, int fallback) => int.tryParse(text.trim()) ?? fallback;
    return PropertyDraft(
      name: name.trim(),
      type: type,
      category: category,
      description: description.trim(),
      location: PropertyLocation(
        lat: pin?.lat ?? cityOption?.lat ?? 0,
        lng: pin?.lng ?? cityOption?.lng ?? 0,
        country: country,
        region: cityOption?.region ?? '',
        province: province,
        city: city,
        barangay: barangay.trim(),
        street: street.trim(),
        landmark: landmark.trim().isEmpty ? null : landmark.trim(),
      ),
      terms: RentalTerms(
        monthlyRent: number(monthlyRent, 0),
        securityDeposit: number(securityDeposit, 0),
        advancePayment: number(advancePayment, 0),
        minimumStayMonths: number(minimumStay, 1),
      ),
      rooms: rooms,
      amenities: [
        for (final a in Amenity.values)
          if (amenities.contains(a)) a,
      ],
      rules: HouseRules(
        curfew: hasCurfew ? toDisplayTime(curfewTime) : null,
        visitors: visitors,
        pets: pets,
        smoking: smoking,
        other: [
          for (final line in otherRules.split('\n'))
            if (line.trim().isNotEmpty) line.trim(),
        ],
      ),
      photos: [
        for (final (i, photo) in photos.indexed)
          photo.copyWith(
            alt: photo.alt.trim().isEmpty ? 'Photo ${i + 1} of ${name.trim()}' : photo.alt.trim(),
            isPrimary: i == 0,
          ),
      ],
      floorAreaSqm: double.tryParse(floorArea.trim()),
      genderPolicy: genderPolicy,
      furnishing: furnishing,
    );
  }
}

/// Field keys used by [listingErrors]. Photo descriptions are `photo:<id>`.
abstract final class ListingField {
  static const name = 'name';
  static const floorArea = 'floorArea';
  static const description = 'description';
  static const province = 'province';
  static const city = 'city';
  static const barangay = 'barangay';
  static const street = 'street';
  static const landmark = 'landmark';
  static const pin = 'pin';
  static const rooms = 'rooms';
  static const monthlyRent = 'monthlyRent';
  static const securityDeposit = 'securityDeposit';
  static const advancePayment = 'advancePayment';
  static const minimumStay = 'minimumStay';
  static const curfewTime = 'curfewTime';
  static const otherRules = 'otherRules';
  static const photos = 'photos';
  static String photo(String id) => 'photo:$id';
}

/// Every problem that stops the listing going to review. Returns field → message.
Map<String, String> listingErrors(ListingValues v) {
  final e = <String, String>{};
  final name = v.name.trim();
  if (name.length < 3) {
    e[ListingField.name] = 'Give the place a name of at least 3 characters.';
  } else if (name.length > 80) {
    e[ListingField.name] = 'Keep it under 80 characters.';
  }
  if (v.floorArea.trim().isNotEmpty) {
    final area = int.tryParse(v.floorArea.trim());
    if (area == null) {
      e[ListingField.floorArea] = 'Use whole square metres.';
    } else if (area < 4) {
      e[ListingField.floorArea] = 'At least 4 m².';
    } else if (area > 2000) {
      e[ListingField.floorArea] = 'That seems too large.';
    }
  }
  final description = v.description.trim();
  if (description.length < 40) {
    e[ListingField.description] = 'Write at least 40 characters: what’s nearby, what’s shared, who it suits.';
  } else if (description.length > 2000) {
    e[ListingField.description] = 'Keep it under 2,000 characters.';
  }

  if (v.province.isEmpty) e[ListingField.province] = 'Choose the province.';
  if (v.city.isEmpty) e[ListingField.city] = 'Choose the city or municipality.';
  final barangay = v.barangay.trim();
  if (barangay.length < 2) {
    e[ListingField.barangay] = 'Enter the barangay.';
  } else if (barangay.length > 60) {
    e[ListingField.barangay] = 'Keep it under 60 characters.';
  }
  final street = v.street.trim();
  if (street.length < 3) {
    e[ListingField.street] = 'Enter the street address.';
  } else if (street.length > 120) {
    e[ListingField.street] = 'Keep it under 120 characters.';
  }
  if (v.landmark.trim().length > 80) e[ListingField.landmark] = 'Keep it under 80 characters.';
  if (v.pin == null) e[ListingField.pin] = 'Pin the place on the map.';

  if (v.rooms.isEmpty) e[ListingField.rooms] = 'Add at least one room or unit.';

  String? peso(String text, String what, {int min = 0}) {
    final value = int.tryParse(text.trim());
    if (value == null) return 'Enter the $what in pesos.';
    if (value < min) return min == 0 ? 'Can’t be negative.' : 'At least ₱${min.toString()}.';
    if (value > 500000) return 'That’s above what StayNear lists.';
    return null;
  }

  final rent = peso(v.monthlyRent, 'monthly rent', min: 500);
  if (rent != null) e[ListingField.monthlyRent] = rent;
  final deposit = peso(v.securityDeposit, 'deposit');
  if (deposit != null) e[ListingField.securityDeposit] = deposit;
  final advance = peso(v.advancePayment, 'advance payment');
  if (advance != null) e[ListingField.advancePayment] = advance;
  final stay = int.tryParse(v.minimumStay.trim());
  if (stay == null) {
    e[ListingField.minimumStay] = 'Enter the minimum stay.';
  } else if (stay < 1) {
    e[ListingField.minimumStay] = 'At least 1 month.';
  } else if (stay > 24) {
    e[ListingField.minimumStay] = 'Up to 24 months.';
  }

  if (v.hasCurfew && v.curfewTime.isEmpty) e[ListingField.curfewTime] = 'Set the curfew time.';
  if (v.otherRules.length > 1000) e[ListingField.otherRules] = 'Keep it under 1,000 characters.';

  if (v.photos.isEmpty) {
    e[ListingField.photos] = 'Add at least one photo. Listings with 3 or more get more inquiries.';
  }
  for (final photo in v.photos) {
    final alt = photo.alt.trim();
    if (alt.length < 3) {
      e[ListingField.photo(photo.id)] = 'Describe the photo for people who can’t see it.';
    } else if (alt.length > 120) {
      e[ListingField.photo(photo.id)] = 'Keep it under 120 characters.';
    }
  }
  return e;
}

/// The editor's sections, in order, with the fields each one owns.
enum ListingSection {
  basics('Basics', 'What kind of place it is and who it suits.', [
    ListingField.name,
    ListingField.floorArea,
    ListingField.description,
  ]),
  location('Location', 'Renters search by distance, so pin the entrance.', [
    ListingField.province,
    ListingField.city,
    ListingField.barangay,
    ListingField.street,
    ListingField.landmark,
    ListingField.pin,
  ]),
  rooms('Rooms', 'Each room, bedspace or unit you rent out.', [ListingField.rooms]),
  terms('Rent and terms', 'What a renter pays to move in.', [
    ListingField.monthlyRent,
    ListingField.securityDeposit,
    ListingField.advancePayment,
    ListingField.minimumStay,
  ]),
  rules('Amenities and rules', 'What’s included and what the house expects.', [
    ListingField.curfewTime,
    ListingField.otherRules,
  ]),
  photos('Photos', 'Bright, honest photos of the rooms and shared spaces.', [ListingField.photos]);

  const ListingSection(this.title, this.description, this.fields);
  final String title;
  final String description;
  final List<String> fields;

  bool owns(String field) => fields.contains(field) || (this == photos && field.startsWith('photo:'));

  /// The first section with a problem, for "Start with …".
  static ListingSection? firstWithError(Map<String, String> errors) =>
      values.where((s) => errors.keys.any(s.owns)).firstOrNull;
}

/// Sections whose fields all pass.
Set<ListingSection> completeSections(Map<String, String> errors) => {
  for (final s in ListingSection.values)
    if (!errors.keys.any(s.owns)) s,
};

/// Every section passes, so the listing can go to review as is.
bool isReadyToSubmit(Property property) => listingErrors(ListingValues.fromProperty(property)).isEmpty;

/// Slots taken and offered across [properties], and how many rooms are open.
({int occupied, int capacity, int availableRooms}) occupancyOf(Iterable<Property> properties) {
  var occupied = 0, capacity = 0, available = 0;
  for (final r in properties.expand((p) => p.rooms)) {
    occupied += r.occupied;
    capacity += r.capacity;
    if (r.status == RoomStatus.available) available++;
  }
  return (occupied: occupied, capacity: capacity, availableRooms: available);
}
