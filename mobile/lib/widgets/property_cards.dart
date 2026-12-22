/// Listing cards for phones, as on the website (`PropertyCards.tsx`): the list row with
/// swipe actions, the large feature card, and the mini card under the map.
library;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/property.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../state/favorites.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import 'common.dart';
import 'property_bits.dart';

/// Sends a guest to sign in, with a note on why, and brings them back afterwards.
void promptSignIn(BuildContext context, {required String title, String? description}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(description == null ? title : '$title. $description')));
  final here = GoRouterState.of(context).uri.toString();
  context.push('${Routes.signIn}?from=${Uri.encodeComponent(here)}');
}

/// Saves or unsaves, with the same messages as the website.
Future<void> toggleFavorite(BuildContext context, WidgetRef ref, Property property) async {
  if (!ref.read(sessionProvider).isSignedIn) {
    promptSignIn(context, title: 'Sign in to save places', description: 'Your saved places follow you to any device.');
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  HapticFeedback.selectionClick();
  try {
    final saved = await ref.read(favoritesProvider.notifier).toggle(property.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved ? 'Saved to your list' : 'Removed from saved')));
  } on ServiceException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.message)));
  }
}

/// A frosted round heart over photos; charcoal with a white heart once saved.
class FavoriteHeart extends ConsumerWidget {
  const FavoriteHeart(this.property, {super.key});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoritesProvider.select((ids) => ids.contains(property.id)));
    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? 'Remove ${property.name} from saved' : 'Save ${property.name}',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => toggleFavorite(context, ref, property),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: saved ? AppColors.charcoal : Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
              border: Border.all(color: saved ? AppColors.charcoal : AppColors.panelBorder),
            ),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(saved),
              tween: Tween(begin: saved ? 0.6 : 1, end: 1),
              duration: AppMotion.slow,
              curve: Curves.elasticOut,
              builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
              child: Icon(
                saved ? Icons.favorite_rounded : LucideIcons.heart,
                size: 19,
                color: saved ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Add to favorites" / "Saved" link for the details page.
class FavoriteTextButton extends ConsumerWidget {
  const FavoriteTextButton(this.property, {super.key});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoritesProvider.select((ids) => ids.contains(property.id)));
    return Semantics(
      toggled: saved,
      child: TextButton.icon(
        onPressed: () => toggleFavorite(context, ref, property),
        style: TextButton.styleFrom(foregroundColor: AppColors.ink),
        icon: Icon(saved ? Icons.star_rounded : LucideIcons.star, size: saved ? 20 : 17, color: AppColors.ink),
        label: Text(saved ? 'Saved' : 'Add to favorites'),
      ),
    );
  }
}

/// Thumbnail, meta line, name, location and price, as in the phone list references.
class _ListRowBody extends StatelessWidget {
  const _ListRowBody(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) {
    final photo = property.primaryPhoto;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            height: 92,
            child: photo == null
                ? const ColoredBox(color: AppColors.page)
                : PropertyImage(photo.thumb, decodeWidth: 118),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PropertyMeta(property),
                  const SizedBox(height: 4),
                  Text(
                    property.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  LocationLine(property),
                  const SizedBox(height: 6),
                  PriceText(property, size: PriceSize.sm, strong: true),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _cardLabel(Property p) =>
    '${p.name}. ${p.type.label} in ${p.location.short}. '
    '${p.hasPriceRange ? 'From ' : ''}${p.startingPrice} pesos a month.'
    '${p.isVerified ? ' Verified.' : ''}';

/// The phone list row. Swipe right to inquire, left to save.
class PropertyListRow extends ConsumerWidget {
  const PropertyListRow(this.property, {super.key, this.footer});

  final Property property;

  /// Extra actions under the row, e.g. "Remove from history".
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoritesProvider.select((ids) => ids.contains(property.id)));
    return Dismissible(
      key: ValueKey('row-${property.id}'),
      dismissThresholds: const {DismissDirection.startToEnd: 0.3, DismissDirection.endToStart: 0.3},
      background: const _SwipeAction(
        color: AppColors.charcoal,
        icon: LucideIcons.send,
        label: 'Inquire',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeAction(
        color: AppColors.fogDeep,
        foreground: AppColors.ink,
        icon: saved ? Icons.favorite_rounded : LucideIcons.heart,
        label: saved ? 'Saved' : 'Favorites',
        alignment: Alignment.centerRight,
      ),
      // The row springs back; the swipe only runs its action.
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd) {
          context.push('${Routes.property(property.id)}?inquire=1');
        } else {
          toggleFavorite(context, ref, property);
        }
        return false;
      },
      child: Material(
        color: AppColors.surface,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => context.push(Routes.property(property.id)),
                child: Semantics(
                  label: _cardLabel(property),
                  customSemanticsActions: {
                    CustomSemanticsAction(label: saved ? 'Remove from saved' : 'Save'): () =>
                        toggleFavorite(context, ref, property),
                    const CustomSemanticsAction(label: 'Inquire'): () =>
                        context.push('${Routes.property(property.id)}?inquire=1'),
                  },
                  child: ExcludeSemantics(child: _ListRowBody(property)),
                ),
              ),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.color,
    required this.icon,
    required this.label,
    required this.alignment,
    this.foreground = Colors.white,
    this.radius = 0,
  });

