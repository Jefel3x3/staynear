/// Small pieces every listing card and the details page share. Mirrors
/// `src/components/property/PropertyBits.tsx` and `icons.ts` on the website.
library;

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/enums.dart';
import '../models/places.dart';
import '../models/property.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import 'common.dart';

IconData amenityIcon(Amenity a) => switch (a) {
  Amenity.wifi => LucideIcons.wifi,
  Amenity.aircon => LucideIcons.airVent,
  Amenity.electricFan => LucideIcons.fan,
  Amenity.parking => LucideIcons.car,
  Amenity.kitchen => LucideIcons.cookingPot,
  Amenity.laundry => LucideIcons.washingMachine,
  Amenity.cctv => LucideIcons.cctv,
  Amenity.privateBathroom => LucideIcons.bath,
  Amenity.sharedBathroom => LucideIcons.showerHead,
  Amenity.furnished => LucideIcons.sofa,
  Amenity.waterSupply => LucideIcons.droplets,
};

IconData propertyTypeIcon(PropertyType t) => switch (t) {
  PropertyType.apartment => LucideIcons.building,
  PropertyType.boardingHouse => LucideIcons.house,
  PropertyType.dormitory => LucideIcons.school,
  PropertyType.roomForRent => LucideIcons.doorOpen,
  PropertyType.studioUnit => LucideIcons.bedSingle,
  PropertyType.sharedAccommodation => LucideIcons.users,
};

IconData landmarkIcon(LandmarkKind k) => switch (k) {
  LandmarkKind.school => LucideIcons.graduationCap,
  LandmarkKind.workplace => LucideIcons.briefcase,
  LandmarkKind.landmark => LucideIcons.landmark,
};

/// The uppercase navy line: "BOARDING HOUSE • 2 ROOMS OPEN • 24 M²".
class PropertyMeta extends StatelessWidget {
  const PropertyMeta(this.property, {super.key});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final open = property.openRooms.length;
    final parts = <(String, bool)>[
      (property.type.label, false),
      open > 0 ? ('${pluralize(open, 'room')} open', false) : ('Full', true),
      if (property.floorAreaSqm != null) ('${_area(property.floorAreaSqm!)} m²', false),
    ];
    const style = TextStyle(
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.66,
      color: AppColors.navy800,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, (label, full)) in parts.indexed) ...[
            if (i > 0)
              TextSpan(
                text: '  •  ',
                style: style.copyWith(color: AppColors.navy800.withValues(alpha: 0.4)),
              ),
            TextSpan(
              text: label.toUpperCase(),
              style: full ? style.copyWith(color: AppColors.coral700) : null,
            ),
          ],
        ],
      ),
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

String _area(double sqm) => sqm == sqm.roundToDouble() ? sqm.toInt().toString() : sqm.toStringAsFixed(1);

enum PriceSize { sm, md, lg }

/// "from ₱3,500 /mo". "from" only when rooms are priced differently.
class PriceText extends StatelessWidget {
  const PriceText(this.property, {super.key, this.size = PriceSize.md, this.navy = false});

  final Property property;
  final PriceSize size;

  /// Navy matches the blue prices in the phone list view.
  final bool navy;

  @override
  Widget build(BuildContext context) {
    final amount = switch (size) {
      PriceSize.sm => 14.0,
      PriceSize.md => 15.0,
      PriceSize.lg => 26.0,
    };
    return Text.rich(
      TextSpan(
        children: [
          if (property.hasPriceRange)
            const TextSpan(
              text: 'from ',
              style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w400),
            ),
          TextSpan(
            text: formatPeso(property.startingPrice),
            style: TextStyle(
              fontSize: amount,
              fontWeight: FontWeight.w600,
              color: navy ? AppColors.navy800 : AppColors.ink,
              letterSpacing: size == PriceSize.lg ? -0.4 : 0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: ' /mo',
            style: TextStyle(
              fontSize: size == PriceSize.lg ? 16 : 12,
              color: AppColors.muted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      maxLines: 1,
      softWrap: false,
    );
  }
}

/// Pin and "Talamban, Cebu City".
class LocationLine extends StatelessWidget {
  const LocationLine(this.property, {super.key});

  final Property property;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(LucideIcons.mapPin, size: 14, color: AppColors.muted),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          property.location.short,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, height: 18 / 13, color: AppColors.muted),
        ),
      ),
    ],
  );
}

