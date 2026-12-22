/// Form rules shared by the sign-in screens, matching the website's
/// src/features/auth/schemas.ts. Each returns the message to show, or null if the value
/// is fine.
library;

/// What a new password needs. The sign-up and reset screens tick these off as people type.
final passwordRules = <({String label, bool Function(String) test})>[
  (label: 'At least 8 characters', test: (v) => v.length >= 8),
  (label: 'A letter', test: (v) => RegExp('[a-z]', caseSensitive: false).hasMatch(v)),
  (label: 'A number', test: (v) => RegExp(r'\d').hasMatch(v)),
];

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? validateEmail(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Enter your email address.';
  if (!_email.hasMatch(v)) return 'Enter a valid email address.';
  return null;
}

/// For signing in: any password, as long as there is one.
String? validateSignInPassword(String? value) => (value ?? '').isEmpty ? 'Enter your password.' : null;

/// For a password someone is choosing.
String? validateNewPassword(String? value) {
  final v = value ?? '';
  if (v.length > 72) return 'Use 72 characters or fewer.';
  final missing = [
    for (final rule in passwordRules)
      if (!rule.test(v)) rule.label.toLowerCase(),
  ];
  return missing.isEmpty ? null : 'Your password needs: ${missing.join(', ')}.';
}

String? validateFullName(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 2) return 'Enter your full name.';
  if (v.length > 80) return 'Keep your name under 80 characters.';
  if (!v.contains(' ')) return 'Enter your first and last name.';
  return null;
}

/// The "type it again" field. [emptyMessage] differs between sign-up and reset.
String? Function(String?) validateConfirmPassword(String Function() password, {required String emptyMessage}) =>
    (value) {
      final v = value ?? '';
      if (v.isEmpty) return emptyMessage;
      if (v != password()) return 'The passwords don’t match.';
      return null;
    };
