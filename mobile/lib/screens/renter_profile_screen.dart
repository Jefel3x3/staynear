import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../state/owner.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/property_bits.dart';

/// A renter's profile as an owner reviewing their inquiry sees it. Ported from
/// src/pages/account/RenterProfilePage.tsx.
class RenterProfileScreen extends ConsumerWidget {
  const RenterProfileScreen({super.key, required this.renterId});

  final String renterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final viewer = ref.watch(sessionProvider.select((s) => s.user));
    final result = ref.watch(renterCardProvider(renterId));
    final isSelf = viewer?.id == renterId;

    Widget body;
    if (result.hasError && !result.hasValue) {
      body = ErrorState(
        title: 'This profile didn’t load',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(renterCardProvider(renterId)),
      );
    } else if (!result.hasValue) {
      body = const LoadingState();
    } else if (result.value == null) {
      body = Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: LucideIcons.lock,
            title: 'This profile is private',
            description:
                'Renters share their profile with an owner when they send an inquiry about one of the owner’s places.',
            action: OutlinedButton(
              onPressed: () => context.canPop() ? context.pop() : context.go(Routes.explore),
              child: const Text('Go back'),
            ),
          ),
        ),
      );
    } else {
      final card = result.value!;
      final profile = card.profile;
      final occupation = profile?.occupation.label;
      final student = profile?.occupation == Occupation.student;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (isSelf)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.stone, borderRadius: BorderRadius.circular(AppRadius.sm)),
              child: Text(
                'This is how owners see your profile. Edit it in Profile & settings.',
                style: text.bodyMedium!.copyWith(color: AppColors.charcoal),
              ),
            ),
          Row(
            children: [
              Avatar(name: card.fullName, imageUrl: card.avatarUrl, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(card.fullName, style: text.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${[?occupation, ?card.city].join(' · ').ifEmpty('Renter')} · '
                      'On StayNear since ${formatDate(card.memberSince)}',
                      style: text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (profile?.certified ?? false)
                const StatusBadge('ID checked by StayNear', tone: BadgeTone.ink, icon: LucideIcons.badgeCheck),
              card.emailVerified
                  ? const StatusBadge('Email confirmed', tone: BadgeTone.success, icon: LucideIcons.mailCheck)
                  : const StatusBadge('Email not confirmed'),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 20),
          if (profile == null)
            Text(
              isSelf
                  ? 'You haven’t filled in a renter profile yet. Add one in Profile & settings.'
                  : 'This renter hasn’t filled in a profile yet. Ask about them in the chat.',
              style: text.bodyMedium!.copyWith(color: AppColors.muted),
            )
          else ...[
            _Fact(LucideIcons.wallet, 'Monthly budget', formatPeso(profile.budgetMonthly)),
            _Fact(LucideIcons.usersRound, 'People staying', pluralize(profile.occupants, 'person', 'people')),
            _Fact(
              student ? LucideIcons.graduationCap : LucideIcons.briefcase,
              occupation ?? 'Occupation',
              profile.occupationDetail.ifEmpty('Not given'),
            ),
            _Fact(LucideIcons.mapPin, student ? 'School' : 'Workplace', profile.schoolOrWorkplace.ifEmpty('Not given')),
            _Fact(
              LucideIcons.calendarDays,
              'Preferred move-in',
              profile.preferredMoveIn == null ? 'Flexible' : formatDate(profile.preferredMoveIn!),
            ),
            if (profile.presentation.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 20),
              Semantics(header: true, child: Text('About ${card.fullName.split(' ').first}', style: text.titleMedium)),
              const SizedBox(height: 8),
              Text(profile.presentation, style: text.bodyMedium!.copyWith(color: AppColors.inkSoft, height: 1.5)),
            ],
          ],
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Renter profile')),
      body: body,
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.charcoalSoft),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.bodySmall!.copyWith(color: AppColors.muted)),
                  Text(value, style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
