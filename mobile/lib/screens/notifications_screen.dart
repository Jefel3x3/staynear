import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../router/routes.dart';
import '../services/services.dart';
import '../state/messages.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import '../widgets/property_bits.dart';

/// Marks a notification read and goes where it points. Owner pages switch to the owner
/// tabs first; tab pages are switched to, the rest open on top.
void openNotification(BuildContext context, WidgetRef ref, AppNotification notification) {
  if (!notification.read) {
    ref.read(servicesProvider).notifications.markRead(notification.id).catchError((Object _) {});
  }
  final session = ref.read(sessionProvider);
  final path = appPathForLink(notification.link, workspace: session.workspace);
  if (path == null) return;
  final router = GoRouter.of(context);
  final ownerPath = Routes.isOwnerPath(path);
  if (ownerPath && !session.canOwn) return;
  const tabs = {Routes.ownerHome, Routes.ownerInquiries, Routes.ownerMessages, Routes.messages};
  if (ownerPath && session.workspace != Workspace.owner) {
    ref.read(sessionProvider.notifier).switchWorkspace(Workspace.owner);
    if (tabs.contains(path)) return router.go(path);
    router
      ..go(Routes.ownerHome)
      ..push(path);
    return;
  }
  if (tabs.contains(path)) {
    router.go(path);
  } else {
    router.push(path);
  }
}

/// Every notification, grouped by day. Ported from src/pages/account/NotificationsPage.tsx.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  var _unreadOnly = false;
  var _marking = false;

  Future<void> _markAll() async {
    final userId = ref.read(sessionProvider).user?.id;
    if (userId == null) return;
    setState(() => _marking = true);
    try {
      await ref.read(servicesProvider).notifications.markAllRead(userId);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That didn’t go through. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final result = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationCountProvider);
    final all = result.value;

    final List<Widget> body;
    if (result.hasError && all == null) {
      body = [
        ErrorState(
          message: 'Your notifications didn’t load. Check your connection and try again.',
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
      ];
    } else if (all == null) {
      body = const [LoadingState(label: 'Loading notifications')];
    } else if (all.isEmpty) {
      body = const [
        EmptyState(
          icon: LucideIcons.bell,
          title: 'Nothing yet',
          description: 'We’ll let you know when someone messages you or an inquiry changes.',
        ),
      ];
    } else {
      final shown = _unreadOnly ? all.where((n) => !n.read).toList() : all;
      final groups = <(String, List<AppNotification>)>[];
      for (final n in shown) {
        final day = formatDay(n.createdAt);
        if (groups.isNotEmpty && groups.last.$1 == day) {
          groups.last.$2.add(n);
        } else {
          groups.add((day, [n]));
        }
      }
      body = [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              ChoiceChip(
                label: Text('All · ${all.length}'),
                selected: !_unreadOnly,
                showCheckmark: false,
                onSelected: (_) => setState(() => _unreadOnly = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Unread · $unread'),
                selected: _unreadOnly,
                showCheckmark: false,
                onSelected: (_) => setState(() => _unreadOnly = true),
              ),
            ],
          ),
        ),
        if (groups.isEmpty)
          const EmptyState(
            icon: LucideIcons.bellOff,
            title: 'You’re all caught up',
            description: 'No unread notifications.',
          )
        else
          for (final (day, items) in groups) ...[
            FieldLabel(day, padding: const EdgeInsets.fromLTRB(16, 16, 16, 8)),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.panel,
                border: Border.all(color: AppColors.panelBorder),
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, n) in items.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    NotificationTile(key: ValueKey(n.id), notification: n),
                  ],
                ],
              ),
            ),
          ],
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: _marking ? null : _markAll,
              style: TextButton.styleFrom(foregroundColor: AppColors.charcoal),
              child: const Text('Mark all as read'),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(notificationsProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                'Messages, inquiry updates and news about your listings.',
                style: text.bodyMedium!.copyWith(color: AppColors.muted),
              ),
            ),
            ...body,
          ],
        ),
      ),
    );
  }
}

/// One notification, read as a sentence: who did what, the quote or detail under it, and
/// the place it's about on the right. StayNear's own updates show the StayNear mark.
class NotificationTile extends ConsumerWidget {
  const NotificationTile({super.key, required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notification;
    final text = Theme.of(context).textTheme;
    final actor = n.actor;
    final place = n.place;
    // Messages don't name the place in their sentence, so add it to the time line.
    final placeInMeta = place != null && !n.title.contains(place.name) ? place.name : null;
    final sentence = actor != null ? '${actor.name} ${n.title}' : n.title;
    return Semantics(
      button: true,
      label: [
        if (!n.read) 'Unread',
        sentence,
        if (n.body.isNotEmpty) n.body,
        formatRelative(n.createdAt),
        ?placeInMeta,
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openNotification(context, ref, n),
        child: Container(
          color: n.read ? null : AppColors.stone.withValues(alpha: 0.35),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (actor != null)
                Avatar(name: actor.name, imageUrl: actor.avatarUrl, size: 40)
              else
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                  ),
                  alignment: Alignment.center,
                  child: const LogoMark(size: 22),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: text.bodyMedium!.copyWith(
                          height: 1.35,
                          color: n.read ? AppColors.inkSoft : AppColors.ink,
                          fontWeight: actor == null && !n.read ? FontWeight.w500 : FontWeight.w400,
                        ),
                        children: [
                          if (actor != null)
                            TextSpan(
                              text: '${actor.name} ',
                              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
                            ),
                          TextSpan(text: n.title),
                        ],
                      ),
                    ),
                    if (n.body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        n.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall!.copyWith(fontSize: 13, height: 1.35, color: AppColors.muted),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (!n.read) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(color: AppColors.charcoalSoft, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(formatRelative(n.createdAt), style: text.bodySmall!.copyWith(color: AppColors.muted)),
                        if (placeInMeta != null)
                          Flexible(
                            child: Text(
                              ' · $placeInMeta',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall!.copyWith(color: AppColors.muted),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (place?.photoUrl case final photo?) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox.square(dimension: 44, child: PropertyImage(photo, decodeWidth: 44)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
