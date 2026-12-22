import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/user.dart' show PublicOwner;
import '../services/services.dart';
import 'favorites.dart';
import 'session.dart';

/// The renter's inquiries with the listings and owners they're about.
class RenterInquiries {
  const RenterInquiries({required this.inquiries, required this.properties, required this.owners});

  final List<Inquiry> inquiries;
  final Map<String, Property> properties;
  final Map<String, PublicOwner> owners;
}

/// "My inquiries". Refreshed with `ref.invalidate` after sending or withdrawing one.
final renterInquiriesProvider = FutureProvider.autoDispose<RenterInquiries>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return const RenterInquiries(inquiries: [], properties: {}, owners: {});
  final services = ref.read(servicesProvider);
  final inquiries = await services.inquiries.listForRenter(userId);
  final properties = await services.properties.getMany({for (final i in inquiries) i.propertyId}.toList());
  final owners = await Future.wait({for (final i in inquiries) i.ownerId}.map(services.users.getPublicOwner));
  return RenterInquiries(
    inquiries: inquiries,
    properties: {for (final p in properties) p.id: p},
    owners: {for (final o in owners.nonNulls) o.id: o},
  );
});

/// The signed-in renter's pending or accepted inquiry for a listing, if any. The
/// listing page then offers the chat instead of a second inquiry.
final openInquiryProvider = FutureProvider.autoDispose.family<Inquiry?, String>((ref, propertyId) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return null;
  final inquiries = await ref.read(servicesProvider).inquiries.listForRenter(userId);
  return inquiries.where((i) => i.propertyId == propertyId && i.isOpen).firstOrNull;
});

/// The listings behind the saved hearts, in the order they were saved. A heart toggled
/// elsewhere refetches them; screens filter by the current hearts meanwhile, so the
/// list changes at once.
final savedPropertiesProvider = FutureProvider.autoDispose<List<Property>>((ref) async {
  final ids = ref.watch(favoritesProvider);
  if (ids.isEmpty) return const [];
  return ref.read(servicesProvider).properties.getMany(ids);
});

/// Recently viewed listings that are still live, newest first.
final recentlyViewedProvider = FutureProvider.autoDispose<List<Property>>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  final services = ref.read(servicesProvider);
  final ids = await services.recentlyViewed.list(userId);
  final properties = await services.properties.getMany(ids);
  return properties.where((p) => p.status == ListingStatus.active).toList();
});
