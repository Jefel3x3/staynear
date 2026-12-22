import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity.dart';
import '../models/property.dart';
import '../models/user.dart' show RenterCard;
import '../services/services.dart';
import 'search.dart';
import 'session.dart';

/// The signed-in owner's listings, most recently changed first.
final ownerPropertiesProvider = FutureProvider.autoDispose<List<Property>>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.read(servicesProvider).properties.listByOwner(userId);
});

/// Inquiries the owner received, with their listings and the renters' cards.
class OwnerInquiries {
  const OwnerInquiries({required this.inquiries, required this.properties, required this.renters});

  final List<Inquiry> inquiries;
  final Map<String, Property> properties;
  final Map<String, RenterCard> renters;
}

final ownerInquiriesProvider = FutureProvider.autoDispose<OwnerInquiries>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return const OwnerInquiries(inquiries: [], properties: {}, renters: {});
  final services = ref.read(servicesProvider);
  final inquiries = await services.inquiries.listForOwner(userId);
  final owned = await services.properties.listByOwner(userId);
  final cards = await Future.wait(
    {for (final i in inquiries) i.renterId}.map((id) => services.users.getRenterCard(id, userId)),
  );
  return OwnerInquiries(
    inquiries: inquiries,
    properties: {for (final p in owned) p.id: p},
    renters: {for (final c in cards.nonNulls) c.id: c},
  );
});

/// The owner's verification requests (newest first) and listings.
final ownerVerificationProvider = FutureProvider.autoDispose<(List<VerificationRequest>, List<Property>)>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return (const <VerificationRequest>[], const <Property>[]);
  final services = ref.read(servicesProvider);
  return (await services.verification.listForSubmitter(userId), await services.properties.listByOwner(userId));
});

/// A renter's profile as an owner reviewing their inquiry sees it; null when private.
final renterCardProvider = FutureProvider.autoDispose.family<RenterCard?, String>((ref, renterId) async {
  final viewerId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (viewerId == null) return null;
  return ref.read(servicesProvider).users.getRenterCard(renterId, viewerId);
});

/// After an owner changes a listing, a room or an inquiry: everything that shows them.
void refreshOwnerData(WidgetRef ref) {
  ref
    ..invalidate(ownerPropertiesProvider)
    ..invalidate(ownerInquiriesProvider)
    ..invalidate(ownerVerificationProvider)
    ..invalidate(listingDetailsProvider)
    ..invalidate(mapResultsProvider);
}
