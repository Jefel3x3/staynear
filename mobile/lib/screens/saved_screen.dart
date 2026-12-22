import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/property.dart';
import '../router/routes.dart';
import '../state/favorites.dart';
import '../state/renter.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/property_bits.dart';
import '../widgets/property_cards.dart';
import '../widgets/tab_header.dart';

enum _SavedSort {
  saved('Recently saved'),
  price('Lowest price'),
  open('Most rooms open');

  const _SavedSort(this.label);
  final String label;
}

int _openRooms(Property p) => p.rooms.where((r) => r.status == RoomStatus.available).length;

/// The Saved tab. Ported from src/pages/renter/SavedPage.tsx.
class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  var _sort = _SavedSort.saved;
  var _openOnly = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ids = ref.watch(favoritesProvider);
    final result = ref.watch(savedPropertiesProvider);

    // Keep the list in step with the hearts right away, before the refetch lands.
    final byId = {for (final p in result.value ?? const <Property>[]) p.id: p};
    final saved = [for (final id in ids) ?byId[id]];
    final listed = saved.where((p) => p.status == ListingStatus.active).toList();
    final unavailable = saved.where((p) => p.status != ListingStatus.active).toList();
    final shown = listed.where((p) => !_openOnly || _openRooms(p) > 0).toList();
    if (_sort == _SavedSort.price) shown.sort((a, b) => a.startingPrice.compareTo(b.startingPrice));
    if (_sort == _SavedSort.open) shown.sort((a, b) => _openRooms(b).compareTo(_openRooms(a)));
    final loading = result.isLoading && ids.any((id) => !byId.containsKey(id));

    Widget body;
    if (result.hasError && result.value == null) {
      body = ErrorState(
        message: 'Your saved places didn’t load. Check your connection and try again.',
        onRetry: () => ref.invalidate(savedPropertiesProvider),
      );
    } else if (loading) {
      body = Column(children: [for (var i = 0; i < 3; i++) const PropertyRowSkeleton()]);
    } else if (ids.isEmpty) {
      body = EmptyState(
        icon: LucideIcons.heart,
        title: 'Nothing saved yet',
        description: 'Save any listing with the heart to keep it here. In Search, swipe a place left to save it.',
        action: FilledButton(onPressed: () => context.go(Routes.explore), child: const Text('Find a place')),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (listed.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
              child: Row(
                children: [
                  PopupMenuButton<_SavedSort>(
                    tooltip: 'Sort saved places',
                    initialValue: _sort,
                    onSelected: (s) => setState(() => _sort = s),
                    itemBuilder: (_) => [
                      for (final s in _SavedSort.values)
                        CheckedPopupMenuItem(value: s, checked: s == _sort, child: Text(s.label)),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.arrowUpDown, size: 16, color: AppColors.muted),
                          const SizedBox(width: 6),
                          Text(_sort.label, style: text.labelLarge),
                          const Icon(LucideIcons.chevronDown, size: 16, color: AppColors.muted),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    flex: 3,
                    child: MergeSemantics(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Text('Rooms open only', style: text.bodyMedium, textAlign: TextAlign.end),
                          ),
                          Switch(value: _openOnly, onChanged: (v) => setState(() => _openOnly = v)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (listed.isNotEmpty) const Divider(height: 1),
          if (shown.isNotEmpty)
            for (final p in shown) PropertyListRow(p)
          else if (listed.isNotEmpty)
            EmptyState(
              icon: LucideIcons.search,
              title: 'No saved place has a room open',
              description: 'We’ll notify you when one does.',
              action: OutlinedButton(
                onPressed: () => setState(() => _openOnly = false),
                child: const Text('Show all saved places'),
              ),
            ),
          if (unavailable.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Semantics(header: true, child: Text('No longer listed', style: text.titleMedium)),
            ),
            for (final p in unavailable) _UnavailableRow(p),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: const TabHeader(title: 'Saved'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(savedPropertiesProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (ids.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  '${pluralize(ids.length, 'place')} you’ve saved. Owners can’t see your list.',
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

/// A saved place the owner took off StayNear, or that is back in review.
class _UnavailableRow extends ConsumerWidget {
  const _UnavailableRow(this.property);

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final photo = property.primaryPhoto;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox.square(
              dimension: 56,
              child: photo == null
                  ? const ColoredBox(
                      color: AppColors.page,
                      child: Icon(LucideIcons.imageOff, size: 20, color: AppColors.muted),
                    )
                  : Opacity(
                      opacity: 0.6,
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.matrix(_greyscale),
                        child: PropertyImage(photo.thumb, decodeWidth: 56),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(property.name, style: text.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  'Not listed right now. It may come back once the owner updates it.',
                  style: text.bodySmall!.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => toggleFavorite(context, ref, property),
            style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

const _greyscale = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
];
