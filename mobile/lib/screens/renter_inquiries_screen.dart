import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/search.dart';
import '../models/user.dart' show PublicOwner;
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/renter.dart';
import '../state/search.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/property_bits.dart';

enum _Tab {
  open('Open'),
  closed('Closed'),
  all('All');

  const _Tab(this.label);
  final String label;

  bool shows(Inquiry i) => this == all || (this == open ? i.isOpen : !i.isOpen);
}

/// What happens next, in the renter's words.
String _nextStep(Inquiry inquiry, String ownerFirstName) => switch (inquiry.status) {
  InquiryStatus.pending => 'Waiting for $ownerFirstName to reply. Owners usually answer within a day.',
  InquiryStatus.accepted => '$ownerFirstName accepted. Message them to arrange a visit before you pay anything.',
  InquiryStatus.declined => '$ownerFirstName declined this time. Similar places nearby may still have rooms.',
  InquiryStatus.withdrawn => 'You withdrew this inquiry.',
};

/// "Just now" and "Yesterday" read lowercase after "Sent"; dates keep their capital.
String _midSentence(String relative) =>
    relative == 'Just now' || relative == 'Yesterday' ? relative.toLowerCase() : relative;

(String, BadgeTone) _badge(InquiryStatus status) => switch (status) {
  InquiryStatus.pending => ('Waiting for the owner', BadgeTone.warning),
  InquiryStatus.accepted => ('Accepted', BadgeTone.success),
  InquiryStatus.declined => ('Declined', BadgeTone.neutral),
  InquiryStatus.withdrawn => ('Withdrawn', BadgeTone.neutral),
};

/// "My inquiries". Ported from src/pages/renter/RenterInquiriesPage.tsx.
class RenterInquiriesScreen extends ConsumerStatefulWidget {
  const RenterInquiriesScreen({super.key});

  @override
  ConsumerState<RenterInquiriesScreen> createState() => _RenterInquiriesScreenState();
}

class _RenterInquiriesScreenState extends ConsumerState<RenterInquiriesScreen> {
  var _tab = _Tab.open;

