/// Listing details, as on the website's phone layout (`PropertyDetailsPage`): a tall
/// photo with round back, share and save buttons, then a fog sheet rising over it with
/// the name, rating, fact tiles, description, the landlord and the sections, and a
/// floating bar with the monthly rent and "Send inquiry".
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/user.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/renter.dart';
import '../state/search.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/demo_map.dart';
import '../widgets/property_bits.dart';
import '../widgets/property_cards.dart';
import 'listing_sheets.dart';
import 'photo_viewer.dart';

class PropertyScreen extends ConsumerStatefulWidget {
  const PropertyScreen({super.key, required this.id, this.openInquiry = false, this.previewPhoto});

  final String id;

  /// The card's photo, shown while the listing loads so the photo can fly in from the card.
  final String? previewPhoto;

  /// Opened by swiping a list row right: go straight to the inquiry.
  final bool openInquiry;

  @override
  ConsumerState<PropertyScreen> createState() => _PropertyScreenState();
}

class _PropertyScreenState extends ConsumerState<PropertyScreen> {
  bool _counted = false;
  bool _messaging = false;

  /// Counts the visit once, and adds the place to the person's recently viewed.
  void _onLoaded(Property property) {
    if (_counted) return;
    _counted = true;
    final services = ref.read(servicesProvider);
    final userId = ref.read(sessionProvider).user?.id;
    services.properties.recordView(property.id, userId);
    if (userId != null && userId != property.ownerId) services.recentlyViewed.record(userId, property.id);
    if (widget.openInquiry && userId != property.ownerId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _inquire(property);
      });
    }
  }

  Future<void> _inquire(Property property, {Room? room}) async {
    final user = ref.read(sessionProvider).user;
    if (user == null) return promptSignIn(context, title: 'Sign in to send an inquiry');
    final inquiry = await showInquirySheet(context, property: property, user: user, room: room);
    if (inquiry == null || !mounted) return;
    ref
      ..invalidate(openInquiryProvider(property.id))
      ..invalidate(renterInquiriesProvider);
    final chat = inquiry.conversationId;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Inquiry sent. We’ll let you know when the owner replies.'),
          // Closes on its own; the page's "Inquiry sent / Open chat" button stays.
          persist: false,
          action: chat == null
              ? null
              : SnackBarAction(label: 'Open chat', onPressed: () => context.push(Routes.conversation(chat))),
        ),
      );
  }

  /// With an inquiry already open, the main button goes to its chat instead.
  void _openInquiryChat(Inquiry inquiry) {
    final chat = inquiry.conversationId;
    context.push(chat != null ? Routes.conversation(chat) : Routes.renterInquiries);
  }

  /// Opens the chat with the owner about this place, starting one if needed.
  Future<void> _message(Property property) async {
    final user = ref.read(sessionProvider).user;
    if (user == null) return promptSignIn(context, title: 'Sign in to message the owner');
    if (_messaging) return;
    setState(() => _messaging = true);
    try {
      final conversation = await ref
          .read(servicesProvider)
          .messages
          .startConversation(propertyId: property.id, renterId: user.id, ownerId: property.ownerId);
      if (mounted) context.push(Routes.conversation(conversation.id));
    } on ServiceException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn’t open the chat. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _messaging = false);
    }
  }

  Future<void> _report(Property property) async {
    final user = ref.read(sessionProvider).user;
    if (user == null) return promptSignIn(context, title: 'Sign in to report a listing');
    final sent = await showReportSheet(context, property: property, reporterId: user.id);
    if (!sent || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Report sent. Our team will look into it. Thank you for keeping StayNear safe.')),
      );
  }

  Future<void> _share(Property property) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          subject: property.name,
          text:
              '${property.name} on StayNear: ${property.hasPriceRange ? 'from ' : ''}'
              '${formatPeso(property.startingPrice)} a month in ${property.location.short}.',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn’t open sharing. Try again.')));
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go(Routes.explore);

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(listingDetailsProvider(widget.id));
    final viewerId = ref.watch(sessionProvider.select((s) => s.user?.id));
    final data = details.value;
    if (data != null) _onLoaded(data.property);
    final isOwner = data != null && data.property.ownerId == viewerId;

    final appBar = AppBar(
      leading: IconButton(tooltip: 'Back', icon: const Icon(LucideIcons.chevronLeft), onPressed: _back),
    );

    if (details.hasError && data == null) {
      return Scaffold(
        appBar: appBar,
        body: Center(
          child: ErrorState(
            title: 'This listing didn’t load',
            message: 'Check your connection and try again.',
            onRetry: () => ref.invalidate(listingDetailsProvider(widget.id)),
          ),
        ),
      );
    }
    final photoHeight = (MediaQuery.sizeOf(context).height * 0.52).clamp(280.0, 460.0);
    if (details.isLoading && data == null) {
      final preview = widget.previewPhoto;
      if (preview == null) {
        return Scaffold(
          appBar: appBar,
          body: const LoadingState(label: 'Loading listing'),
        );
      }
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: photoHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ListingHero(
                      tag: listingHeroTag(widget.id),
                      child: LayoutBuilder(builder: (context, c) => PropertyImage(preview, decodeWidth: c.maxWidth)),
                    ),
                    Positioned(
                      top: 12,
                      left: 16,
                      child: FrostIconButton(icon: LucideIcons.chevronLeft, tooltip: 'Back', onPressed: _back),
                    ),
                  ],
                ),
              ),
              const Expanded(child: LoadingState(label: 'Loading listing')),
            ],
          ),
        ),
      );
    }
    if (data == null) {
      return Scaffold(
        appBar: appBar,
        body: Center(
          child: EmptyState(
            icon: LucideIcons.eyeOff,
            title: 'This listing isn’t available',
            description: 'It may have been rented out, paused by the owner or removed.',
            action: FilledButton(onPressed: () => context.go(Routes.explore), child: const Text('Find other places')),
          ),
        ),
      );
    }

    final property = data.property;
    const overlap = 28.0;
    return Scaffold(
      bottomNavigationBar: isOwner
          ? null
          : _ActionBar(
              property: property,
              openInquiry: viewerId == null ? null : ref.watch(openInquiryProvider(property.id)).value,
              onInquire: () => _inquire(property),
              onOpenChat: _openInquiryChat,
            ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            if (property.status != ListingStatus.active)
              Container(
                color: AppColors.panelSolid,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text.rich(
                  TextSpan(
                    text: isOwner
                        ? 'Only you can see this page. Status: '
                        : 'Only you and the listing owner can see this page. Status: ',
                    children: [
                      TextSpan(
                        text: property.status.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (property.rejectionReason != null) TextSpan(text: ' — ${property.rejectionReason}'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.inkSoft),
                ),
              ),
            // The photo, with the sheet rising over its bottom edge.
            Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: photoHeight,
                  child: _Gallery(
                    property: property,
                    bottomInset: overlap,
                    onBack: _back,
                    onShare: () => _share(property),
                    showSave: !isOwner,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: photoHeight - overlap),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.fog,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(overlap)),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(property: property, reviews: data.reviews),
                        const SizedBox(height: 20),
                        _FactTiles(property),
                        const SizedBox(height: 16),
                        _Panel(title: 'About this place', child: _Description(property)),
                        const SizedBox(height: 16),
                        _LandlordCard(
                          owner: data.owner,
                          property: property,
                          isOwner: isOwner,
                          messaging: _messaging,
                          onMessage: () => _message(property),
                        ),
                        const SizedBox(height: 16),
                        _Panel(
                          title: 'Rooms and prices',
                          child: _Rooms(
                            property: property,
                            onInquire: isOwner ? null : (room) => _inquire(property, room: room),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _Panel(title: 'Details', child: _DetailsTable(property)),
                        const SizedBox(height: 16),
                        _Panel(title: 'Amenities', child: _Amenities(property)),
                        const SizedBox(height: 16),
                        _Panel(title: 'House rules', child: _HouseRules(property.rules)),
                        const SizedBox(height: 16),
                        _Panel(title: 'Location', child: _Location(property)),
                        const SizedBox(height: 16),
                        _Panel(title: 'Reviews', child: _Reviews(data.reviews, data.reviewerNames)),
                        if (!isOwner) ...[
                          const SizedBox(height: 8),
                          Center(
                            child: TextButton.icon(
                              onPressed: () => _report(property),
                              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                              icon: const Icon(LucideIcons.flag, size: 14),
                              label: const Text(
                                'Report this listing',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------- Photos ---------- */

class _Gallery extends StatefulWidget {
  const _Gallery({
    required this.property,
    required this.bottomInset,
    required this.onBack,
    required this.onShare,
    required this.showSave,
  });

  final Property property;

  /// How much of the photo's bottom the sheet covers.
  final double bottomInset;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final bool showSave;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.property;
    final photos = p.photos;
    final credit = photos.isEmpty ? null : photos[_index.clamp(0, photos.length - 1)].credit;
    final bottom = widget.bottomInset + 12;
    return PhotoCarousel(
      photos: photos,
      name: p.name,
      useFullSize: true,
      dots: false,
      heroTag: listingHeroTag(p.id),
      onPageChanged: (i) => setState(() => _index = i),
      onTap: (i) => PhotoViewer.open(context, photos, p.name, i),
      overlay: [
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Row(
            children: [
              FrostIconButton(icon: LucideIcons.chevronLeft, tooltip: 'Back', onPressed: widget.onBack),
              const Spacer(),
              FrostIconButton(icon: LucideIcons.share2, tooltip: 'Share', onPressed: widget.onShare),
              if (widget.showSave) ...[const SizedBox(width: 8), FavoriteHeart(p)],
            ],
          ),
        ),
        if (credit != null)
          Positioned(
            left: 16,
            right: 110,
            bottom: bottom + 6,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Photo: ${credit.author}, ${credit.license}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.ink),
                ),
              ),
            ),
          ),
        if (photos.isNotEmpty)
          Positioned(
            right: 16,
            bottom: bottom,
            child: Semantics(
              button: true,
              label: 'Photo ${_index + 1} of ${photos.length}. Open all photos',
              excludeSemantics: true,
              child: Material(
                color: Colors.white.withValues(alpha: 0.85),
                shape: const StadiumBorder(side: BorderSide(color: AppColors.panelBorder)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => PhotoViewer.open(context, photos, p.name, _index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.maximize, size: 14, color: AppColors.ink),
                        const SizedBox(width: 6),
                        Text(
                          '${_index + 1} / ${photos.length}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/* ---------- Header ---------- */

class _Header extends StatelessWidget {
  const _Header({required this.property, required this.reviews});

  final Property property;
  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    final average = reviews.isEmpty ? null : reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AvailabilityPill(property),
            if (property.isVerified) const InfoPill(label: 'Verified listing', icon: LucideIcons.badgeCheck),
            if (property.category != PropertyCategory.general)
              InfoPill(label: 'For ${property.category.label.toLowerCase()}'),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(header: true, child: Text(property.name, style: Theme.of(context).textTheme.headlineLarge)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.mapPin, size: 15, color: AppColors.inkSoft),
                const SizedBox(width: 5),
                Text(property.location.short, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
              ],
            ),
            if (average != null)
              Semantics(
                label: 'Rated ${average.toStringAsFixed(1)} out of 5 from ${pluralize(reviews.length, 'review')}',
                excludeSemantics: true,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: frostDecoration(radius: 17),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 16, color: AppColors.charcoal),
                      const SizedBox(width: 4),
                      Text(
                        average.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        ' · ${pluralize(reviews.length, 'review')}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Type, open slots, floor area and furnishing, as tiles like the reference.
class _FactTiles extends StatelessWidget {
  const _FactTiles(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) {
    final slots = property.openSlots;
    final tiles = [
      (LucideIcons.building2, 'Type', property.type.label),
      (LucideIcons.doorOpen, 'Open now', slots > 0 ? pluralize(slots, 'slot') : 'Full'),
      (
        LucideIcons.maximize2,
        'Floor area',
        property.floorAreaSqm == null ? 'Not given' : '${formatArea(property.floorAreaSqm!)} m²',
      ),
      (LucideIcons.sofa, 'Furnishing', property.furnishing.label),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (icon, label, value) in tiles)
              Container(
                width: width,
                padding: const EdgeInsets.all(14),
                decoration: frostDecoration(radius: AppRadius.tile),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.fogDeep.withValues(alpha: 0.7),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 18, color: AppColors.charcoal),
                    ),
                    const SizedBox(height: 10),
                    Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    Text(value, style: const TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A frosted panel with a heading, for each section of the page.
class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: frostDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 20, height: 26 / 20, fontWeight: FontWeight.w600, letterSpacing: -0.2),
          ),
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

/* ---------- Property info ---------- */

class _DetailsTable extends StatelessWidget {
  const _DetailsTable(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) {
    final t = property.terms;
    final slots = property.openSlots;
    final rows = [
      ('Type', property.type.label),
      ('Best for', property.category.label),
      ('Who can stay', property.genderPolicy.label),
      ('Furnishing', property.furnishing.label),
      ('Floor area', property.floorAreaSqm == null ? 'Not given' : '${formatArea(property.floorAreaSqm!)} m²'),
      ('Rent', '${formatPeso(property.startingPrice)} /mo${property.rooms.length > 1 ? ' and up' : ''}'),
      ('Security deposit', t.securityDeposit > 0 ? formatPeso(t.securityDeposit) : 'None'),
      ('Advance payment', t.advancePayment > 0 ? formatPeso(t.advancePayment) : 'None'),
      ('Minimum stay', pluralize(t.minimumStayMonths, 'month')),
      ('Open now', slots > 0 ? pluralize(slots, 'slot') : 'Full'),
    ];
    return Column(
      children: [
        for (final (i, (label, value)) in rows.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Text(label, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Rooms extends StatelessWidget {
  const _Rooms({required this.property, required this.onInquire});

  final Property property;
  final void Function(Room room)? onInquire;

  @override
  Widget build(BuildContext context) {
    if (property.rooms.isEmpty) {
      return const Text('The owner hasn’t added rooms yet.', style: TextStyle(fontSize: 14, color: AppColors.muted));
    }
    return Column(
      children: [
        for (final (i, room) in property.rooms.indexed) ...[
          if (i > 0) const Divider(height: 28),
          _RoomRow(room: room, onInquire: onInquire),
        ],
      ],
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.room, required this.onInquire});

  final Room room;
  final void Function(Room room)? onInquire;

  @override
  Widget build(BuildContext context) {
    final open = room.isAvailable;
    final status = open
        ? RoomStatus.available
        : room.status == RoomStatus.available
        ? RoomStatus.full
        : room.status;
    final tone = switch (status) {
      RoomStatus.available => BadgeTone.success,
      RoomStatus.reserved => BadgeTone.warning,
      _ => BadgeTone.neutral,
    };
    final perBed = room.type == RoomType.bedspace || room.type == RoomType.shared;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(room.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
            StatusBadge(status.label, tone: tone),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${room.type.label} · ${room.occupied} of '
          '${pluralize(room.capacity, perBed ? 'bed' : 'person', perBed ? 'beds' : 'people')} taken',
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        if (room.amenities.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            room.amenities.map((a) => a.label).join(' · '),
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: formatPeso(room.price),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            children: [
              TextSpan(
                text: ' /mo${perBed ? ' per person' : ''}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.muted),
              ),
            ],
          ),
        ),
        if (onInquire != null && open) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () => onInquire!(room),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              child: const Text('Inquire about this room'),
            ),
          ),
        ],
      ],
    );
  }
}

class _Amenities extends StatelessWidget {
  const _Amenities(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) {
    final all = property.allAmenities;
    if (all.isEmpty) return const Text('No amenities listed.', style: TextStyle(fontSize: 14, color: AppColors.muted));
    final everywhere = property.amenities.toSet();
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        runSpacing: 12,
        children: [
          for (final a in all)
            SizedBox(
              width: constraints.maxWidth / 2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(amenityIcon(a), size: 18, color: AppColors.charcoal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.label, style: const TextStyle(fontSize: 14)),
                        if (!everywhere.contains(a))
                          const Text('Some rooms', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HouseRules extends StatelessWidget {
  const _HouseRules(this.rules);

  final HouseRules rules;

  @override
  Widget build(BuildContext context) {
    final items = [
      (LucideIcons.clock, rules.curfew == null ? 'No curfew' : 'Curfew at ${rules.curfew}'),
      (LucideIcons.usersRound, rules.visitors.label),
      (LucideIcons.dog, rules.pets.label),
      (LucideIcons.wind, rules.smoking.label),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, label) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.charcoal),
                const SizedBox(width: 10),
                Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
              ],
            ),
          ),
        if (rules.other.isNotEmpty) ...[
          const SizedBox(height: 4),
          for (final rule in rules.other)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 8, left: 6, right: 12),
                    child: SizedBox.square(
                      dimension: 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: AppColors.muted, shape: BoxShape.circle),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(rule, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _Location extends StatelessWidget {
  const _Location(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) {
    final location = property.location;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(LucideIcons.mapPin, size: 16, color: AppColors.muted),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(property.fullAddress, style: const TextStyle(fontSize: 14))),
          ],
        ),
        if (location.landmark != null)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 4),
            child: Text(location.landmark!, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          child: SizedBox(
            height: 200,
            // A still preview: dragging here scrolls the page rather than the map.
            child: IgnorePointer(
              child: DemoMap(
                markers: [
                  MapMarker(
                    id: property.id,
                    position: location,
                    label: formatPesoCompact(property.startingPrice),
                    semanticLabel: property.name,
                  ),
                ],
                selectedId: property.id,
                showControls: false,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The description, cut to five lines on long listings with "Read more".
class _Description extends StatefulWidget {
  const _Description(this.property);

  final Property property;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.property.description.split(RegExp(r'\n{2,}')).join('\n\n');
    final long = text.length > 360;
    const style = TextStyle(fontSize: 16, height: 1.6, color: AppColors.inkSoft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: style,
          maxLines: long && !_expanded ? 5 : null,
          overflow: long && !_expanded ? TextOverflow.ellipsis : null,
        ),
        if (long)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
            child: Text(_expanded ? 'Show less' : 'Read more'),
          ),
      ],
    );
  }
}

/* ---------- Owner and reviews ---------- */

class _OwnerSummary extends StatelessWidget {
  const _OwnerSummary(this.owner);

  final PublicOwner? owner;

  @override
  Widget build(BuildContext context) {
    final o = owner;
    if (o == null) {
      return const Text('Owner details aren’t available.', style: TextStyle(fontSize: 14, color: AppColors.muted));
    }
    return Row(
      children: [
        Avatar(name: o.fullName, imageUrl: o.avatarUrl, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(o.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  ),
                  if (o.verified) ...[
                    const SizedBox(width: 6),
                    Semantics(
                      label: 'Verified owner',
                      child: const Icon(LucideIcons.badgeCheck, size: 16, color: AppColors.charcoal),
                    ),
                  ],
                ],
              ),
              Text(
                '${o.verified ? 'Verified owner' : 'Owner'} · On StayNear since ${formatDate(o.memberSince)}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (o.responseTime != null)
                Text(o.responseTime!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The landlord, with a dark round chat button like the reference. Owners see their own
/// tools instead.
class _LandlordCard extends StatelessWidget {
  const _LandlordCard({
    required this.owner,
    required this.property,
    required this.isOwner,
    required this.messaging,
    required this.onMessage,
  });

  final PublicOwner? owner;
  final Property property;
  final bool isOwner;
  final bool messaging;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: frostDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _OwnerSummary(owner)),
            if (!isOwner) ...[
              const SizedBox(width: 12),
              Tooltip(
                message: 'Message owner',
                child: Semantics(
                  button: true,
                  label: 'Message owner',
                  excludeSemantics: true,
                  child: Material(
                    color: AppColors.charcoal,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: messaging ? null : onMessage,
                      child: SizedBox.square(
                        dimension: 52,
                        child: Center(
                          child: messaging
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(LucideIcons.messageCircle, size: 21, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (isOwner) ...[const SizedBox(height: 14), _OwnerTools(property)],
      ],
    ),
  );
}

class _OwnerTools extends StatelessWidget {
  const _OwnerTools(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('This is your listing.', style: TextStyle(fontSize: 14, color: AppColors.muted)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push(Routes.ownerProperties),
                icon: const Icon(LucideIcons.pencil, size: 16),
                label: const Text('Edit listing'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => context.go(Routes.ownerInquiries),
                child: const Text('See inquiries'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Stars extends StatelessWidget {
  const _Stars(this.rating);

  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating out of 5',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            i < rating ? Icons.star_rounded : LucideIcons.star,
            size: i < rating ? 16 : 14,
            color: i < rating ? AppColors.charcoal : AppColors.lineStrong,
          ),
      ],
    ),
  );
}

class _Reviews extends StatelessWidget {
  const _Reviews(this.reviews, this.names);

  final List<Review> reviews;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) return const Text('No reviews yet.', style: TextStyle(fontSize: 14, color: AppColors.muted));
    final average = reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              average.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
            _Stars(average.round()),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'from ${pluralize(reviews.length, 'review')}',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final (i, review) in reviews.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: i == 0 ? null : const Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Avatar(name: names[review.authorId] ?? 'Renter', size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            names[review.authorId] ?? 'StayNear renter',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            formatDate(review.createdAt),
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    _Stars(review.rating),
                  ],
                ),
                const SizedBox(height: 10),
                Text(review.text, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
              ],
            ),
          ),
      ],
    );
  }
}

/* ---------- Bottom bar ---------- */

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.property,
    required this.openInquiry,
    required this.onInquire,
    required this.onOpenChat,
  });

  final Property property;

  /// The person's pending or accepted inquiry for this place, if they sent one.
  final Inquiry? openInquiry;
  final VoidCallback onInquire;
  final ValueChanged<Inquiry> onOpenChat;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.fog,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        // A floating capsule, like the tab bar it replaces on this screen.
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(34),
            boxShadow: AppShadows.raised,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Monthly rent', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (property.hasPriceRange)
                            const TextSpan(
                              text: 'from ',
                              style: TextStyle(fontSize: 13, color: AppColors.muted),
                            ),
                          TextSpan(
                            text: formatPeso(property.startingPrice),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                          ),
                          const TextSpan(
                            text: ' /mo',
                            style: TextStyle(fontSize: 13, color: AppColors.muted),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 184,
                child: switch (openInquiry) {
                  final inquiry? => ArrowPillButton(label: 'Open chat', onPressed: () => onOpenChat(inquiry)),
                  null => ArrowPillButton(label: 'Send inquiry', onPressed: onInquire),
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
