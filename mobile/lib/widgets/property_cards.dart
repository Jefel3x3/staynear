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

/// White heart in a frosted square over photos; solid white with a coral heart once saved.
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
          // 44px touch target around the 36px square.
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: saved ? Colors.white : Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: saved ? Colors.white : Colors.white.withValues(alpha: 0.7)),
              ),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(saved),
                tween: Tween(begin: saved ? 0.6 : 1, end: 1),
                duration: AppMotion.slow,
                curve: Curves.elasticOut,
                builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                child: Icon(
                  saved ? Icons.favorite_rounded : LucideIcons.heart,
                  size: 18,
                  color: saved ? AppColors.coral500 : Colors.white,
                ),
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
        icon: Icon(
          saved ? Icons.star_rounded : LucideIcons.star,
          size: saved ? 20 : 17,
          color: saved ? AppColors.coral500 : AppColors.ink,
        ),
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
                  PriceText(property, size: PriceSize.sm, navy: true),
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
      background: _SwipeAction(
        color: AppColors.coral600,
        icon: LucideIcons.send,
        label: 'Inquire',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeAction(
        color: AppColors.navy800,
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
  const _SwipeAction({required this.color, required this.icon, required this.label, required this.alignment});

  final Color color;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white),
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
      border: Border.all(color: selected ? AppColors.coral600 : Colors.transparent, width: 1.5),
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

/// The large phone card: photos you can swipe, heart, verified tag, then the details.
class PropertyFeatureCard extends StatelessWidget {
  const PropertyFeatureCard(this.property, {super.key});

  final Property property;

  @override
  Widget build(BuildContext context) {
    void open() => context.push(Routes.property(property.id));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 11,
              child: PhotoCarousel(
                photos: property.photos,
                name: property.name,
                onTap: (_) => open(),
                overlay: [
                  if (property.isVerified) const Positioned(top: 10, left: 10, child: VerifiedPhotoBadge()),
                  Positioned(top: 6, right: 6, child: FavoriteHeart(property)),
                ],
              ),
            ),
            Material(
              color: AppColors.surface,
              child: InkWell(
                onTap: open,
                child: Semantics(
                  label: _cardLabel(property),
                  button: true,
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: PropertyMeta(property)),
                              const SizedBox(width: 12),
                              PriceText(property, size: PriceSize.sm),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            property.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, height: 23 / 17, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          LocationLine(property),
                          const SizedBox(height: 2),
                          AmenitySummary(property, max: 4),
                        ],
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
