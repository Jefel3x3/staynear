/// Search: the first tab. Mirrors the phone layout of `ExplorePage` on the website:
/// search field, Filters / Sort / Map view, active filter chips, then the results as a
/// compact list (swipe to inquire or save) or as large cards.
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
  bool _cards = false;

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
            icon: Icon(_cards ? LucideIcons.list : LucideIcons.layoutGrid, size: 22),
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    items == null && _error == null
                        ? 'Searching…'
                        : _total == 0
                        ? 'No places found'
                        : '${pluralize(_total, 'place')} found',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.muted),
                  ),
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
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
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

  Widget _controls(SearchQuery query, int filterCount) {
    final chips = activeFilterChips(query.filters);
    final notifier = ref.read(searchQueryProvider.notifier);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder(
            valueListenable: _search,
            builder: (context, value, _) => TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: notifier.setText,
              decoration: InputDecoration(
                hintText: 'City, barangay or school',
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () {
                          _search.clear();
                          notifier.setText('');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ControlButton(
                  icon: LucideIcons.slidersHorizontal,
                  label: 'Filters',
                  badge: filterCount,
                  onPressed: _openFilters,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _SortButton(query: query)),
              const SizedBox(width: 8),
              Expanded(
                child: _ControlButton(
                  icon: LucideIcons.map,
                  label: 'Map view',
                  filled: true,
                  onPressed: () => context.push(Routes.map),
                ),
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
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
          ],
        ],
      ),
    );
  }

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
            itemBuilder: (context, i) => items == null
                ? const AspectRatio(
                    aspectRatio: 16 / 13,
                    child: ColoredBox(color: AppColors.line),
                  )
                : PropertyFeatureCard(items[i]),
          ),
        ),
      ];
    }
    return [
      if (items != null && items.isNotEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Swipe a place right to inquire, left to save.',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        ),
      const SliverToBoxAdapter(child: Divider(height: 1)),
      SliverList.builder(
        itemCount: items?.length ?? 6,
        itemBuilder: (context, i) => items == null ? const PropertyRowSkeleton() : PropertyListRow(items[i]),
      ),
    ];
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = 0,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final int badge;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : AppColors.ink;
    return Semantics(
      button: true,
      label: badge > 0 ? '$label, $badge on' : label,
      child: ExcludeSemantics(
        child: Material(
          color: filled ? AppColors.navy800 : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            side: filled ? BorderSide.none : const BorderSide(color: AppColors.lineStrong),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: fg),
                    ),
                  ),
                  if (badge > 0) ...[const SizedBox(width: 6), CountBubble(badge, color: AppColors.navy800)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SortButton extends ConsumerWidget {
  const _SortButton({required this.query});

  final SearchQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canDistance = query.filters.near != null;
    return Builder(
      builder: (context) => _ControlButton(
        icon: LucideIcons.arrowUpDown,
        label: 'Sort',
        onPressed: () async {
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
      ),
    );
  }
}

/// Lavender pill with an X that removes one filter.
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
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onRemove,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 84),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.navy800),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(LucideIcons.x, size: 14, color: AppColors.navy800),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
