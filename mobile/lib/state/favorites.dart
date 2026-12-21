import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/contracts.dart';
import '../services/services.dart';
import 'session.dart';

/// The signed-in person's saved places, newest first. Empty for guests.
///
/// Every heart in the app reads this, so they all change together.
class FavoritesNotifier extends Notifier<List<String>> {
  final _pending = <String>{};

  @override
  List<String> build() {
    final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
    if (userId != null) _fetch(userId);
    return const [];
  }

  Future<void> _fetch(String userId) async {
    try {
      final ids = await ref.read(servicesProvider).favorites.getFavoriteIds(userId);
      if (ref.mounted) state = ids;
    } on ServiceException {
      // The hearts stay empty; saving again still works.
    }
  }

  bool isPending(String propertyId) => _pending.contains(propertyId);

  /// Saves or unsaves a place and returns whether it is now saved. The heart changes at
  /// once and changes back if the call fails.
  Future<bool> toggle(String propertyId) async {
    final userId = ref.read(sessionProvider).user?.id;
    if (userId == null) throw const ServiceException('Sign in to save places.');
    if (!_pending.add(propertyId)) return state.contains(propertyId);
    final before = state;
    final save = !before.contains(propertyId);
    state = save ? [propertyId, ...before] : [...before.where((id) => id != propertyId)];
    try {
      final service = ref.read(servicesProvider).favorites;
      if (save) {
        await service.add(userId, propertyId);
      } else {
        await service.remove(userId, propertyId);
      }
      return save;
    } catch (_) {
      if (ref.mounted) state = before;
      throw const ServiceException('Your saved places didn’t update. Try again.');
    } finally {
      _pending.remove(propertyId);
    }
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, List<String>>(FavoritesNotifier.new);
