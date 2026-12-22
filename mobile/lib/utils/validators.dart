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

/* ---------- Profile ---------- */

final _phone = RegExp(r'^(\+63|0)9\d{9}$');

/// Philippine mobile numbers: 09XX XXX XXXX or +63 9XX XXX XXXX. Empty is allowed.
String? validatePhone(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty || _phone.hasMatch(v.replaceAll(RegExp(r'[\s-]'), ''))) return null;
  return 'Use a mobile number like 0917 555 0142.';
}

/// "0917-555 0142" → "+63 917 555 0142"; empty → null.
String? normalizePhone(String value) {
  final digits = value.replaceAll(RegExp(r'[\s-]'), '');
  if (digits.isEmpty) return null;
  final local = digits.startsWith('+63') ? digits.substring(3) : digits.replaceFirst(RegExp('^0'), '');
  return '+63 ${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
}

/// A free-text field that may be left empty but has a length limit.
String? Function(String?) maxLength(int max) =>
    (value) => (value ?? '').trim().length > max ? 'Keep it under $max characters.' : null;

String? validateBudget(String? value) {
  final v = int.tryParse((value ?? '').trim());
  if (v == null) return 'Enter your monthly budget in pesos.';
  if (v < 500) return 'Budgets start at ₱500.';
  if (v > 200000) return 'That’s above what StayNear lists.';
  return null;
}

/// People staying. [overMessage] differs between the inquiry form and the profile.
String? Function(String?) validateOccupants({String overMessage = 'Up to 10 people.'}) => (value) {
  final v = int.tryParse((value ?? '').trim());
  if (v == null) return 'Enter how many people will stay.';
  if (v < 1) return 'At least 1 person.';
  if (v > 10) return overMessage;
  return null;
};

/// For the current password when changing it.
String? validateCurrentPassword(String? value) => (value ?? '').isEmpty ? 'Enter your current password.' : null;

/* ---------- Inquiries and reports ---------- */

const inquiryMessageMax = 1000;

String? validateInquiryMessage(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 20) return 'Write at least 20 characters so the owner knows a bit about you.';
  if (v.length > inquiryMessageMax) return 'Keep it under $inquiryMessageMax characters.';
  return null;
}

String? validateReportDetails(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 10) return 'Add a few details (at least 10 characters).';
  if (v.length > 1000) return 'Keep it under 1,000 characters.';
  return null;
}

/* ---------- Contact form ---------- */

String? validateContactName(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 2) return 'Enter your name.';
  if (v.length > 80) return 'Keep your name under 80 characters.';
  return null;
}

String? validateContactMessage(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 20) return 'Tell us a bit more (at least 20 characters).';
  if (v.length > 2000) return 'Keep it under 2,000 characters.';
  return null;
}