  Future<void> _withdraw(Inquiry inquiry, String name) async {
    final ok = await confirmAction(
      context,
      title: 'Withdraw this inquiry?',
      description: inquiry.status == InquiryStatus.accepted
          ? 'The owner of $name already accepted. They’ll be told in the chat that you’re no longer interested.'
          : 'The owner of $name is told in the chat. You can send a new inquiry later.',
      confirmLabel: 'Withdraw',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(servicesProvider).inquiries.withdraw(inquiry.id, ref.read(sessionProvider).user!.id);
      ref
        ..invalidate(renterInquiriesProvider)
        ..invalidate(openInquiryProvider(inquiry.propertyId));
      messenger.showSnackBar(const SnackBar(content: Text('Inquiry withdrawn. The owner is told in the chat.')));
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Explore, narrowed to open places in the same city as [property].
  void _findSimilar(Property? property) {
    ref
        .read(searchQueryProvider.notifier)
        .setFilters(
          PropertyFilters(city: property?.location.city, province: property?.location.province, availableOnly: true),
        );
    context.go(Routes.explore);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final result = ref.watch(renterInquiriesProvider);
    final data = result.value;

    final List<Widget> body;
    if (result.hasError && data == null) {
      body = [
        ErrorState(
          message: 'Your inquiries didn’t load. Check your connection and try again.',
          onRetry: () => ref.invalidate(renterInquiriesProvider),
        ),
      ];
    } else if (data == null) {
      body = const [LoadingState(label: 'Loading your inquiries')];
    } else if (data.inquiries.isEmpty) {
      body = [
        EmptyState(
          icon: LucideIcons.send,
          title: 'No inquiries yet',
          description:
              'When a place looks right, send the owner an inquiry from its page. You’ll see their answer here.',
          action: FilledButton(onPressed: () => context.go(Routes.explore), child: const Text('Find a place')),
        ),
      ];
    } else {
      final shown = data.inquiries.where(_tab.shows).toList();
      body = [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Semantics(
            label: 'Filter inquiries',
            container: true,
            child: Row(
              children: [
                for (final t in _Tab.values) ...[
                  ChoiceChip(
                    label: Text('${t.label} · ${data.inquiries.where(t.shows).length}'),
                    selected: _tab == t,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _tab = t),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
        if (shown.isEmpty)
          EmptyState(
            icon: LucideIcons.send,
            title: _tab == _Tab.open ? 'No open inquiries' : 'Nothing here',
            description: _tab == _Tab.open
                ? 'Inquiries waiting for an answer, or accepted, show here.'
                : 'Declined and withdrawn inquiries show here.',
          )
        else
          for (final inquiry in shown)
            Padding(
              key: ValueKey(inquiry.id),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _InquiryCard(
                inquiry: inquiry,
                property: data.properties[inquiry.propertyId],
                owner: data.owners[inquiry.ownerId],
                onWithdraw: _withdraw,
                onFindSimilar: _findSimilar,
              ),
            ),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My inquiries')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(renterInquiriesProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text(
                'Places you’ve asked about, and where each one stands.',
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

class _InquiryCard extends StatelessWidget {
  const _InquiryCard({
    required this.inquiry,
    required this.property,
    required this.owner,
    required this.onWithdraw,
    required this.onFindSimilar,
  });

  final Inquiry inquiry;
  final Property? property;
  final PublicOwner? owner;
  final void Function(Inquiry inquiry, String name) onWithdraw;
  final void Function(Property? property) onFindSimilar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ownerFirstName = owner?.fullName.split(' ').first ?? 'The owner';
    final photo = property?.primaryPhoto;
    final room = property?.rooms.where((r) => r.id == inquiry.roomId).firstOrNull;
    final name = property?.name ?? 'A listing that was removed';
    final (badgeLabel, badgeTone) = _badge(inquiry.status);
    final accepted = inquiry.status == InquiryStatus.accepted;
    final subtitle = [
      ?room?.name,
      if (owner != null) 'Owner: ${owner!.fullName}',
      'Sent ${_midSentence(formatRelative(inquiry.createdAt))}',
    ].join(' · ');

    final chatLabel = accepted ? 'Message $ownerFirstName' : 'Open chat';
    final conversationId = inquiry.conversationId;
    final buttons = <Widget>[
      if (conversationId != null)
        accepted
            ? FilledButton.icon(
                onPressed: () => context.push(Routes.conversation(conversationId)),
                icon: const Icon(LucideIcons.messageCircle, size: 18),
                label: Text(chatLabel),
              )
            : OutlinedButton.icon(
                onPressed: () => context.push(Routes.conversation(conversationId)),
                icon: const Icon(LucideIcons.messageCircle, size: 18),
                label: Text(chatLabel),
              ),
      if (!inquiry.isOpen)
        OutlinedButton.icon(
          onPressed: () => onFindSimilar(property),
          icon: const Icon(LucideIcons.search, size: 18),
          label: const Text('Find similar places'),
        ),
      if (inquiry.isOpen)
        TextButton(
          onPressed: () => onWithdraw(inquiry, name),
          style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
          child: const Text('Withdraw'),
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(color: AppColors.panelBorder),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: property == null ? null : () => context.push(Routes.property(property!.id)),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox.square(
                    dimension: 72,
                    child: photo == null
                        ? const ColoredBox(
                            color: AppColors.page,
                            child: Icon(LucideIcons.imageOff, size: 22, color: AppColors.muted),
                          )
                        : PropertyImage(photo.thumb, decodeWidth: 72),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(badgeLabel, tone: badgeTone),
                      const SizedBox(height: 4),
                      Text(name, style: text.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(subtitle, style: text.bodySmall!.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 20,
            runSpacing: 4,
            children: [
              _Fact(
                icon: LucideIcons.calendarDays,
                label: 'Move-in ${inquiry.moveInDate == null ? 'flexible' : formatDate(inquiry.moveInDate!)}',
              ),
              _Fact(icon: LucideIcons.usersRound, label: pluralize(inquiry.occupants, 'person', 'people')),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: AppColors.stone, borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: Text(
              _nextStep(inquiry, ownerFirstName),
              style: text.bodyMedium!.copyWith(color: AppColors.charcoalStrong),
            ),
          ),
          if (buttons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: buttons),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.muted),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.inkSoft)),
    ],
  );
}
