import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/user.dart' show RenterCard;
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/owner.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/owner_bits.dart';
import '../widgets/tab_header.dart';

enum _Tab {
  pending('Waiting for you'),
  accepted('Accepted'),
  closed('Closed'),
  all('All');

  const _Tab(this.label);
  final String label;

  bool shows(Inquiry i) => switch (this) {
    all => true,
    closed => i.status == InquiryStatus.declined || i.status == InquiryStatus.withdrawn,
    pending => i.status == InquiryStatus.pending,
    accepted => i.status == InquiryStatus.accepted,
  };
}

/// The owner Inquiries tab. Ported from src/pages/owner/OwnerInquiriesPage.tsx.
class OwnerInquiriesScreen extends ConsumerStatefulWidget {
  const OwnerInquiriesScreen({super.key});

  @override
  ConsumerState<OwnerInquiriesScreen> createState() => _OwnerInquiriesScreenState();
}

class _OwnerInquiriesScreenState extends ConsumerState<OwnerInquiriesScreen> {
  var _tab = _Tab.pending;

  Future<void> _decide(Inquiry inquiry, InquiryStatus status, String renterName) async {
    final accept = status == InquiryStatus.accepted;
    final ok = await confirmAction(
      context,
      title: accept ? 'Accept $renterName’s inquiry?' : 'Decline $renterName’s inquiry?',
      description: accept
          ? '$renterName is told in the chat, and you’ll see their phone number so you can arrange a visit. '
                'Accepting doesn’t reserve a room.'
          : '$renterName is told in the chat that you declined. You can still message each other.',
      confirmLabel: accept ? 'Accept' : 'Decline',
      destructive: !accept,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(servicesProvider).inquiries.setStatus(inquiry.id, status);
      refreshOwnerData(ref);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'You accepted $renterName’s inquiry. They get a message in the chat.'
                : 'Inquiry declined. $renterName gets a message in the chat.',
          ),
        ),
      );
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final result = ref.watch(ownerInquiriesProvider);
    final data = result.value;

    final List<Widget> body;
    if (result.hasError && data == null) {
      body = [
        ErrorState(
          message: 'Inquiries didn’t load. Check your connection and try again.',
          onRetry: () => ref.invalidate(ownerInquiriesProvider),
        ),
      ];
    } else if (data == null) {
      body = const [LoadingState(label: 'Loading inquiries')];
    } else {
      final shown = data.inquiries.where(_tab.shows).toList();
      body = [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
        if (shown.isEmpty)
          EmptyState(
            icon: LucideIcons.inbox,
            title: _tab == _Tab.pending ? 'You’re all caught up' : 'No inquiries here',
            description: _tab == _Tab.pending
                ? 'New inquiries appear here and in your notifications.'
                : 'Inquiries move here as you accept or decline them.',
          )
        else
          for (final inquiry in shown)
            Padding(
              key: ValueKey(inquiry.id),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _InquiryCard(
                inquiry: inquiry,
                property: data.properties[inquiry.propertyId],
                renter: data.renters[inquiry.renterId],
                onDecide: _decide,
              ),
            ),
      ];
    }

    return Scaffold(
      appBar: const TabHeader(title: 'Inquiries'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(ownerInquiriesProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Text(
                'Renters asking about your places. Reply within a day to keep them interested.',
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
  const _InquiryCard({required this.inquiry, required this.property, required this.renter, required this.onDecide});

  final Inquiry inquiry;
  final Property? property;
  final RenterCard? renter;
  final void Function(Inquiry inquiry, InquiryStatus status, String renterName) onDecide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = renter?.fullName ?? 'A renter';
    final firstName = name.split(' ').first;
    final profile = renter?.profile;
    final room = property?.rooms.where((r) => r.id == inquiry.roomId).firstOrNull;
    final phone = renter?.phoneNumber;
    final conversationId = inquiry.conversationId;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(name: name, imageUrl: renter?.avatarUrl, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(name, style: text.titleSmall),
                        if (profile?.certified ?? false)
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.badgeCheck, size: 14, color: AppColors.charcoal),
                              SizedBox(width: 4),
                              Text(
                                'ID checked',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.charcoal),
                              ),
                            ],
                          ),
                        OwnerInquiryBadge(inquiry.status),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        property?.name ?? 'A deleted listing',
                        ?room?.name,
                        formatRelative(inquiry.createdAt),
                      ].join(' · '),
                      style: text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: AppColors.page, borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: Text(inquiry.message, style: text.bodyMedium!.copyWith(color: AppColors.inkSoft)),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'About $firstName',
            container: true,
            child: Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                _Fact(
                  LucideIcons.calendarDays,
                  'Moves in ${inquiry.moveInDate == null ? 'flexible' : formatDate(inquiry.moveInDate!)}',
                ),
                _Fact(LucideIcons.usersRound, pluralize(inquiry.occupants, 'person', 'people')),
                if (profile != null) ...[
                  _Fact(LucideIcons.wallet, 'Budget ${formatPeso(profile.budgetMonthly)}/mo'),
                  _Fact(
                    LucideIcons.briefcase,
                    [
                      profile.occupation.label,
                      if (profile.schoolOrWorkplace.isNotEmpty) profile.schoolOrWorkplace,
                    ].join(', '),
                  ),
                ],
                if (inquiry.status == InquiryStatus.accepted && phone != null)
                  InkWell(
                    onTap: () => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', ''))),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.phone, size: 14, color: AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            phone,
                            style: text.bodyMedium!.copyWith(color: AppColors.charcoal, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (profile == null) ...[
            const SizedBox(height: 8),
            Text(
              '$firstName hasn’t filled in a renter profile yet.',
              style: text.bodySmall!.copyWith(color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (inquiry.status == InquiryStatus.pending) ...[
                FilledButton(
                  onPressed: () => onDecide(inquiry, InquiryStatus.accepted, firstName),
                  child: const Text('Accept'),
                ),
                OutlinedButton(
                  onPressed: () => onDecide(inquiry, InquiryStatus.declined, firstName),
                  child: const Text('Decline'),
                ),
              ],
              if (conversationId != null)
                TextButton.icon(
                  onPressed: () => context.push(Routes.conversation(conversationId)),
                  style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                  icon: const Icon(LucideIcons.messageCircle, size: 18),
                  label: const Text('Open chat'),
                ),
              TextButton.icon(
                onPressed: () => context.push(Routes.renterProfile(inquiry.renterId)),
                style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                icon: const Icon(LucideIcons.userRound, size: 18),
                label: const Text('View profile'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.muted),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ),
  );
}
