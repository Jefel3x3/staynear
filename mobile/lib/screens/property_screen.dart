/// Listing details, as on the website's phone layout (`PropertyDetailsPage`): photos,
/// the header with price, "Property info" and "Description" tabs, the owner, reviews,
/// and a bar at the bottom with the price and "Send inquiry".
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
  const PropertyScreen({super.key, required this.id, this.openInquiry = false});

  final String id;

  /// Opened by swiping a list row right: go straight to the inquiry.
  final bool openInquiry;

  @override
  ConsumerState<PropertyScreen> createState() => _PropertyScreenState();
}

class _PropertyScreenState extends ConsumerState<PropertyScreen> {
  bool _counted = false;
  bool _messaging = false;
  int _tab = 0;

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
      leadingWidth: 132,
      leading: TextButton.icon(
        onPressed: _back,
        style: TextButton.styleFrom(foregroundColor: AppColors.ink, padding: const EdgeInsets.only(left: 8)),
        icon: const Icon(LucideIcons.chevronLeft, size: 20),
        label: const Text('All places'),
      ),
      actions: [
        if (data != null) ...[
          TextButton.icon(
            onPressed: () => _share(data.property),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            icon: const Icon(LucideIcons.share2, size: 17),
            label: const Text('Share'),
          ),
          if (!isOwner) FavoriteTextButton(data.property),
          const SizedBox(width: 4),
        ],
      ],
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
    if (details.isLoading && data == null) {
      return Scaffold(
        appBar: appBar,
        body: const LoadingState(label: 'Loading listing'),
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
    return Scaffold(
      appBar: appBar,
      bottomNavigationBar: isOwner
          ? null
          : _ActionBar(
              property: property,
              openInquiry: viewerId == null ? null : ref.watch(openInquiryProvider(property.id)).value,
              onInquire: () => _inquire(property),
              onOpenChat: _openInquiryChat,
            ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (property.status != ListingStatus.active)
            Container(
              color: AppColors.page,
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
          _Gallery(property: property),
          _Header(property: property),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Tabs(value: _tab, onChanged: (i) => setState(() => _tab = i)),
                const SizedBox(height: 24),
                if (_tab == 0) ...[
                  _Section(title: 'Details', child: _DetailsTable(property)),
                  _Section(
                    title: 'Rooms and prices',
                    child: _Rooms(
                      property: property,
                      onInquire: isOwner ? null : (room) => _inquire(property, room: room),
                    ),
                  ),
                  _Section(title: 'Amenities', child: _Amenities(property)),
                  _Section(title: 'House rules', child: _HouseRules(property.rules)),
                  _Section(title: 'Location', child: _Location(property)),
                ] else
                  _Section(title: 'About this place', child: _Description(property)),
                _Section(
                  title: 'Owner',
                  divider: true,
                  child: isOwner
                      ? _OwnerTools(property)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _OwnerSummary(data.owner),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _messaging ? null : () => _message(data.property),
                              icon: const Icon(LucideIcons.messageCircle, size: 18),
                              label: const Text('Message owner'),
                            ),
                            const SizedBox(height: 4),
                            TextButton.icon(
                              onPressed: () => _report(data.property),
                              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                              icon: const Icon(LucideIcons.flag, size: 14),
                              label: const Text('Report this listing', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                ),
                _Section(title: 'Reviews', divider: true, child: _Reviews(data.reviews, data.reviewerNames)),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------- Photos ---------- */

class _Gallery extends StatefulWidget {
  const _Gallery({required this.property});

  final Property property;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.property;
    final photos = p.photos;
    return AspectRatio(
      aspectRatio: 3 / 2,
      child: PhotoCarousel(
        photos: photos,
        name: p.name,
        useFullSize: true,
        onPageChanged: (i) => _index = i,
        onTap: (i) => PhotoViewer.open(context, photos, p.name, i),
        overlay: [
          if (photos.isNotEmpty)
            Positioned(
              right: 12,
              bottom: 12,
              child: Material(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: InkWell(
                  onTap: () => PhotoViewer.open(context, photos, p.name, _index),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.images, size: 15, color: AppColors.ink),
                        const SizedBox(width: 6),
                        Text(
                          pluralize(photos.length, 'photo'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.ink),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (p.isVerified) const Positioned(top: 12, left: 12, child: VerifiedPhotoBadge()),
        ],
      ),
    );
  }
}

/* ---------- Header ---------- */

class _Header extends StatelessWidget {
  const _Header({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final slots = property.openSlots;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PropertyMeta(property),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              property.name,
              style: const TextStyle(fontSize: 24, height: 30 / 24, fontWeight: FontWeight.w600, letterSpacing: -0.3),
            ),
          ),
          const SizedBox(height: 6),
          LocationLine(property),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (property.isVerified)
                const StatusBadge('Verified listing', tone: BadgeTone.navy, icon: LucideIcons.badgeCheck),
              if (property.category != PropertyCategory.general)
                StatusBadge('For ${property.category.label.toLowerCase()}', tone: BadgeTone.coral),
              StatusBadge(slots > 0 ? '${pluralize(slots, 'slot')} open' : 'Full right now'),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 16,
            runSpacing: 4,
            children: [
              PriceText(property, size: PriceSize.lg),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Deposit ${formatPeso(property.terms.securityDeposit)} · ${property.terms.minimumStayMonths} mo minimum',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    // Scrolls sideways if a large text size makes the tabs wider than the screen.
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, label) in const ['Property info', 'Description'].indexed)
            Semantics(
              selected: i == value,
              button: true,
              child: InkWell(
                onTap: () => onChanged(i),
                child: Container(
                  height: 44,
                  margin: const EdgeInsets.only(right: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: i == value ? AppColors.navy800 : Colors.transparent, width: 2),
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: i == value ? FontWeight.w600 : FontWeight.w500,
                      color: i == value ? AppColors.ink : AppColors.muted,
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.divider = false});

  final String title;
  final Widget child;

  /// A line above, for the sections after the tabs.
  final bool divider;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(top: divider ? 24 : 0, bottom: 28),
    decoration: divider
        ? const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          )
        : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600),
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
      ('Floor area', property.floorAreaSqm == null ? 'Not given' : '${_area(property.floorAreaSqm!)} m²'),
      ('Rent', '${formatPeso(property.startingPrice)} /mo${property.rooms.length > 1 ? ' and up' : ''}'),
      ('Security deposit', t.securityDeposit > 0 ? formatPeso(t.securityDeposit) : 'None'),
      ('Advance payment', t.advancePayment > 0 ? formatPeso(t.advancePayment) : 'None'),
      ('Minimum stay', pluralize(t.minimumStayMonths, 'month')),
      ('Open now', slots > 0 ? pluralize(slots, 'slot') : 'Full'),
    ];
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
      ),
    );
  }
}

String _area(double sqm) => sqm == sqm.roundToDouble() ? sqm.toInt().toString() : sqm.toStringAsFixed(1);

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
        for (final room in property.rooms) ...[_RoomRow(room: room, onInquire: onInquire), const SizedBox(height: 10)],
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(room.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text.rich(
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
              ),
              if (onInquire != null && open)
                FilledButton(
                  onPressed: () => onInquire!(room),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.peach,
                    foregroundColor: AppColors.coral800,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  child: const Text('Inquire about this room'),
                ),
            ],
          ),
        ],
      ),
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
                  Icon(amenityIcon(a), size: 18, color: AppColors.navy700),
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
                Icon(icon, size: 18, color: AppColors.navy700),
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
          borderRadius: BorderRadius.circular(AppRadius.sm),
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

