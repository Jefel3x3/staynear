import 'enums.dart';
import 'json.dart';

class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  factory GeoPoint.fromJson(Json json) => GeoPoint(toDouble(json['lat']), toDouble(json['lng']));

  Json toJson() => {'lat': lat, 'lng': lng};
}

class PropertyLocation extends GeoPoint {
  const PropertyLocation({
    required double lat,
    required double lng,
    required this.country,
    required this.region,
    required this.province,
    required this.city,
    required this.barangay,
    required this.street,
    required this.landmark,
  }) : super(lat, lng);

  final String country;
  final String region;
  final String province;
  final String city;
  final String barangay;
  final String street;

  /// Optional nearby landmark shown to renters: "5 min walk to USC Talamban"
  final String? landmark;

  /// "Talamban, Cebu City"
  String get short => [barangay, city].where((s) => s.isNotEmpty).join(', ');

  factory PropertyLocation.fromJson(Json json) => PropertyLocation(
    lat: toDouble(json['lat']),
    lng: toDouble(json['lng']),
    country: json['country'] as String,
    region: json['region'] as String,
    province: json['province'] as String,
    city: json['city'] as String,
    barangay: json['barangay'] as String,
    street: json['street'] as String,
    landmark: json['landmark'] as String?,
  );

  @override
  Json toJson() => {
    ...super.toJson(),
    'country': country,
    'region': region,
    'province': province,
    'city': city,
    'barangay': barangay,
    'street': street,
    'landmark': landmark,
  };
}

/// Amounts in PHP.
class RentalTerms {
  const RentalTerms({
    required this.monthlyRent,
    required this.securityDeposit,
    required this.advancePayment,
    required this.minimumStayMonths,
  });

  final int monthlyRent;
  final int securityDeposit;
  final int advancePayment;
  final int minimumStayMonths;

  factory RentalTerms.fromJson(Json json) => RentalTerms(
    monthlyRent: toInt(json['monthlyRent']),
    securityDeposit: toInt(json['securityDeposit']),
    advancePayment: toInt(json['advancePayment']),
    minimumStayMonths: toInt(json['minimumStayMonths']),
  );

  Json toJson() => {
    'monthlyRent': monthlyRent,
    'securityDeposit': securityDeposit,
    'advancePayment': advancePayment,
    'minimumStayMonths': minimumStayMonths,
  };
}

class HouseRules {
  const HouseRules({
    required this.curfew,
    required this.visitors,
    required this.pets,
    required this.smoking,
    required this.other,
  });

  /// "10:00 PM", or null when there is no curfew
  final String? curfew;
  final VisitorsPolicy visitors;
  final PetsPolicy pets;
  final SmokingPolicy smoking;
  final List<String> other;

  factory HouseRules.fromJson(Json json) => HouseRules(
    curfew: json['curfew'] as String?,
    visitors: parseWire(VisitorsPolicy.values, json['visitors'] as String),
    pets: parseWire(PetsPolicy.values, json['pets'] as String),
    smoking: parseWire(SmokingPolicy.values, json['smoking'] as String),
    other: parseStrings(json['other']),
  );

  Json toJson() => {
    'curfew': curfew,
    'visitors': visitors.wire,
    'pets': pets.wire,
    'smoking': smoking.wire,
    'other': other,
  };
}

/// Required for licensed stock photos; null for photos owners upload themselves.
class PhotoCredit {
  const PhotoCredit({required this.author, required this.license, required this.licenseUrl, required this.source});

  final String author;
  final String license;
  final String licenseUrl;
  final String source;

  factory PhotoCredit.fromJson(Json json) => PhotoCredit(
    author: json['author'] as String,
    license: json['license'] as String,
    licenseUrl: json['licenseUrl'] as String,
    source: json['source'] as String,
  );

  Json toJson() => {'author': author, 'license': license, 'licenseUrl': licenseUrl, 'source': source};
}

class PropertyPhoto {
  const PropertyPhoto({
    required this.id,
    required this.url,
    required this.thumbUrl,
    required this.alt,
    required this.isPrimary,
    required this.credit,
  });

  final String id;

  /// Full-size image (about 1280px wide): an `assets/` path in the demo, a URL later.
  final String url;

  /// Smaller copy for cards and thumbnails; falls back to [url].
  final String? thumbUrl;
  final String alt;
  final bool isPrimary;
  final PhotoCredit? credit;

  String get thumb => thumbUrl ?? url;

  PropertyPhoto copyWith({String? id, String? alt, bool? isPrimary}) => PropertyPhoto(
    id: id ?? this.id,
    url: url,
    thumbUrl: thumbUrl,
    alt: alt ?? this.alt,
    isPrimary: isPrimary ?? this.isPrimary,
    credit: credit,
  );

