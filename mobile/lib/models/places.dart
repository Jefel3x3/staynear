import 'json.dart';
import 'property.dart';

/// A city StayNear launches in. Feeds suggestions and the location pickers only.
class CityOption extends GeoPoint {
  const CityOption({
    required this.city,
    required this.province,
    required this.region,
    required this.barangays,
    required double lat,
    required double lng,
  }) : super(lat, lng);

  final String city;
  final String province;
  final String region;
  final List<String> barangays;

  factory CityOption.fromJson(Json json) => CityOption(
    city: json['city'] as String,
    province: json['province'] as String,
    region: json['region'] as String,
    barangays: parseStrings(json['barangays']),
    lat: toDouble(json['lat']),
    lng: toDouble(json['lng']),
  );
}

enum LandmarkKind { school, workplace, landmark }

/// A place renters often search near: a school, a workplace or a landmark.
class Landmark extends GeoPoint {
  const Landmark({required this.name, required this.kind, required this.city, required double lat, required double lng})
    : super(lat, lng);

  final String name;
  final LandmarkKind kind;
  final String city;

  factory Landmark.fromJson(Json json) => Landmark(
    name: json['name'] as String,
    kind: LandmarkKind.values.byName(json['kind'] as String),
    city: json['city'] as String,
    lat: toDouble(json['lat']),
    lng: toDouble(json['lng']),
  );
}

class Places {
  const Places({required this.country, required this.cities, required this.landmarks});

  final String country;
  final List<CityOption> cities;
  final List<Landmark> landmarks;

  factory Places.fromJson(Json json) => Places(
    country: json['country'] as String,
    cities: parseList(json['cities'], CityOption.fromJson),
    landmarks: parseList(json['landmarks'], Landmark.fromJson),
  );
}