class _Description extends StatelessWidget {
  const _Description(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final paragraph in property.description.split(RegExp(r'\n{2,}')))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(paragraph, style: const TextStyle(fontSize: 15, height: 1.6, color: AppColors.inkSoft)),
        ),
    ],
  );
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
                      child: const Icon(LucideIcons.badgeCheck, size: 16, color: AppColors.navy700),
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

class _OwnerTools extends StatelessWidget {
  const _OwnerTools(this.property);

  final Property property;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.lavender.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('This is your listing.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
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
            color: i < rating ? AppColors.coral500 : AppColors.lineStrong,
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
            Text(
              'from ${pluralize(reviews.length, 'review')}',
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final review in reviews)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.sm),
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.line)),
      boxShadow: [BoxShadow(color: Color(0x0F141432), blurRadius: 12, offset: Offset(0, -2))],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: PriceText(property)),
            ),
            const SizedBox(width: 12),
            if (openInquiry case final inquiry?)
              // Capped so a large text size wraps the label instead of pushing out the price.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: FilledButton.icon(
                  onPressed: () => onOpenChat(inquiry),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(144, 48),
                    backgroundColor: AppColors.peach,
                    foregroundColor: AppColors.coral800,
                  ),
                  icon: const Icon(LucideIcons.messageCircle, size: 17),
                  label: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Inquiry sent', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                      Text('Open chat'),
                    ],
                  ),
                ),
              )
            else
              FilledButton.icon(
                onPressed: onInquire,
                style: FilledButton.styleFrom(minimumSize: const Size(144, 48)),
                icon: const Icon(LucideIcons.send, size: 17),
                label: const Text('Send inquiry'),
              ),
          ],
        ),
      ),
    ),
  );
}