  final Color color;
  final Color foreground;
  final double radius;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
    child: Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: foreground),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: foreground),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The same row without swipe, for the strip under the map.
class PropertyMiniCard extends StatelessWidget {
  const PropertyMiniCard(this.property, {super.key, this.selected = false});

  final Property property;
  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.fast,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      boxShadow: AppShadows.raised,
      border: Border.all(color: selected ? AppColors.charcoal : Colors.transparent, width: 1.5),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push(Routes.property(property.id)),
        child: Semantics(
          label: _cardLabel(property),
          button: true,
          child: ExcludeSemantics(
            child: Padding(padding: const EdgeInsets.only(left: 6), child: _ListRowBody(property)),
          ),
        ),
      ),
    ),
  );
}

/// The large photo card from the reference: one tall photo with the availability and
/// verified pills, the heart, and the name, price, facts and "Send inquiry" over a dark
/// fade. Swipe right to inquire, left to save, like the list rows.
class PropertyPhotoCard extends ConsumerWidget {
  const PropertyPhotoCard(this.property, {super.key});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoritesProvider.select((ids) => ids.contains(property.id)));
    final photo = property.primaryPhoto;
    // The photo goes along so the details screen can show it while the listing loads.
    void open() => context.push(Routes.property(property.id), extra: photo?.thumb);
    void inquire() => context.push('${Routes.property(property.id)}?inquire=1');
    final facts = <(IconData, String)>[
      (LucideIcons.building2, property.type.label),
      if (property.floorAreaSqm != null) (LucideIcons.maximize2, '${formatArea(property.floorAreaSqm!)} m²'),
      (LucideIcons.sofa, property.furnishing.label),
    ];

    return Dismissible(
      key: ValueKey('card-${property.id}'),
      dismissThresholds: const {DismissDirection.startToEnd: 0.3, DismissDirection.endToStart: 0.3},
      background: const _SwipeAction(
        color: AppColors.charcoal,
        icon: LucideIcons.send,
        label: 'Inquire',
        alignment: Alignment.centerLeft,
        radius: AppRadius.xxl,
      ),
      secondaryBackground: _SwipeAction(
        color: AppColors.fogDeep,
        foreground: AppColors.ink,
        icon: saved ? Icons.favorite_rounded : LucideIcons.heart,
        label: saved ? 'Saved' : 'Save',
        alignment: Alignment.centerRight,
        radius: AppRadius.xxl,
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd) {
          inquire();
        } else {
          toggleFavorite(context, ref, property);
        }
        return false;
      },
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.fogDeep),
              if (photo != null)
                ListingHero(
                  tag: listingHeroTag(property.id),
                  child: LayoutBuilder(builder: (context, c) => PropertyImage(photo.thumb, decodeWidth: c.maxWidth)),
                ),
              // The dark fade that keeps the white text readable on bright photos.
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        stops: [0, 0.32, 0.52, 0.72],
                        colors: [Color(0xE6121210), Color(0xBD121210), Color(0x66121210), Color(0x00121210)],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: open,
                    child: Semantics(
                      label: _cardLabel(property),
                      button: true,
                      customSemanticsActions: {
                        CustomSemanticsAction(label: saved ? 'Remove from saved' : 'Save'): () =>
                            toggleFavorite(context, ref, property),
                        const CustomSemanticsAction(label: 'Inquire'): inquire,
                      },
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 64,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [AvailabilityPill(property), if (property.isVerified) const VerifiedPhotoBadge()],
                ),
              ),
              Positioned(top: 10, right: 10, child: FavoriteHeart(property)),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(LucideIcons.mapPin, size: 14, color: Colors.white),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    property.location.short,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              property.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 26,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text.rich(
                              TextSpan(
                                children: [
                                  if (property.hasPriceRange) const TextSpan(text: 'from '),
                                  TextSpan(
                                    text: formatPeso(property.startingPrice),
                                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                                  ),
                                  const TextSpan(text: ' /month'),
                                ],
                              ),
                              style: const TextStyle(fontSize: 14, color: Colors.white),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 14,
                              runSpacing: 4,
                              children: [
                                for (final (icon, label) in facts)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(icon, size: 14, color: Colors.white),
                                      const SizedBox(width: 5),
                                      Text(label, style: const TextStyle(fontSize: 13, color: Colors.white)),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ArrowPillButton(label: 'Send inquiry', onPressed: inquire),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The photo card's shape while the first page loads.
class PropertyPhotoCardSkeleton extends StatelessWidget {
  const PropertyPhotoCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 4 / 5,
    child: DecoratedBox(
      decoration: BoxDecoration(color: AppColors.fogDeep, borderRadius: BorderRadius.circular(AppRadius.xxl)),
    ),
  );
}

/// Rounded white group that holds list rows outside Explore, such as Saved and Recently viewed.
class PropertyRowGroup extends StatelessWidget {
  const PropertyRowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: ColoredBox(
        color: AppColors.surface,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ),
  );
}

/// Grey blocks shown while the first page loads.
class PropertyRowSkeleton extends StatelessWidget {
  const PropertyRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(AppRadius.xs)),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 6, 12, 6),
      child: Row(
        children: [
          Container(width: 118, height: 92, color: AppColors.line),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(0.5, 10),
                const SizedBox(height: 10),
                bar(0.8, 14),
                const SizedBox(height: 10),
                bar(0.3, 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