  factory PropertyPhoto.fromJson(Json json) => PropertyPhoto(
    id: json['id'] as String,
    url: json['url'] as String,
    thumbUrl: json['thumbUrl'] as String?,
    alt: json['alt'] as String,
    isPrimary: json['isPrimary'] as bool,
    credit: json['credit'] == null ? null : PhotoCredit.fromJson(json['credit'] as Json),
  );

  Json toJson() => {
    'id': id,
    'url': url,
    'thumbUrl': thumbUrl,
    'alt': alt,
    'isPrimary': isPrimary,
    'credit': credit?.toJson(),
  };
}

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.capacity,
    required this.occupied,
    required this.status,
    required this.amenities,
  });

  final String id;
  final String name;
  final RoomType type;

  /// Monthly price in PHP, per person for bedspace and shared rooms
  final int price;
  final int capacity;
  final int occupied;
  final RoomStatus status;
  final List<Amenity> amenities;

  int get openSlots => (capacity - occupied).clamp(0, capacity);

  /// Bedspace and shared rooms are priced per person.
  bool get perPerson => type == RoomType.bedspace || type == RoomType.shared;

  Room copyWith({
    String? id,
    String? name,
    RoomType? type,
    int? price,
    int? capacity,
    int? occupied,
    RoomStatus? status,
    List<Amenity>? amenities,
  }) => Room(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    price: price ?? this.price,
    capacity: capacity ?? this.capacity,
    occupied: occupied ?? this.occupied,
    status: status ?? this.status,
    amenities: amenities ?? this.amenities,
  );

  /// Same rule as `isRoomOpen` on the website.
  bool get isAvailable => status == RoomStatus.available && occupied < capacity;

  factory Room.fromJson(Json json) => Room(
    id: json['id'] as String,
    name: json['name'] as String,
    type: parseWire(RoomType.values, json['type'] as String),
    price: toInt(json['price']),
    capacity: toInt(json['capacity']),
    occupied: toInt(json['occupied']),
    status: parseWire(RoomStatus.values, json['status'] as String),
    amenities: [for (final a in parseStrings(json['amenities'])) parseWire(Amenity.values, a)],
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'type': type.wire,
    'price': price,
    'capacity': capacity,
    'occupied': occupied,
    'status': status.wire,
    'amenities': [for (final a in amenities) a.wire],
  };
}

