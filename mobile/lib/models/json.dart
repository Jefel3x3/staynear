/// Small helpers for reading and writing JSON maps in the model classes.
library;

typedef Json = Map<String, dynamic>;

DateTime parseDate(Object? value) => DateTime.parse(value as String);

DateTime? parseDateOrNull(Object? value) => value == null ? null : DateTime.parse(value as String);

String? dateToJson(DateTime? value) => value?.toUtc().toIso8601String();

List<T> parseList<T>(Object? value, T Function(Json json) parse) => [
  for (final item in (value as List? ?? const [])) parse(item as Json),
];

List<String> parseStrings(Object? value) => [for (final item in (value as List? ?? const [])) item as String];

/// JSON numbers may arrive as int or double.
double toDouble(Object? value) => (value as num).toDouble();

int toInt(Object? value) => (value as num).toInt();