/// "Wi-Fi · Air conditioning · Laundry · +2"
class AmenitySummary extends StatelessWidget {
  const AmenitySummary(this.property, {super.key, this.max = 3});

  final Property property;
  final int max;

  @override
  Widget build(BuildContext context) {
    final all = property.allAmenities;
    if (all.isEmpty) return const SizedBox.shrink();
    final shown = all.take(max).map((a) => a.label).join(' · ');
    final more = all.length - max;
    return Text(
      more > 0 ? '$shown · +$more' : shown,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 12, height: 16 / 12, color: AppColors.muted),
    );
  }
}

/// White "Verified" tag laid over photos.
class VerifiedPhotoBadge extends StatelessWidget {
  const VerifiedPhotoBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(AppRadius.xs),
      boxShadow: AppShadows.card,
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.badgeCheck, size: 14, color: AppColors.navy800),
        SizedBox(width: 4),
        Text(
          'Verified',
          style: TextStyle(fontSize: 11, height: 16 / 11, fontWeight: FontWeight.w600, color: AppColors.navy800),
        ),
      ],
    ),
  );
}

enum BadgeTone { navy, coral, success, warning, danger, neutral }

/// A small tinted label: "Verified listing", "For students", "3 slots open".
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = BadgeTone.neutral, this.icon});

  final String label;
  final BadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      BadgeTone.navy => (AppColors.lavender, AppColors.navy800),
      BadgeTone.coral => (AppColors.peach, AppColors.coral800),
      BadgeTone.success => (AppColors.successSoft, AppColors.success),
      BadgeTone.warning => (AppColors.warningSoft, AppColors.warning),
      BadgeTone.danger => (AppColors.dangerSoft, AppColors.danger),
      BadgeTone.neutral => (AppColors.page, AppColors.inkSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.xs)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// A listing photo that fills its box. Decodes at the size shown, to keep memory low.
class PropertyImage extends StatelessWidget {
  const PropertyImage(this.url, {super.key, this.semanticLabel, this.decodeWidth});

  final String url;
  final String? semanticLabel;

  /// Logical width the image is shown at; it is decoded at that size times the pixel ratio.
  final double? decodeWidth;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final base = imageProvider(url);
    final provider = decodeWidth == null ? base : ResizeImage(base, width: (decodeWidth! * ratio).round());
    return Image(
      image: provider,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      frameBuilder: (context, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: AppMotion.medium,
              curve: AppMotion.smooth,
              child: child,
            ),
      errorBuilder: (context, error, stack) => const ColoredBox(
        color: AppColors.page,
        child: Center(child: Icon(LucideIcons.imageOff, size: 24, color: AppColors.muted)),
      ),
    );
  }
}

/// Swipeable photos with dots, for cards and the details page.
class PhotoCarousel extends StatefulWidget {
  const PhotoCarousel({
    super.key,
    required this.photos,
    required this.name,
    this.overlay = const [],
    this.onTap,
    this.onPageChanged,
    this.dots = true,
    this.useFullSize = false,
  });

  final List<PropertyPhoto> photos;
  final String name;
  final List<Widget> overlay;
  final void Function(int index)? onTap;
  final ValueChanged<int>? onPageChanged;
  final bool dots;

  /// Details page: full-size photos. Cards: thumbnails.
  final bool useFullSize;

  @override
  State<PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<PhotoCarousel> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.page),
          if (photos.isEmpty)
            const Center(child: Icon(LucideIcons.imageOff, size: 28, color: AppColors.muted))
          else
            Semantics(
              label: '${widget.name}, photo ${_index + 1} of ${photos.length}',
              child: PageView.builder(
                itemCount: photos.length,
                onPageChanged: (i) {
                  setState(() => _index = i);
                  widget.onPageChanged?.call(i);
                },
                itemBuilder: (context, i) => GestureDetector(
                  onTap: widget.onTap == null ? null : () => widget.onTap!(i),
                  child: PropertyImage(
                    widget.useFullSize ? photos[i].url : photos[i].thumb,
                    decodeWidth: constraints.maxWidth,
                  ),
                ),
              ),
            ),
          if (widget.dots && photos.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < photos.length.clamp(0, 6); i++)
                      AnimatedContainer(
                        duration: AppMotion.fast,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == _index.clamp(0, 5) ? 14 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: i == _index.clamp(0, 5) ? 1 : 0.6),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 3)],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ...widget.overlay,
        ],
      ),
    );
  }
}
