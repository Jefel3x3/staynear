/// Full-screen map with a swipeable strip of places, as in the website's phone map.
/// Tapping a pin brings its card into view; swiping the strip highlights the pin.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/property.dart';
import '../state/search.dart';
import '../theme/colors.dart';
import '../utils/filter_properties.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/demo_map.dart';
import '../widgets/property_cards.dart';
import 'filter_sheet.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _strip = PageController(viewportFraction: 0.85);
  String? _selectedId;

  /// True while the strip scrolls because a pin was tapped, so it doesn't re-select.
  bool _jumping = false;

  static const _stripHeight = 140.0;

  @override
  void dispose() {
    _strip.dispose();
    super.dispose();
  }

  Future<void> _selectFromMap(String? id, List<Property> items) async {
    setState(() => _selectedId = id);
    final index = items.indexWhere((p) => p.id == id);
    if (index < 0 || !_strip.hasClients) return;
    _jumping = true;
    await _strip.animateToPage(index, duration: AppMotion.slow, curve: AppMotion.smooth);
    _jumping = false;
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(mapResultsProvider);
    final filterCount = countActiveFilters(query.filters);
    final items = results.value;
    final near = query.filters.near;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final markers = [
      for (final p in items ?? const <Property>[])
        MapMarker(
          id: p.id,
          position: p.location,
          label: formatPesoCompact(p.startingPrice),
          semanticLabel: '${p.name}, ${formatPeso(p.startingPrice)} a month',
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFEEF0EA),
      body: Stack(
        children: [
          Positioned.fill(
            bottom: _stripHeight + bottomInset,
            child: DemoMap(
              markers: markers,
              selectedId: _selectedId,
              onSelect: (id) => _selectFromMap(id, items ?? const []),
              focus: near == null ? null : MapFocus(position: near.center, label: near.label, radiusKm: near.radiusKm),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      elevation: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          boxShadow: AppShadows.raised,
                        ),
                        child: IconButton(
                          tooltip: 'Close map',
                          icon: const Icon(LucideIcons.x, size: 20),
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: AppShadows.raised),
                    child: FilledButton.icon(
                      onPressed: () async {
                        final next = await showFilterSheet(context, query.filters);
                        if (next != null) {
                          setState(() => _selectedId = null);
                          ref.read(searchQueryProvider.notifier).setFilters(next);
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.charcoal,
                        minimumSize: const Size(0, 44),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      icon: const Icon(LucideIcons.slidersHorizontal, size: 16),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Filters'),
                          if (filterCount > 0) ...[const SizedBox(width: 8), CountBubble(filterCount)],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _stripHeight + bottomInset,
            child: Container(
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: const BoxDecoration(
                color: AppColors.page,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: _buildStrip(results, items, filterCount),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStrip(AsyncValue<List<Property>> results, List<Property>? items, int filterCount) {
    if (results.hasError && items == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Couldn’t load places.', style: TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(width: 12),
          OutlinedButton(onPressed: () => ref.invalidate(mapResultsProvider), child: const Text('Try again')),
        ],
      );
    }
    if (items == null) return const Center(child: LoadingState(label: 'Finding places'));
    if (items.isEmpty) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('No places in this search.', style: TextStyle(fontSize: 14, color: AppColors.muted)),
          if (filterCount > 0) ...[
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () {
                final filters = ref.read(searchQueryProvider).filters;
                ref.read(searchQueryProvider.notifier).setFilters(filters.cleared());
              },
              child: const Text('Clear filters'),
            ),
          ],
        ],
      );
    }
    return Semantics(
      label: '${pluralize(items.length, 'place')} found',
      child: PageView.builder(
        controller: _strip,
        padEnds: false,
        itemCount: items.length,
        onPageChanged: (i) {
          if (!_jumping) setState(() => _selectedId = items[i].id);
        },
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.fromLTRB(i == 0 ? 16 : 6, 12, i == items.length - 1 ? 16 : 6, 12),
          child: PropertyMiniCard(items[i], selected: items[i].id == _selectedId),
        ),
      ),
    );
  }
}
