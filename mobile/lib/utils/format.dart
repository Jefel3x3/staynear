/// Display formats, matching `src/utils/format.ts` on the website.
library;

import 'dart:math';

import 'package:intl/intl.dart';

import '../models/property.dart';

final _peso = NumberFormat.currency(locale: 'en_US', symbol: '₱', decimalDigits: 0);
final _date = DateFormat('MMM d, y');
final _shortDate = DateFormat('MMM d');
final _time = DateFormat('h:mm a');

/// ₱8,500
String formatPeso(num amount) => _peso.format(amount);

/// ₱8.5k, for compact map pins
String formatPesoCompact(num amount) {
  if (amount < 1000) return '₱$amount';
  final thousands = amount / 1000;
  return '₱${thousands == thousands.roundToDouble() ? thousands.toInt() : thousands.toStringAsFixed(1)}k';
}

/// 850 m, 2.4 km
String formatDistance(double km) => km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

/// Jun 4, 2026
String formatDate(DateTime date) => _date.format(date.toLocal());

/// 3:42 PM
String formatTime(DateTime date) => _time.format(date.toLocal());

/// "Just now", "5 min ago", "3 h ago", "Yesterday", "3 days ago", "Jun 4"
String formatRelative(DateTime date, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final seconds = current.difference(date).inMilliseconds / 1000;
  if (seconds < 60) return 'Just now';
  final minutes = (seconds / 60).round();
  if (minutes < 60) return '$minutes min ago';
  final hours = (minutes / 60).round();
  if (hours < 24) return '$hours h ago';
  final days = (hours / 24).round();
  if (days == 1) return 'Yesterday';
  if (days < 7) return '$days days ago';
  final local = date.toLocal();
  return local.year == current.toLocal().year ? _shortDate.format(local) : _date.format(local);
}

/// "Today", "Yesterday", or a date, for chat day separators.
String formatDay(DateTime date, {DateTime? now}) {
  final a = (now ?? DateTime.now()).toLocal();
  final b = date.toLocal();
  final diff = DateTime(a.year, a.month, a.day).difference(DateTime(b.year, b.month, b.day)).inHours / 24;
  if (diff.round() == 0) return 'Today';
  if (diff.round() == 1) return 'Yesterday';
  return _date.format(b);
}

/// "1 room", "3 rooms"
String pluralize(int count, String singular, [String? plural]) =>
    '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';

/// "Andrea Reyes" → "AR"
String initials(String fullName) =>
    fullName.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).take(2).map((part) => part[0].toUpperCase()).join();

/// Straight-line distance between two points (haversine formula).
double distanceKm(GeoPoint a, GeoPoint b) {
  const earthRadiusKm = 6371.0;
  double rad(double degrees) => degrees * pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h = pow(sin(dLat / 2), 2) + cos(rad(a.lat)) * cos(rad(b.lat)) * pow(sin(dLng / 2), 2);
  return 2 * earthRadiusKm * asin(sqrt(h));
}
