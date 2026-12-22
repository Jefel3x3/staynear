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
import '../widgets/property_bits.dart';

/// Filter order, as on the website. Empty ones are hidden, except All.
const _filters = <ListingStatus?>[
  null,
  ListingStatus.active,
  ListingStatus.pending,
  ListingStatus.draft,
  ListingStatus.rejected,
  ListingStatus.archived,
];

enum _Action { view, submit, duplicate, delete }

/// "My properties". Ported from src/pages/owner/OwnerPropertiesPage.tsx.
class OwnerPropertiesScreen extends ConsumerStatefulWidget {
  const OwnerPropertiesScreen({super.key});

  @override
  ConsumerState<OwnerPropertiesScreen> createState() => _OwnerPropertiesScreenState();
}

class _OwnerPropertiesScreenState extends ConsumerState<OwnerPropertiesScreen> {
  ListingStatus? _filter;

  /// The listing an action is running on, to show its row as busy.
  String? _busyId;

  void _toast(String message, {String? description, SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        persist: false,
        action: action,
        content: Text(description == null ? message : '$message. $description.'),
      ),
    );
  }

  Future<void> _run(Property property, Future<void> Function() action, String fallback) async {
    setState(() => _busyId = property.id);
    try {
      await action();
      refreshOwnerData(ref);
    } on ServiceException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast(fallback);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _onAction(Property property, _Action action) async {
    final services = ref.read(servicesProvider);
    switch (action) {
      case _Action.view:
        context.push(Routes.property(property.id));
      case _Action.submit:
        if (!isReadyToSubmit(property)) {
          _toast('A few details are missing', description: 'Finish every section, then submit it from the editor');
          context.push(Routes.ownerEditProperty(property.id));
          return;
        }
        await _run(property, () async {
          final draft = ListingValues.fromProperty(property).toDraft(services.places.cities);
          final saved = await services.properties.update(property.id, draft, submit: true);
          if (saved.status == ListingStatus.active) {
            _toast('${property.name} is live', description: 'Renters can find it in search now');
          } else {
            _toast('Sent for review', description: 'We’ll notify you when StayNear has checked it');
          }
        }, 'The listing wasn’t submitted. Try again.');
      case _Action.duplicate:
        await _run(property, () async {
          final copy = await services.properties.duplicate(property.id);
          if (!mounted) return;
          _toast(
            'Copy saved as a draft',
            description: 'Rooms are copied as empty. Check the details before you submit it',
            action: SnackBarAction(
              label: 'Edit copy',
              onPressed: () => context.push(Routes.ownerEditProperty(copy.id)),
            ),
          );
        }, 'The listing wasn’t copied. Try again.');
      case _Action.delete:
        final ok = await confirmAction(
          context,
          title: 'Delete ${property.name}?',
          description:
              'It disappears from search and from renters’ saved places. Past conversations stay in Messages. '
              'This can’t be undone.',
          confirmLabel: 'Delete listing',
          destructive: true,
        );
        if (!ok || !mounted) return;
        await _run(property, () async {
          await services.properties.delete(property.id);
          _toast('${property.name} was deleted');
        }, 'The listing wasn’t deleted. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(ownerPropertiesProvider);
    final properties = result.value;

    Widget body;
    if (result.hasError && properties == null) {
      body = ErrorState(
        message: 'Your properties didn’t load. Check your connection and try again.',
        onRetry: () => ref.invalidate(ownerPropertiesProvider),
      );
    } else if (properties == null) {
      body = const LoadingState(label: 'Loading your properties');
    } else if (properties.isEmpty) {
      body = EmptyState(
        icon: LucideIcons.building,
        title: 'No properties yet',
        description: 'Add your first place. You can save it as a draft and finish it later.',
        action: FilledButton(
          onPressed: () => context.push(Routes.ownerNewProperty),
          child: const Text('Add a property'),
        ),
      );
    } else {
      int count(ListingStatus? s) => s == null ? properties.length : properties.where((p) => p.status == s).length;
      final filter = _filter != null && count(_filter) == 0 ? null : _filter;
      final shown = filter == null ? properties : properties.where((p) => p.status == filter).toList();
      body = RefreshIndicator(
        onRefresh: () {
          ref.invalidate(ownerPropertiesProvider);
          return ref.read(ownerPropertiesProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                'Drafts stay private. Listings go live after StayNear reviews them.',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.muted),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  for (final s in _filters)
                    if (s == null || count(s) > 0) ...[
                      ChoiceChip(
                        label: Text('${s == null ? 'All' : listingStatusLabel(s)} · ${count(s)}'),
                        selected: filter == s,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filter = s),
                      ),
                      const SizedBox(width: 8),
                    ],
                ],
              ),
            ),
            for (final p in shown)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _PropertyRow(property: p, busy: _busyId == p.id, onAction: (a) => _onAction(p, a)),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My properties')),
      floatingActionButton: properties == null || properties.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(Routes.ownerNewProperty),
              icon: const Icon(LucideIcons.plus),
              label: const Text('Add a property'),
            ),
      body: body,
    );
  }
}

