import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/property.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/renter.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/property_cards.dart';

/// Ported from src/pages/renter/RecentlyViewedPage.tsx.
class RecentScreen extends ConsumerWidget {
  const RecentScreen({super.key});

  Future<void> _remove(BuildContext context, WidgetRef ref, Property property) async {
    final messenger = ScaffoldMessenger.of(context);
    final userId = ref.read(sessionProvider).user!.id;
    try {
      await ref.read(servicesProvider).recentlyViewed.remove(userId, property.id);
      ref.invalidate(recentlyViewedProvider);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Removed ${property.name} from your history')));
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final ok = await confirmAction(
      context,
      title: 'Clear your viewing history?',
      description: 'Your saved places and inquiries stay as they are.',
      confirmLabel: 'Clear history',
    );
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(servicesProvider).recentlyViewed.clear(ref.read(sessionProvider).user!.id);
      ref.invalidate(recentlyViewedProvider);
      messenger.showSnackBar(const SnackBar(content: Text('History cleared')));
    } on ServiceException {
      messenger.showSnackBar(const SnackBar(content: Text('History wasn’t cleared. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final result = ref.watch(recentlyViewedProvider);
    final properties = result.value;

    Widget body;
    if (result.hasError && properties == null) {
      body = ErrorState(
        message: 'Your history didn’t load. Check your connection and try again.',
        onRetry: () => ref.invalidate(recentlyViewedProvider),
      );
    } else if (properties == null) {
      body = PropertyRowGroup(children: [for (var i = 0; i < 3; i++) const PropertyRowSkeleton()]);
    } else if (properties.isEmpty) {
      body = EmptyState(
        icon: LucideIcons.history,
        title: 'Nothing viewed yet',
        description: 'Places you open while signed in show up here, so you can find them again.',
        action: FilledButton(onPressed: () => context.go(Routes.explore), child: const Text('Find a place')),
      );
    } else {
      body = Padding(
        padding: const EdgeInsets.only(top: 8),
        child: PropertyRowGroup(
          children: [
            for (final p in properties)
              PropertyListRow(
                p,
                key: ValueKey(p.id),
                footer: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 4),
                    child: TextButton.icon(
                      onPressed: () => _remove(context, ref, p),
                      style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
                      icon: const Icon(LucideIcons.x, size: 16),
                      label: const Text('Remove from history'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recently viewed'),
        actions: [
          if (properties != null && properties.isNotEmpty)
            TextButton(
              onPressed: () => _clear(context, ref),
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              child: const Text('Clear history'),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(recentlyViewedProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                'The last places you opened, newest first. Only you can see this.',
                style: text.bodyMedium!.copyWith(color: AppColors.muted),
              ),
            ),
            body,
          ],
        ),
      ),
    );
  }
}
