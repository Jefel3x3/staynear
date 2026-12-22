import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../state/owner.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../utils/listing_form.dart';
import '../widgets/common.dart';
import '../widgets/owner_bits.dart';
import '../widgets/tab_header.dart';

class _Task {
  const _Task(this.icon, this.text, this.action, this.onTap);

  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onTap;
}

/// The owner Home tab. Ported from src/pages/owner/OwnerOverviewPage.tsx.
class OwnerOverviewScreen extends ConsumerWidget {
  const OwnerOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final propertiesResult = ref.watch(ownerPropertiesProvider);
    final inquiriesResult = ref.watch(ownerInquiriesProvider);
    final properties = propertiesResult.value;
    final inquiryData = inquiriesResult.value;

    Future<void> refresh() async {
      ref
        ..invalidate(ownerPropertiesProvider)
        ..invalidate(ownerInquiriesProvider);
      await Future.wait([ref.read(ownerPropertiesProvider.future), ref.read(ownerInquiriesProvider.future)]);
    }

    Widget body;
    if (user == null) {
      body = const LoadingState();
    } else if ((propertiesResult.hasError && properties == null) || (inquiriesResult.hasError && inquiryData == null)) {
      body = ErrorState(
        message: 'Your overview didn’t load. Check your connection and try again.',
        onRetry: () {
          ref
            ..invalidate(ownerPropertiesProvider)
            ..invalidate(ownerInquiriesProvider);
        },
      );
    } else if (properties == null || inquiryData == null) {
      body = const LoadingState(label: 'Loading your overview');
    } else {
      final inquiries = inquiryData.inquiries;
      final live = properties.where((p) => p.status == ListingStatus.active).toList();
      final occupancy = occupancyOf(live);
      final waiting = inquiries.where((i) => i.status == InquiryStatus.pending).length;
      final views = live.fold(0, (sum, p) => sum + p.viewCount);
      final byId = {for (final p in properties) p.id: p};

      final tasks = <_Task>[
        if (waiting > 0)
          _Task(
            LucideIcons.inbox,
            '${pluralize(waiting, 'inquiry', 'inquiries')} waiting for your answer',
            'Review',
            () => context.go(Routes.ownerInquiries),
          ),
        for (final p in properties.where((p) => p.status == ListingStatus.rejected))
          _Task(
            LucideIcons.triangleAlert,
            '${p.name} needs changes before it can go live',
            'Fix',
            () => context.push(Routes.ownerEditProperty(p.id)),
          ),
        for (final p in properties.where((p) => p.status == ListingStatus.draft))
          _Task(
            LucideIcons.filePen,
            '${p.name} is still a draft',
            'Finish',
            () => context.push(Routes.ownerEditProperty(p.id)),
          ),
        if (user.ownerVerificationStatus == VerificationStatus.unverified ||
            user.ownerVerificationStatus == VerificationStatus.rejected)
          _Task(
            LucideIcons.shieldQuestion,
            user.ownerVerificationStatus == VerificationStatus.rejected
                ? 'Your owner verification wasn’t approved'
                : 'Get verified to show a badge on your listings',
            'Verify',
            () => context.push(Routes.ownerVerification),
          ),
        for (final p in live.where((p) => p.rooms.isNotEmpty && p.rooms.every((r) => r.status != RoomStatus.available)))
          _Task(
            LucideIcons.bedDouble,
            'No open rooms at ${p.name}. Free one up when someone moves out.',
            'Rooms',
            () => context.push(Routes.ownerRooms),
          ),
      ];

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hi, ${user.firstName}', style: text.headlineSmall),
                const SizedBox(height: 2),
                Text('Here’s how your places are doing.', style: text.bodyMedium!.copyWith(color: AppColors.muted)),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.push(Routes.ownerNewProperty),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Add a property'),
                ),
                const SizedBox(height: 20),
                StatGrid(
                  children: [
                    StatTile(
                      icon: LucideIcons.building,
                      label: 'Live listings',
                      value: '${live.length}',
                      note: Text('${properties.length} in total'),
                    ),
                    StatTile(
                      icon: LucideIcons.bedDouble,
                      label: 'Live slots taken',
                      value: occupancy.capacity > 0 ? '${occupancy.occupied}/${occupancy.capacity}' : '—',
                      note: occupancy.capacity > 0
                          ? Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Meter(
                                value: occupancy.occupied,
                                max: occupancy.capacity,
                                label: 'Slots taken in live listings',
                              ),
                            )
                          : const Text('No rooms listed yet'),
                    ),
                    StatTile(
                      icon: LucideIcons.userCheck,
                      label: 'Inquiries waiting',
                      value: '$waiting',
                      note: Text('${inquiries.length} received in total'),
                    ),
                    StatTile(
                      icon: LucideIcons.eye,
                      label: 'Listing views',
                      value: NumberFormat.decimalPattern('en_PH').format(views),
                      note: const Text('On live listings, all time'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _Heading('Needs your attention'),
          if (tasks.isEmpty)
            const _Box(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: Row(
                  children: [
                    Icon(LucideIcons.circleCheck, size: 20, color: AppColors.success),
                    SizedBox(width: 12),
                    Expanded(child: Text('Nothing needs you right now.')),
                  ],
                ),
              ),
            )
          else
            _Box(
              child: Column(
                children: [
                  for (final (i, task) in tasks.indexed) ...[if (i > 0) const Divider(height: 1), _TaskTile(task)],
                ],
              ),
            ),
          _Heading(
            'Latest inquiries',
            action: inquiries.isEmpty
                ? null
                : TextButton(onPressed: () => context.go(Routes.ownerInquiries), child: const Text('See all')),
          ),
          if (inquiries.isEmpty)
            const _Box(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                child: Text(
                  'Inquiries from renters appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            )
          else
            _Box(
              child: Column(
                children: [
                  for (final (i, inquiry) in inquiries.take(4).indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      onTap: () => context.go(Routes.ownerInquiries),
                      leading: Avatar(
                        name: inquiryData.renters[inquiry.renterId]?.fullName ?? 'A renter',
                        imageUrl: inquiryData.renters[inquiry.renterId]?.avatarUrl,
                        size: 36,
                      ),
                      title: Text(
                        inquiryData.renters[inquiry.renterId]?.fullName ?? 'A renter',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall,
                      ),
                      subtitle: Text(
                        '${byId[inquiry.propertyId]?.name ?? 'A deleted listing'} · ${formatRelative(inquiry.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall!.copyWith(color: AppColors.muted),
                      ),
                      trailing: OwnerInquiryBadge(inquiry.status),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      );
    }

    return Scaffold(
      appBar: const TabHeader(title: 'Overview'),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(children: [body]),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, {this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(16, 28, action == null ? 16 : 4, 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        ),
        ?action,
      ],
    ),
  );
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.panel,
      border: Border.all(color: AppColors.panelBorder),
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class _TaskTile extends StatelessWidget {
  const _TaskTile(this.task);

  final _Task task;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: task.onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.page,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.line),
            ),
            child: Icon(task.icon, size: 16, color: AppColors.inkSoft),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(task.text, style: Theme.of(context).textTheme.bodyMedium)),
          const SizedBox(width: 8),
          Text(
            task.action,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.charcoal),
          ),
          const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.charcoal),
        ],
      ),
    ),
  );
}
