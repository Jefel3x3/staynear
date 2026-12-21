import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/property.dart';

/// The result of asking for the phone's location: a point, or a message to show.
typedef LocateResult = ({GeoPoint? point, String? error});

/// Asks for the person's location once, with a clear message for every way it can fail
/// (the same cases as `useGeolocation` on the website).
Future<LocateResult> locateMe() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return (point: null, error: 'Location is turned off on this phone. Turn it on, or pick a place from the list.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      return (
        point: null,
        error: 'StayNear isn’t allowed to use your location. Allow it in your phone’s settings, or pick a place from the list.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 12)),
    );
    return (point: GeoPoint(position.latitude, position.longitude), error: null);
  } on TimeoutException {
    return (point: null, error: 'Finding your location took too long. Try again, or pick a place from the list.');
  } catch (_) {
    return (
      point: null,
      error: 'Your phone couldn’t find your location. Try again outdoors, or pick a place from the list.',
    );
  }
}
