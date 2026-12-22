import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../theme/colors.dart';
import 'property_bits.dart';

/// Ported from src/components/owner/OwnerBits.tsx. Status always pairs colour with an
/// icon and a word.
class ListingStatusBadge extends StatelessWidget {
  const ListingStatusBadge(this.status, {super.key});

  final ListingStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, tone, icon) = switch (status) {
      ListingStatus.draft => ('Draft', BadgeTone.neutral, LucideIcons.filePen),
      ListingStatus.pending => ('In review', BadgeTone.warning, LucideIcons.clock),
      ListingStatus.active => ('Live', BadgeTone.success, LucideIcons.circleCheck),
      ListingStatus.rejected => ('Needs changes', BadgeTone.danger, LucideIcons.circleX),
      ListingStatus.archived => ('Taken down', BadgeTone.neutral, LucideIcons.archive),
    };
    return StatusBadge(label, tone: tone, icon: icon);
  }
}

/// "Live", "In review"… for filters and titles.
String listingStatusLabel(ListingStatus status) => switch (status) {
  ListingStatus.draft => 'Drafts',
  ListingStatus.pending => 'In review',
  ListingStatus.active => 'Live',
  ListingStatus.rejected => 'Needs changes',
  ListingStatus.archived => 'Taken down',
};

class RoomStatusBadge extends StatelessWidget {
  const RoomStatusBadge(this.status, {super.key});

  final RoomStatus status;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = switch (status) {
      RoomStatus.available => (BadgeTone.success, LucideIcons.circleCheck),
      RoomStatus.reserved => (BadgeTone.warning, LucideIcons.clock),
      RoomStatus.full => (BadgeTone.neutral, LucideIcons.users),
      RoomStatus.unavailable => (BadgeTone.neutral, LucideIcons.ban),
    };
    return StatusBadge(status.label, tone: tone, icon: icon);
  }
}

class VerificationBadge extends StatelessWidget {
  const VerificationBadge(this.status, {super.key});

  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      VerificationStatus.unverified => ('Not verified', BadgeTone.neutral),
      VerificationStatus.pending => ('Verification in review', BadgeTone.warning),
      VerificationStatus.verified => ('Verified', BadgeTone.ink),
      VerificationStatus.rejected => ('Verification declined', BadgeTone.danger),
    };
    return StatusBadge(label, tone: tone, icon: status == VerificationStatus.verified ? LucideIcons.badgeCheck : null);
  }
}

/// The inquiry's status as the owner sees it.
class OwnerInquiryBadge extends StatelessWidget {
  const OwnerInquiryBadge(this.status, {super.key});

  final InquiryStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      InquiryStatus.pending => ('Waiting for you', BadgeTone.warning),
      InquiryStatus.accepted => ('Accepted', BadgeTone.success),
      InquiryStatus.declined => ('Declined', BadgeTone.neutral),
      InquiryStatus.withdrawn => ('Withdrawn', BadgeTone.neutral),
    };
    return StatusBadge(label, tone: tone);
  }
}

/// A thin bar for "slots taken". Read out as "[label]: 3 of 4".
class Meter extends StatelessWidget {
  const Meter({super.key, required this.value, required this.max, required this.label});

  final int value;
  final int max;
  final String label;

  @override
  Widget build(BuildContext context) {
    final share = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Semantics(
      label: label,
      value: '$value of $max',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: 6,
          width: double.infinity,
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: AppColors.line)),
              FractionallySizedBox(
                widthFactor: share,
                child: const ColoredBox(color: AppColors.charcoalSoft, child: SizedBox.expand()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A sentence-case label over one figure, with an optional line of context.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.note, this.icon});

  final String label;
  final String value;
  final Widget? note;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(color: AppColors.panelBorder),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 15, color: AppColors.muted), const SizedBox(width: 6)],
                Expanded(
                  child: Text(label, style: text.bodySmall!.copyWith(color: AppColors.muted)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 26, height: 1, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
            if (note != null) ...[
              const SizedBox(height: 6),
              DefaultTextStyle.merge(
                style: text.bodySmall!.copyWith(color: AppColors.muted),
                child: note!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Two stat tiles per row; an odd last tile takes the whole row.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final half = (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (i, c) in children.indexed)
            SizedBox(width: children.length.isOdd && i == children.length - 1 ? constraints.maxWidth : half, child: c),
        ],
      );
    },
  );
}