class _PropertyRow extends StatelessWidget {
  const _PropertyRow({required this.property, required this.busy, required this.onAction});

  final Property property;
  final bool busy;
  final ValueChanged<_Action> onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cover = property.photos.firstOrNull;
    final occupancy = occupancyOf([property]);
    final canSubmit = const [
      ListingStatus.draft,
      ListingStatus.rejected,
      ListingStatus.archived,
    ].contains(property.status);
    final live = property.status == ListingStatus.active;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(color: AppColors.panelBorder),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => context.push(Routes.ownerEditProperty(property.id)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: SizedBox.square(
                        dimension: 80,
                        child: cover == null
                            ? const ColoredBox(
                                color: AppColors.page,
                                child: Icon(LucideIcons.imageOff, size: 24, color: AppColors.muted),
                              )
                            : PropertyImage(cover.thumb, decodeWidth: 80),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ListingStatusBadge(property.status),
                              if (live && property.verificationStatus != VerificationStatus.unverified)
                                VerificationBadge(property.verificationStatus),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            property.name.isEmpty ? 'Untitled listing' : property.name,
                            style: text.titleSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          if (property.location.city.isNotEmpty)
                            LocationLine(property)
                          else
                            Text('No address yet', style: text.bodySmall!.copyWith(color: AppColors.muted)),
                          const SizedBox(height: 2),
                          Text(
                            'Updated ${formatDate(property.updatedAt)}'
                            '${live ? ' · ${pluralize(property.viewCount, 'view')}' : ''}',
                            style: text.bodySmall!.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                PriceText(property, size: PriceSize.sm),
                const SizedBox(height: 4),
                if (occupancy.capacity > 0) ...[
                  Text(
                    '${occupancy.occupied}/${occupancy.capacity} slots taken · '
                    '${pluralize(occupancy.availableRooms, 'room')} open',
                    style: text.bodySmall!.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Meter(value: occupancy.occupied, max: occupancy.capacity, label: '${property.name} occupancy'),
                ] else
                  Text('No rooms yet', style: text.bodySmall!.copyWith(color: AppColors.muted)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(Routes.ownerEditProperty(property.id)),
                        icon: const Icon(LucideIcons.pencil, size: 16),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (busy)
                      const SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                      )
                    else
                      PopupMenuButton<_Action>(
                        tooltip: 'More actions for ${property.name}',
                        icon: const Icon(LucideIcons.ellipsis),
                        onSelected: onAction,
                        itemBuilder: (context) => [
                          _item(_Action.view, LucideIcons.eye, live ? 'View listing' : 'Preview'),
                          if (canSubmit) _item(_Action.submit, LucideIcons.send, 'Submit for review'),
                          _item(_Action.duplicate, LucideIcons.copy, 'Duplicate'),
                          const PopupMenuDivider(),
                          _item(_Action.delete, LucideIcons.trash2, 'Delete', danger: true),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<_Action> _item(_Action value, IconData icon, String label, {bool danger = false}) {
    final color = danger ? AppColors.danger : AppColors.ink;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          Flexible(
            child: Text(label, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}
