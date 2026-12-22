/// Search: the first tab. Mirrors the phone layout of `ExplorePage` on the website:
/// where you're searching, the search field with its filter button, "Places for rent"
/// with Map view, type chips, then the results as large photo cards (swipe to inquire
/// or save) or a compact list.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/enums.dart';
import '../models/property.dart';
import '../models/search.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/search.dart';
import '../theme/colors.dart';
import '../utils/filter_properties.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/property_cards.dart';
import '../widgets/tab_header.dart';
import 'filter_sheet.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  List<Property>? _items;
  int _total = 0;
  int _page = 1;
  bool _loadingMore = false;
  String? _error;
  int _request = 0;
  bool _cards = true;

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(searchQueryProvider).filters.query;
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    final query = ref.read(searchQueryProvider);
    final page = more ? _page + 1 : 1;
    setState(() {
      _error = null;
      if (more) _loadingMore = true;
    });
    try {
      final result = await ref
          .read(servicesProvider)
          .properties
          .search(PropertySearchParams(filters: query.filters, sort: query.sort, page: page));
      if (!mounted || request != _request) return;
      setState(() {
        _items = more ? [...?_items, ...result.items] : result.items;
        _total = result.total;
        _page = page;
        _loadingMore = false;
      });
    } on ServiceException catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e.message;
        _loadingMore = false;
      });
    }
  }

  Future<void> _openFilters() async {
    final current = ref.read(searchQueryProvider).filters;
    final next = await showFilterSheet(context, current);
    if (next != null) ref.read(searchQueryProvider.notifier).setFilters(next);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    ref.listen(searchQueryProvider, (previous, next) {
      if (_search.text != next.filters.query) _search.text = next.filters.query;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      setState(() => _items = null);
      _load();
    });
    final filterCount = countActiveFilters(query.filters);
    final items = _items;

    return Scaffold(
      appBar: TabHeader(
        actions: [
          IconButton(
            tooltip: _cards ? 'Show compact list' : 'Show large cards',
            icon: Icon(_cards ? LucideIcons.rows3 : LucideIcons.galleryVertical, size: 22),
            onPressed: () => setState(() => _cards = !_cards),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(child: _controls(query, filterCount)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items == null && _error == null
                                  ? 'Searching…'
                                  : _total == 0
                                  ? 'No places found'
                                  : '${pluralize(_total, 'place')} found',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.muted),
                            ),
                            if (items != null && items.isNotEmpty)
                              const Text(
                                'Swipe a place right to inquire, left to save.',
                                style: TextStyle(fontSize: 12, color: AppColors.muted),
                              ),
                          ],
                        ),
                      ),
                    ),
                    _SortButton(query: query),
                  ],
                ),
              ),
            ),
            ..._results(items, query, filterCount),
            if (items != null && items.length < _total)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Text(
                        'Showing ${items.length} of $_total',
                        style: const TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _loadingMore ? null : () => _load(more: true),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
                        child: _loadingMore
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Show more'),
                      ),
                    ],
                  ),
                ),
              )
            else
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  String _searchingLabel(PropertyFilters f) {
    if (f.near != null) return '${f.near!.label} · ${f.near!.radiusKm} km';
    if (f.query.trim().isNotEmpty) return '“${f.query.trim()}”';
    if (f.city != null) return f.city!;
    if (f.province != null) return f.province!;
    return 'All of the Philippines';
  }

  Widget _controls(SearchQuery query, int filterCount) {
    final chips = activeFilterChips(query.filters);
    final notifier = ref.read(searchQueryProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Searching', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(LucideIcons.mapPin, size: 16, color: AppColors.ink),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _searchingLabel(query.filters),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder(
                  valueListenable: _search,
                  builder: (context, value, _) => TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: notifier.setText,
                    decoration: InputDecoration(
                      hintText: 'City, barangay or school',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.8),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
                      border: _pillBorder,
                      enabledBorder: _pillBorder,
                      focusedBorder: _pillBorder.copyWith(
                        borderSide: const BorderSide(color: AppColors.charcoal, width: 1.5),
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(LucideIcons.search, size: 20, color: AppColors.ink),
                      ),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (value.text.isNotEmpty)
                              IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(LucideIcons.x, size: 18),
                                onPressed: () {
                                  _search.clear();
                                  notifier.setText('');
                                },
                              ),
                            _FilterCircle(count: filterCount, onPressed: _openFilters),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('Places for rent', style: Theme.of(context).textTheme.headlineMedium),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push(Routes.map),
                      style: TextButton.styleFrom(
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      child: const Text('Map view'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _TypeChips(
            selected: query.filters.types,
            onChanged: (types) => notifier.setFilters(query.filters.copyWith(types: types)),
          ),
          if (chips.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final chip in chips)
                    _FilterPill(
                      label: chip.label,
                      onRemove: () {
                        final next = chip.remove(query.filters);
                        if (chip.key == 'q') _search.clear();
                        notifier.setFilters(next);
                      },
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  static final _pillBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(28),
    borderSide: const BorderSide(color: AppColors.panelBorder),
  );

  List<Widget> _results(List<Property>? items, SearchQuery query, int filterCount) {
    if (_error != null && items == null) {
      return [
        SliverToBoxAdapter(
          child: ErrorState(title: 'We couldn’t load places', message: _error!, onRetry: _load),
        ),
      ];
    }
    if (items != null && items.isEmpty) {
      final notifier = ref.read(searchQueryProvider.notifier);
      final hasQuery = query.filters.query.trim().isNotEmpty;
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: LucideIcons.searchX,
            title: 'No places match this search',
            description: 'Try a wider budget, a bigger radius or fewer filters.',
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (filterCount > 0)
                  FilledButton(
                    onPressed: () => notifier.setFilters(query.filters.cleared()),
                    child: const Text('Clear filters'),
                  ),
                if (hasQuery || filterCount > 0)
                  OutlinedButton(
                    onPressed: () {
                      _search.clear();
                      notifier.setFilters(PropertyFilters.empty);
                    },
                    child: const Text('Show all places'),
                  ),
              ],
            ),
          ),
        ),
      ];
    }
    if (_cards) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: items?.length ?? 2,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, i) =>
                items == null ? const PropertyPhotoCardSkeleton() : PropertyPhotoCard(items[i]),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: DecoratedSliver(
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.lg)),
          sliver: SliverClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            sliver: SliverList.builder(
              itemCount: items?.length ?? 6,
              itemBuilder: (context, i) => items == null ? const PropertyRowSkeleton() : PropertyListRow(items[i]),
            ),
          ),
        ),
      ),
    ];
  }
}

