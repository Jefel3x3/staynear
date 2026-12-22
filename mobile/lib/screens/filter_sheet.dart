/// The Filters panel, as a tall bottom sheet. Mirrors `FilterPanel` and `FilterFields`
/// on the website: changes stay in a draft until "Show N places".
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/enums.dart';
import '../models/places.dart';
import '../models/search.dart';
import '../services/services.dart';
import '../theme/colors.dart';
import '../utils/location.dart';
import '../widgets/property_bits.dart';

const _budgetPresets = [
  (label: 'Under ₱3,000', min: null, max: 3000),
  (label: '₱3,000–6,000', min: 3000, max: 6000),
  (label: '₱6,000–10,000', min: 6000, max: 10000),
  (label: '₱10,000–15,000', min: 10000, max: 15000),
  (label: '₱15,000+', min: 15000, max: null),
];

/// Opens the panel. Returns the new filters, or null if the person closed it.
Future<PropertyFilters?> showFilterSheet(BuildContext context, PropertyFilters current) =>
    showModalBottomSheet<PropertyFilters>(
      context: context,
      isScrollControlled: true,
      // Over the tab bar, not inside the tab.
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(heightFactor: 0.92, child: FilterSheet(initial: current)),
    );

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final PropertyFilters initial;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late PropertyFilters _draft = widget.initial;
  late final _min = TextEditingController(text: widget.initial.minPrice?.toString() ?? '');
  late final _max = TextEditingController(text: widget.initial.maxPrice?.toString() ?? '');
  int? _count;
  Timer? _debounce;
  int _request = 0;
  bool _locating = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _countMatches();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  bool get _invalidBudget => _draft.minPrice != null && _draft.maxPrice != null && _draft.maxPrice! < _draft.minPrice!;

  void _set(PropertyFilters next) {
    setState(() => _draft = next);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _countMatches);
  }

  /// Live count for the "Show N places" button.
  Future<void> _countMatches() async {
    final request = ++_request;
    setState(() => _count = null);
    final page = await ref.read(servicesProvider).properties.search(PropertySearchParams(filters: _draft, pageSize: 1));
    if (mounted && request == _request) setState(() => _count = page.total);
  }

  void _setBudget(int? min, int? max) {
    _min.text = min?.toString() ?? '';
    _max.text = max?.toString() ?? '';
    _set(_draft.copyWith(minPrice: min, maxPrice: max));
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    final result = await locateMe();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _locationError = result.error;
    });
    if (result.point != null) {
      _set(
        _draft.copyWith(
          near: NearbyQuery(center: result.point!, label: 'Your location', radiusKm: _draft.near?.radiusKm ?? 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(servicesProvider).places;
    final text = Theme.of(context).textTheme;
    final count = _count;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
          child: Row(
            children: [
              Expanded(child: Text('Filters', style: text.titleLarge)),
              IconButton(
                tooltip: 'Close',
                icon: const Icon(LucideIcons.x, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              _location(places),
              _nearby(places),
              _Section(
                title: 'Type of place',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in PropertyType.values)
                      ChipToggle(
                        label: type.label,
                        icon: propertyTypeIcon(type),
                        pressed: _draft.types.contains(type),
                        onTap: () => _set(_draft.copyWith(types: _toggle(_draft.types, type))),
                      ),
                  ],
                ),
              ),
              _budget(),
              _Section(
                title: 'Availability',
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Only places with a free room or bed', style: TextStyle(fontSize: 14)),
                  value: _draft.availableOnly,
                  onChanged: (v) => _set(_draft.copyWith(availableOnly: v)),
                ),
              ),
              _Section(
                title: 'Room type',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final room in RoomType.values)
                      ChipToggle(
                        label: room.label,
                        pressed: _draft.roomTypes.contains(room),
                        onTap: () => _set(_draft.copyWith(roomTypes: _toggle(_draft.roomTypes, room))),
                      ),
                  ],
                ),
              ),
              _Section(
                title: 'Amenities',
                hint: 'Show places that have all of these.',
                child: LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    children: [
                      for (final amenity in Amenity.values)
                        SizedBox(
                          width: constraints.maxWidth / 2,
                          child: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            visualDensity: VisualDensity.compact,
                            value: _draft.amenities.contains(amenity),
                            onChanged: (_) => _set(_draft.copyWith(amenities: _toggle(_draft.amenities, amenity))),
                            title: Row(
                              children: [
                                Icon(amenityIcon(amenity), size: 16, color: AppColors.inkSoft),
                                const SizedBox(width: 6),
                                Flexible(child: Text(amenity.label, style: const TextStyle(fontSize: 14))),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              _Section(
                title: 'Furnishing',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in Furnishing.values)
                      ChipToggle(
                        label: option.label,
                        pressed: _draft.furnishing.contains(option),
                        onTap: () => _set(_draft.copyWith(furnishing: _toggle(_draft.furnishing, option))),
                      ),
                  ],
                ),
              ),
              _Section(
                title: 'Who can stay',
                last: true,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChipToggle(
                      label: 'Anyone',
                      radio: true,
                      pressed: _draft.gender == null,
                      onTap: () => _set(_draft.copyWith(gender: null)),
                    ),
                    for (final option in GenderPolicy.values)
                      ChipToggle(
                        label: option.label,
                        radio: true,
                        pressed: _draft.gender == option,
                        onTap: () => _set(_draft.copyWith(gender: option)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () {
                      _min.clear();
                      _max.clear();
                      setState(() => _locationError = null);
                      _set(_draft.cleared());
                    },
                    child: const Text('Clear all'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _invalidBudget ? null : () => Navigator.of(context).pop(_draft),
                    style: FilledButton.styleFrom(minimumSize: const Size(168, 48)),
                    child: Text(
                      count == null
                          ? 'Show places'
                          : count == 0
                          ? 'No matches yet'
                          : 'Show $count ${count == 1 ? 'place' : 'places'}',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _location(Places places) {
    final provinces = {for (final c in places.cities) c.province}.toList()..sort();
    final cities = [
      for (final c in places.cities)
        if (_draft.province == null || c.province == _draft.province) c.city,
    ]..sort();
    return _Section(
      title: 'Location',
      child: Row(
        children: [
          Expanded(
            child: _Select<String>(
              label: 'Province',
              value: _draft.province,
              anyLabel: 'Any province',
              items: [for (final p in provinces) (p, p)],
              onChanged: (p) {
                final cityStillFits = p == null || places.cities.any((c) => c.city == _draft.city && c.province == p);
                _set(_draft.copyWith(province: p, city: cityStillFits ? _draft.city : null));
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Select<String>(
              label: 'City or municipality',
              value: cities.contains(_draft.city) ? _draft.city : null,
              anyLabel: 'Any city',
              items: [for (final c in cities) (c, c)],
              onChanged: (c) => _set(_draft.copyWith(city: c)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nearby(Places places) {
    final near = _draft.near;
    final selectedLandmark = near == null ? null : places.landmarks.where((l) => l.name == near.label).firstOrNull;
    const groups = {
      LandmarkKind.school: 'Schools',
      LandmarkKind.workplace: 'Workplaces',
      LandmarkKind.landmark: 'Landmarks',
    };
    return _Section(
      title: 'Near a place',
      hint: 'Find places close to you, your school or your work.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: _locating ? null : _useMyLocation,
            icon: _locating
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(LucideIcons.locateFixed, size: 18),
            label: Text(_locating ? 'Finding you…' : 'Use my location'),
          ),
          if (_locationError != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(_locationError!, style: const TextStyle(fontSize: 13, color: AppColors.danger)),
            ),
          ],
          const SizedBox(height: 14),
          const _FieldCaption('Or choose a school, workplace or landmark'),
          DropdownButtonFormField<String>(
            initialValue: selectedLandmark?.name,
            key: ValueKey('landmark-${selectedLandmark?.name}'),
            isExpanded: true,
            style: _selectStyle(context),
            hint: const Text('Choose a place'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Choose a place')),
              for (final entry in groups.entries) ...[
                DropdownMenuItem(
                  enabled: false,
                  child: Text(
                    entry.value,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
                  ),
                ),
                for (final l in places.landmarks.where((l) => l.kind == entry.key))
                  DropdownMenuItem(
                    value: l.name,
                    child: Text('${l.name} · ${l.city}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              ],
            ],
            selectedItemBuilder: (context) => [
              const Text('Choose a place'),
              for (final entry in groups.entries) ...[
                const SizedBox.shrink(),
                for (final l in places.landmarks.where((l) => l.kind == entry.key))
                  Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ],
            onChanged: (name) {
              final landmark = places.landmarks.where((l) => l.name == name).firstOrNull;
              _set(
                _draft.copyWith(
                  near: landmark == null
                      ? null
                      : NearbyQuery(center: landmark, label: landmark.name, radiusKm: near?.radiusKm ?? 3),
                ),
              );
            },
          ),
          if (near != null) ...[
            const SizedBox(height: 14),
            Text.rich(
              TextSpan(
                text: 'Within this distance of ',
                children: [
                  TextSpan(
                    text: near.label,
                    style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.ink),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            _RadiusPicker(
              value: near.radiusKm,
              onChanged: (km) => _set(
                _draft.copyWith(
                  near: NearbyQuery(center: near.center, label: near.label, radiusKm: km),
                ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => _set(_draft.copyWith(near: null)),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
              child: const Text('Remove this place'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _budget() {
    int? parse(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), ''));
    InputDecoration money(String hint) => InputDecoration(
      hintText: hint,
      isDense: true,
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 14, right: 6),
        child: Text('₱', style: TextStyle(fontSize: 15, color: AppColors.muted)),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
    );
    return _Section(
      title: 'Monthly budget',
      hint: 'Based on the lowest price of a free room.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in _budgetPresets)
                ChipToggle(
                  label: preset.label,
                  radio: true,
                  pressed: _draft.minPrice == preset.min && _draft.maxPrice == preset.max,
                  onTap: () => _draft.minPrice == preset.min && _draft.maxPrice == preset.max
                      ? _setBudget(null, null)
                      : _setBudget(preset.min, preset.max),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldCaption('Minimum'),
                    TextField(
                      controller: _min,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                      decoration: money('No minimum'),
                      onChanged: (s) => _set(_draft.copyWith(minPrice: parse(s))),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldCaption('Maximum'),
                    TextField(
                      controller: _max,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                      decoration: money('No maximum'),
                      onChanged: (s) => _set(_draft.copyWith(maxPrice: parse(s))),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_invalidBudget) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: const Text(
                'The maximum is lower than the minimum.',
                style: TextStyle(fontSize: 13, color: AppColors.danger),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dropdown text at body size, in the app font (the default is a large title style).
TextStyle _selectStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w400, color: AppColors.ink);

Set<T> _toggle<T>(Set<T> set, T value) => set.contains(value) ? ({...set}..remove(value)) : {...set, value};

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.hint, this.last = false});

  final String title;
  final String? hint;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(bottom: last ? 0 : 20),
    padding: EdgeInsets.only(bottom: last ? 0 : 20),
    decoration: BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(hint!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ],
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _FieldCaption extends StatelessWidget {
  const _FieldCaption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
  );
}

class _Select<T> extends StatelessWidget {
  const _Select({
    required this.label,
    required this.value,
    required this.anyLabel,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final String anyLabel;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _FieldCaption(label),
      DropdownButtonFormField<T?>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        style: _selectStyle(context),
        items: [
          DropdownMenuItem<T?>(value: null, child: Text(anyLabel, maxLines: 1, overflow: TextOverflow.ellipsis)),
          for (final (v, text) in items)
            DropdownMenuItem<T?>(
              value: v,
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      ),
    ],
  );
}

/// 1, 3, 5 or 10 km, as a row of segments.
class _RadiusPicker extends StatelessWidget {
  const _RadiusPicker({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Search radius',
    child: Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.lineStrong),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          for (final km in radiusOptions)
            Expanded(
              child: Semantics(
                inMutuallyExclusiveGroup: true,
                checked: km == value,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(km),
                  child: AnimatedContainer(
                    duration: AppMotion.fast,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: km == value ? AppColors.charcoal : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Text(
                      '$km km',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: km == value ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A pill that toggles: charcoal when on, outlined when off. Same as `ChipToggle` on the website.
class ChipToggle extends StatelessWidget {
  const ChipToggle({
    super.key,
    required this.label,
    required this.pressed,
    required this.onTap,
    this.icon,
    this.radio = false,
  });

  final String label;
  final bool pressed;
  final VoidCallback onTap;
  final IconData? icon;

  /// One of a group, so screen readers say "selected" rather than "on".
  final bool radio;

  @override
  Widget build(BuildContext context) {
    final fg = pressed ? Colors.white : AppColors.ink;
    return Semantics(
      button: true,
      toggled: radio ? null : pressed,
      checked: radio ? pressed : null,
      inMutuallyExclusiveGroup: radio,
      child: Material(
        color: pressed ? AppColors.charcoal : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: pressed ? AppColors.charcoal : AppColors.lineStrong),
        ),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
                Text(
                  label,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