class Property {
  const Property({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.type,
    required this.category,
    required this.description,
    required this.location,
    required this.terms,
    required this.rooms,
    required this.amenities,
    required this.rules,
    required this.photos,
    required this.floorAreaSqm,
    required this.genderPolicy,
    required this.furnishing,
    required this.status,
    required this.verificationStatus,
    required this.rejectionReason,
    required this.reportCount,
    required this.viewCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final PropertyType type;
  final PropertyCategory category;
  final String description;
  final PropertyLocation location;
  final RentalTerms terms;
  final List<Room> rooms;
  final List<Amenity> amenities;
  final HouseRules rules;
  final List<PropertyPhoto> photos;
  final double? floorAreaSqm;
  final GenderPolicy genderPolicy;
  final Furnishing furnishing;
  final ListingStatus status;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;
  final int reportCount;
  final int viewCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  PropertyPhoto? get primaryPhoto =>
      photos.isEmpty ? null : photos.firstWhere((p) => p.isPrimary, orElse: () => photos.first);

  List<Room> get openRooms => [
    for (final r in rooms)
      if (r.isAvailable) r,
  ];

  /// The lowest monthly price a renter can actually get right now (as on the website):
  /// the cheapest open room, else the cheapest room, else the unit's rent.
  int get startingPrice {
    final prices = [for (final r in openRooms) r.price];
    if (prices.isEmpty) prices.addAll(rooms.map((r) => r.price));
    return prices.isEmpty ? terms.monthlyRent : prices.reduce((a, b) => a < b ? a : b);
  }

  /// True when rooms have different prices, so the UI should say "from".
  bool get hasPriceRange => rooms.map((r) => r.price).toSet().length > 1;

  /// Free beds or units across every open room.
  int get openSlots => openRooms.fold(0, (sum, r) => sum + r.openSlots);

  /// Property-wide amenities plus those only some rooms have, in the standard order.
  List<Amenity> get allAmenities {
    final set = {...amenities, for (final r in rooms) ...r.amenities};
    return [
      for (final a in Amenity.values)
        if (set.contains(a)) a,
    ];
  }

  String get fullAddress =>
      [location.street, location.barangay, location.city, location.province].where((s) => s.isNotEmpty).join(', ');

  bool get isVerified => verificationStatus == VerificationStatus.verified;

  /// Room types this place offers, in the standard order.
  List<RoomType> get roomTypes {
    final set = {for (final r in rooms) r.type};
    return [
      for (final t in RoomType.values)
        if (set.contains(t)) t,
    ];
  }

  /// Pass `null` to clear [rejectionReason] or [floorAreaSqm]; leave it out to keep it.
  Property copyWith({
    String? id,
    String? ownerId,
    ListingStatus? status,
    VerificationStatus? verificationStatus,
    Object? rejectionReason = _keep,
    List<Room>? rooms,
    int? viewCount,
    int? reportCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    PropertyDraft? draft,
  }) {
    final d = draft ?? this.draft;
    return Property(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: d.name,
      type: d.type,
      category: d.category,
      description: d.description,
      location: d.location,
      terms: d.terms,
      rooms: rooms ?? d.rooms,
      amenities: d.amenities,
      rules: d.rules,
      photos: d.photos,
      floorAreaSqm: d.floorAreaSqm,
      genderPolicy: d.genderPolicy,
      furnishing: d.furnishing,
      status: status ?? this.status,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      rejectionReason: identical(rejectionReason, _keep) ? this.rejectionReason : rejectionReason as String?,
      reportCount: reportCount ?? this.reportCount,
      viewCount: viewCount ?? this.viewCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// The parts an owner edits.
  PropertyDraft get draft => PropertyDraft(
    name: name,
    type: type,
    category: category,
    description: description,
    location: location,
    terms: terms,
    rooms: rooms,
    amenities: amenities,
    rules: rules,
    photos: photos,
    floorAreaSqm: floorAreaSqm,
    genderPolicy: genderPolicy,
    furnishing: furnishing,
  );

  factory Property.fromJson(Json json) => Property(
    id: json['id'] as String,
    ownerId: json['ownerId'] as String,
    name: json['name'] as String,
    type: parseWire(PropertyType.values, json['type'] as String),
    category: parseWire(PropertyCategory.values, json['category'] as String),
    description: json['description'] as String,
    location: PropertyLocation.fromJson(json['location'] as Json),
    terms: RentalTerms.fromJson(json['terms'] as Json),
    rooms: parseList(json['rooms'], Room.fromJson),
    amenities: [for (final a in parseStrings(json['amenities'])) parseWire(Amenity.values, a)],
    rules: HouseRules.fromJson(json['rules'] as Json),
    photos: parseList(json['photos'], PropertyPhoto.fromJson),
    floorAreaSqm: json['floorAreaSqm'] == null ? null : toDouble(json['floorAreaSqm']),
    genderPolicy: parseWire(GenderPolicy.values, json['genderPolicy'] as String),
    furnishing: parseWire(Furnishing.values, json['furnishing'] as String),
    status: parseWire(ListingStatus.values, json['status'] as String),
    verificationStatus: parseWire(VerificationStatus.values, json['verificationStatus'] as String),
    rejectionReason: json['rejectionReason'] as String?,
    reportCount: toInt(json['reportCount'] ?? 0),
    viewCount: toInt(json['viewCount'] ?? 0),
    createdAt: parseDate(json['createdAt']),
    updatedAt: parseDate(json['updatedAt']),
  );

  Json toJson() => {
    'id': id,
    'ownerId': ownerId,
    'name': name,
    'type': type.wire,
    'category': category.wire,
    'description': description,
    'location': location.toJson(),
    'terms': terms.toJson(),
    'rooms': [for (final r in rooms) r.toJson()],
    'amenities': [for (final a in amenities) a.wire],
    'rules': rules.toJson(),
    'photos': [for (final p in photos) p.toJson()],
    'floorAreaSqm': floorAreaSqm,
    'genderPolicy': genderPolicy.wire,
    'furnishing': furnishing.wire,
    'status': status.wire,
    'verificationStatus': verificationStatus.wire,
    'rejectionReason': rejectionReason,
    'reportCount': reportCount,
    'viewCount': viewCount,
    'createdAt': dateToJson(createdAt),
    'updatedAt': dateToJson(updatedAt),
  };
}

const _keep = Object();

/// What an owner saves from the listing editor: a [Property] without its id, owner,
/// status and counters. Same as `PropertyDraft` on the website.
class PropertyDraft {
  const PropertyDraft({
    required this.name,
    required this.type,
    required this.category,
    required this.description,
    required this.location,
    required this.terms,
    required this.rooms,
    required this.amenities,
    required this.rules,
    required this.photos,
    required this.floorAreaSqm,
    required this.genderPolicy,
    required this.furnishing,
  });

  final String name;
  final PropertyType type;
  final PropertyCategory category;
  final String description;
  final PropertyLocation location;
  final RentalTerms terms;

  /// Rooms added in the editor have an empty id until the service assigns one.
  final List<Room> rooms;
  final List<Amenity> amenities;
  final HouseRules rules;
  final List<PropertyPhoto> photos;
  final double? floorAreaSqm;
  final GenderPolicy genderPolicy;
  final Furnishing furnishing;
}