/// The charcoal filter button inside the search field, with the number of filters on.
class _FilterCircle extends StatelessWidget {
  const _FilterCircle({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Filters',
    child: Semantics(
      button: true,
      label: count > 0 ? 'Filters, $count on' : 'Filters',
      excludeSemantics: true,
      child: Material(
        color: AppColors.charcoal,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 44,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                const Icon(LucideIcons.slidersHorizontal, size: 18, color: Colors.white),
                if (count > 0)
                  Positioned(
                    top: 2,
                    right: 0,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.charcoal),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// "All" plus one chip per kind of place, as in the reference. Several can be on.
class _TypeChips extends StatelessWidget {
  const _TypeChips({required this.selected, required this.onChanged});

  final Set<PropertyType> selected;
  final ValueChanged<Set<PropertyType>> onChanged;

  static const _order = [
    PropertyType.boardingHouse,
    PropertyType.dormitory,
    PropertyType.roomForRent,
    PropertyType.sharedAccommodation,
    PropertyType.studioUnit,
    PropertyType.apartment,
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        _Chip(label: 'All', selected: selected.isEmpty, onTap: () => onChanged(const {})),
        for (final type in _order)
          _Chip(
            label: type.plural,
            selected: selected.contains(type),
            onTap: () => onChanged(selected.contains(type) ? ({...selected}..remove(type)) : {...selected, type}),
          ),
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.charcoal : Colors.white.withValues(alpha: 0.72),
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.charcoal : AppColors.panelBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SortButton extends ConsumerWidget {
  const _SortButton({required this.query});

  final SearchQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canDistance = query.filters.near != null;
    return Builder(
      builder: (context) => Semantics(
        button: true,
        label: 'Sort: ${query.sort.label}',
        excludeSemantics: true,
        child: Material(
          color: Colors.white.withValues(alpha: 0.72),
          shape: const StadiumBorder(side: BorderSide(color: AppColors.panelBorder)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              final box = context.findRenderObject()! as RenderBox;
              final origin = box.localToGlobal(Offset(0, box.size.height + 4));
              final picked = await showMenu<SortOption>(
                context: context,
                position: RelativeRect.fromLTRB(origin.dx, origin.dy, origin.dx + box.size.width, 0),
                items: [
                  for (final option in SortOption.values)
                    CheckedPopupMenuItem(
                      value: option,
                      checked: option == query.sort,
                      enabled: option != SortOption.distance || canDistance,
                      child: Text(
                        option == SortOption.distance && !canDistance ? 'Nearest (pick a place first)' : option.label,
                      ),
                    ),
                ],
              );
              if (picked != null) ref.read(searchQueryProvider.notifier).setSort(picked);
            },
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.arrowUpDown, size: 16, color: AppColors.ink),
                    const SizedBox(width: 6),
                    Text(query.sort.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 2),
                    const Icon(LucideIcons.chevronDown, size: 16, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pill with an X that removes one filter.
class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Remove filter: $label',
    child: ExcludeSemantics(
      child: Material(
        color: Colors.white.withValues(alpha: 0.6),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.lineStrong)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRemove,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 84),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(LucideIcons.x, size: 14, color: AppColors.ink),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
