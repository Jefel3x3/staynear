import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/property.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/owner.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../utils/listing_form.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/owner_bits.dart';
import '../widgets/room_sheet.dart';

/// Rooms across every listing. Ported from src/pages/owner/OwnerRoomsPage.tsx.
class OwnerRoomsScreen extends ConsumerStatefulWidget {
  const OwnerRoomsScreen({super.key});

  @override
  ConsumerState<OwnerRoomsScreen> createState() => _OwnerRoomsScreenState();
}

class _OwnerRoomsScreenState extends ConsumerState<OwnerRoomsScreen> {
  /// Empty for all properties.
  String _propertyFilter = '';
  RoomStatus? _statusFilter;
  int _filterGeneration = 0;

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(persist: false, content: Text(message)));

  Future<void> _edit(Property property, Room? room) async {
    final services = ref.read(servicesProvider);
    final saved = await showRoomSheet(
      context,
      room: room,
      eyebrow: property.name,
      onSave: (r) => services.rooms.save(property.id, r),
    );
    if (saved == null || !mounted) return;
    refreshOwnerData(ref);
    _toast(room == null ? '${saved.name} added to ${property.name}' : '${saved.name} saved');
  }

  Future<void> _remove(Property property, Room room) async {
    final ok = await confirmAction(
      context,
      title: 'Remove ${room.name}?',
      description: 'It disappears from ${property.name}. Inquiries about it stay in your inbox.',
      confirmLabel: 'Remove room',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(servicesProvider).rooms.remove(property.id, room.id);
      if (!mounted) return;
      refreshOwnerData(ref);
      _toast('${room.name} removed');
    } on ServiceException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('The room wasn’t removed. Try again.');
    }
  }

  void _clearFilters() => setState(() {
    _propertyFilter = '';
    _statusFilter = null;
    _filterGeneration++;
  });

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(ownerPropertiesProvider);
    final properties = result.value;

    Widget body;
    if (result.hasError && properties == null) {
      body = ErrorState(
        message: 'Your rooms didn’t load. Check your connection and try again.',
        onRetry: () => ref.invalidate(ownerPropertiesProvider),
      );
    } else if (properties == null) {
      body = const LoadingState(label: 'Loading your rooms');
    } else if (properties.isEmpty) {
      body = EmptyState(
        icon: LucideIcons.building,
        title: 'No properties yet',
        description: 'Rooms belong to a property. Add one first.',
        action: FilledButton(
          onPressed: () => context.push(Routes.ownerNewProperty),
          child: const Text('Add a property'),
        ),
      );
    } else {
      final totals = occupancyOf(properties);
      final roomCount = properties.fold(0, (sum, p) => sum + p.rooms.length);
      final propertyFilter = properties.any((p) => p.id == _propertyFilter) ? _propertyFilter : '';
      final shown = [
        for (final p in properties)
          if (propertyFilter.isEmpty || p.id == propertyFilter)
            (
              property: p,
              rooms: [
                for (final r in p.rooms)
                  if (_statusFilter == null || r.status == _statusFilter) r,
              ],
            ),
      ].where((e) => e.rooms.isNotEmpty || (_statusFilter == null && propertyFilter == e.property.id)).toList();

      body = RefreshIndicator(
        onRefresh: () {
          ref.invalidate(ownerPropertiesProvider);
          return ref.read(ownerPropertiesProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Text(
              'Keep availability current. Renters who saved a place hear when a room opens up.',
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            StatGrid(
              children: [
                StatTile(
                  icon: LucideIcons.bedDouble,
                  label: 'Slots taken',
                  value: '${totals.occupied}/${totals.capacity}',
                  note: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Meter(
                      value: totals.occupied,
                      max: totals.capacity,
                      label: 'Slots taken across all properties',
                    ),
                  ),
                ),
                StatTile(
                  icon: LucideIcons.doorOpen,
                  label: 'Rooms open',
                  value: '${totals.availableRooms}',
                  note: const Text('Shown as available to renters'),
                ),
                StatTile(
                  icon: LucideIcons.building,
                  label: 'Rooms in total',
                  value: '$roomCount',
                  note: Text('Across ${pluralize(properties.length, 'property', 'properties')}'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SelectField<String>(
              key: ValueKey('property-$_filterGeneration'),
              label: 'Property',
              value: propertyFilter,
              items: [('', 'All properties'), for (final p in properties) (p.id, p.name)],
              onChanged: (v) => setState(() => _propertyFilter = v),
            ),
            const SizedBox(height: 12),
            SelectField<RoomStatus?>(
              key: ValueKey('status-$_filterGeneration'),
              label: 'Status',
              value: _statusFilter,
              items: [(null, 'Any status'), for (final s in RoomStatus.values) (s, s.label)],
              onChanged: (v) => setState(() => _statusFilter = v),
            ),
            const SizedBox(height: 20),
            if (shown.isEmpty)
              EmptyState(
                icon: LucideIcons.bedDouble,
                title: 'No rooms match',
                description: 'Try another property or status.',
                action: OutlinedButton(onPressed: _clearFilters, child: const Text('Clear filters')),
              )
            else
              for (final entry in shown)
                _PropertyRooms(
                  property: entry.property,
                  rooms: entry.rooms,
                  onAdd: () => _edit(entry.property, null),
                  onEdit: (room) => _edit(entry.property, room),
                  onRemove: (room) => _remove(entry.property, room),
                ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Rooms')),
      body: body,
    );
  }
}

class _PropertyRooms extends StatelessWidget {
  const _PropertyRooms({
    required this.property,
    required this.rooms,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final Property property;
  final List<Room> rooms;
  final VoidCallback onAdd;
  final ValueChanged<Room> onEdit;
  final ValueChanged<Room> onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(color: AppColors.panelBorder),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => context.push(Routes.ownerEditProperty(property.id)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              property.name,
                              style: text.titleSmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ListingStatusBadge(property.status),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Add room'),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            if (rooms.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                child: Text(
                  'No rooms yet. Add the rooms or bedspaces you rent out.',
                  style: text.bodyMedium!.copyWith(color: AppColors.muted),
                ),
              )
            else
              for (final (i, room) in rooms.indexed) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(room.name, style: text.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              '${room.type.label} · ${formatPeso(room.price)}${room.perPerson ? ' per person' : ''}',
                              style: text.bodySmall!.copyWith(color: AppColors.muted),
                            ),
                            const SizedBox(height: 8),
                            RoomStatusBadge(room.status),
                            const SizedBox(height: 8),
                            Text(
                              '${room.occupied}/${room.capacity} '
                              '${room.perPerson ? 'beds' : (room.capacity == 1 ? 'slot' : 'slots')} taken',
                              style: text.bodySmall!.copyWith(color: AppColors.muted),
                            ),
                            const SizedBox(height: 4),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: Meter(value: room.occupied, max: room.capacity, label: '${room.name} occupancy'),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit ${room.name}',
                        onPressed: () => onEdit(room),
                        icon: const Icon(LucideIcons.pencil, size: 18),
                      ),
                      IconButton(
                        tooltip: 'Remove ${room.name}',
                        onPressed: () => onRemove(room),
                        icon: const Icon(LucideIcons.trash2, size: 18),
                      ),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}
