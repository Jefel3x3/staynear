import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/places.dart';
import '../models/property.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/owner.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../utils/listing_form.dart';
import '../widgets/common.dart';
import '../widgets/demo_map.dart';
import '../widgets/form_bits.dart';
import '../widgets/owner_bits.dart';
import '../widgets/property_bits.dart';
import '../widgets/room_sheet.dart';
import 'filter_sheet.dart' show ChipToggle;

/// Rooms and photos added here get a `new-` id until the listing is saved.
const _newPrefix = 'new-';

/// Adds a listing ([id] null) or edits one the owner has. Ported from
/// src/pages/owner/PropertyEditorPage.tsx and its sections.
class ListingEditorScreen extends ConsumerWidget {
  const ListingEditorScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return const _Editor(key: ValueKey('new'), property: null);
    final result = ref.watch(ownerPropertiesProvider);
    final properties = result.value;
    Widget body;
    if (result.hasError && properties == null) {
      body = ErrorState(
        message: 'This listing didn’t load. Check your connection and try again.',
        onRetry: () => ref.invalidate(ownerPropertiesProvider),
      );
    } else if (properties == null) {
      body = const LoadingState(label: 'Loading the listing');
    } else {
      final property = properties.where((p) => p.id == id).firstOrNull;
      // Keyed so the form is set up once per listing; refreshes after a save don't reset it.
      if (property != null) return _Editor(key: ValueKey(id), property: property);
      body = EmptyState(
        icon: LucideIcons.building,
        title: 'This listing isn’t yours or no longer exists',
        description: 'You can only edit properties you own.',
        action: OutlinedButton(
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.ownerProperties),
          child: const Text('Back to my properties'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit listing')),
      body: body,
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({super.key, required this.property});

  final Property? property;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final _name = TextEditingController();
  final _floorArea = TextEditingController();
  final _description = TextEditingController();
  final _barangay = TextEditingController();
  final _barangayFocus = FocusNode();
  final _street = TextEditingController();
  final _landmark = TextEditingController();
  final _monthlyRent = TextEditingController();
  final _securityDeposit = TextEditingController();
  final _advancePayment = TextEditingController();
  final _minimumStay = TextEditingController();
  final _otherRules = TextEditingController();
  final _alts = <String, TextEditingController>{};
  final _sectionKeys = {for (final s in ListingSection.values) s: GlobalKey()};

  late PropertyType _type;
  late PropertyCategory _category;
  late GenderPolicy _genderPolicy;
  late Furnishing _furnishing;
  late String _province;
  late String _city;
  GeoPoint? _pin;
  late List<Room> _rooms;
  late Set<Amenity> _amenities;
  late bool _hasCurfew;
  late String _curfewTime;
  late VisitorsPolicy _visitors;
  late PetsPolicy _pets;
  late SmokingPolicy _smoking;
  late List<PropertyPhoto> _photos;

  /// The map fits the city and the saved pin once; moving the pin doesn't re-zoom it.
  GeoPoint? _startPin;
  String _startCity = '';

  /// Bumped on reset so the dropdowns pick up their new values.
  int _generation = 0;
  int _nextId = 0;
  bool _dirty = false;

  /// Errors show after the first try to submit, then update as fields change.
  bool _tried = false;
  bool _nameTried = false;

  /// 'draft' or 'submit' while saving.
  String? _saving;
  String? _photoNote;

  Property? get _property => widget.property;
  ListingStatus get _status => _property?.status ?? ListingStatus.draft;
  bool get _canSubmit => const [ListingStatus.draft, ListingStatus.rejected, ListingStatus.archived].contains(_status);

  @override
  void initState() {
    super.initState();
    _load(_property == null ? ListingValues.empty : ListingValues.fromProperty(_property!));
  }

  void _load(ListingValues v) {
    _name.text = v.name;
    _floorArea.text = v.floorArea;
    _description.text = v.description;
    _barangay.text = v.barangay;
    _street.text = v.street;
    _landmark.text = v.landmark;
    _monthlyRent.text = v.monthlyRent;
    _securityDeposit.text = v.securityDeposit;
    _advancePayment.text = v.advancePayment;
    _minimumStay.text = v.minimumStay;
    _otherRules.text = v.otherRules;
    _type = v.type;
    _category = v.category;
    _genderPolicy = v.genderPolicy;
    _furnishing = v.furnishing;
    _province = v.province;
    _city = v.city;
    _pin = v.pin;
    _startPin = v.pin;
    _startCity = v.city;
    _rooms = [...v.rooms];
    _amenities = {...v.amenities};
    _hasCurfew = v.hasCurfew;
    _curfewTime = v.curfewTime;
    _visitors = v.visitors;
    _pets = v.pets;
    _smoking = v.smoking;
    _photos = [...v.photos];
    for (final c in _alts.values) {
      c.dispose();
    }
    _alts
      ..clear()
      ..addAll({for (final p in v.photos) p.id: TextEditingController(text: p.alt)});
    _generation++;
    _dirty = false;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _floorArea,
      _description,
      _barangay,
      _street,
      _landmark,
      _monthlyRent,
      _securityDeposit,
      _advancePayment,
      _minimumStay,
      _otherRules,
      ..._alts.values,
    ]) {
      c.dispose();
    }
    _barangayFocus.dispose();
    super.dispose();
  }

  /// Marks the form changed and redraws the completion marks.
  void _touch([VoidCallback? change]) => setState(() {
    change?.call();
    _dirty = true;
  });

  String _newId() => '$_newPrefix${DateTime.now().microsecondsSinceEpoch}-${_nextId++}';

  ListingValues get _values => ListingValues(
    name: _name.text,
    type: _type,
    category: _category,
    genderPolicy: _genderPolicy,
    furnishing: _furnishing,
    floorArea: _floorArea.text,
    description: _description.text,
    province: _province,
    city: _city,
    barangay: _barangay.text,
    street: _street.text,
    landmark: _landmark.text,
    pin: _pin,
    rooms: _rooms,
    monthlyRent: _monthlyRent.text,
    securityDeposit: _securityDeposit.text,
    advancePayment: _advancePayment.text,
    minimumStay: _minimumStay.text,
    amenities: _amenities,
    hasCurfew: _hasCurfew,
    curfewTime: _curfewTime,
    visitors: _visitors,
    pets: _pets,
    smoking: _smoking,
    otherRules: _otherRules.text,
    photos: [for (final p in _photos) p.copyWith(alt: _alts[p.id]?.text ?? p.alt)],
  );

  List<CityOption> get _cities => ref.read(servicesProvider).places.cities;

  /* ---------- Saving ---------- */

  void _toast(String message, {String? description}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(persist: false, content: Text(description == null ? message : '$message. $description.')),
      );
  }

  void _scrollTo(ListingSection section) {
    final target = _sectionKeys[section]!.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.ownerProperties);
    }
  }

  Future<void> _saveDraft() async {
    if (listingErrors(_values).containsKey(ListingField.name)) {
      setState(() => _nameTried = true);
      _toast('Name the place before saving the draft.');
      _scrollTo(ListingSection.basics);
      return;
    }
    await _save(submit: false);
  }

  Future<void> _primary() async {
    setState(() => _tried = true);
    final errors = listingErrors(_values);
    if (errors.isNotEmpty) {
      final section = ListingSection.firstWithError(errors);
      _toast('Some details are missing', description: section == null ? null : 'Start with “${section.title}”');
      if (section != null) _scrollTo(section);
      return;
    }
    await _save(submit: _canSubmit);
  }

  Future<void> _save({required bool submit}) async {
    FocusScope.of(context).unfocus();
    final services = ref.read(servicesProvider);
    final userId = ref.read(sessionProvider).user?.id;
    if (userId == null) return;
    final values = _values;
    final draft = ListingValues(
      name: values.name,
      type: values.type,
      category: values.category,
      genderPolicy: values.genderPolicy,
      furnishing: values.furnishing,
      floorArea: values.floorArea,
      description: values.description,
      province: values.province,
      city: values.city,
      barangay: values.barangay,
      street: values.street,
      landmark: values.landmark,
      pin: values.pin,
      // The service gives new rooms their ids.
      rooms: [for (final r in values.rooms) r.id.startsWith(_newPrefix) ? r.copyWith(id: '') : r],
      monthlyRent: values.monthlyRent,
      securityDeposit: values.securityDeposit,
      advancePayment: values.advancePayment,
      minimumStay: values.minimumStay,
      amenities: values.amenities,
      hasCurfew: values.hasCurfew,
      curfewTime: values.curfewTime,
      visitors: values.visitors,
      pets: values.pets,
      smoking: values.smoking,
      otherRules: values.otherRules,
      photos: values.photos,
    ).toDraft(_cities, country: services.places.country);

    setState(() => _saving = submit ? 'submit' : 'draft');
    try {
      final property = _property;
      final saved = property == null
          ? await services.properties.create(userId, draft, submit: submit)
          : await services.properties.update(property.id, draft, submit: submit);
      if (!mounted) return;
      refreshOwnerData(ref);
      setState(() => _dirty = false);
      if (submit) {
        if (saved.status == ListingStatus.active) {
          _toast('Your listing is live', description: 'Renters can find it in search now');
        } else {
          _toast('Sent for review', description: 'StayNear usually checks new listings within a day. We’ll notify you');
        }
        _leave();
      } else if (const [ListingStatus.draft, ListingStatus.rejected, ListingStatus.archived].contains(saved.status)) {
        _toast('Draft saved', description: 'Only you can see it until you submit it for review');
        if (property == null) {
          context.pushReplacement(Routes.ownerEditProperty(saved.id));
        } else {
          setState(() => _load(ListingValues.fromProperty(saved)));
        }
      } else {
        _toast(saved.status == ListingStatus.active ? 'Changes are live' : 'Changes saved');
        _leave();
      }
    } on ServiceException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('The listing wasn’t saved. Try again.');
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your changes to this listing will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      setState(() => _dirty = false);
      _leave();
    }
  }

  /* ---------- Rooms and photos ---------- */

  Future<void> _editRoom(Room? room) async {
    final saved = await showRoomSheet(
      context,
      room: room,
      eyebrow: _name.text.trim().isEmpty ? null : _name.text.trim(),
      onSave: (_) async {},
    );
    if (saved == null) return;
    _touch(() {
      final i = room == null ? -1 : _rooms.indexWhere((r) => r.id == room.id);
      if (i < 0) {
        _rooms.add(saved.copyWith(id: _newId()));
      } else {
        _rooms[i] = saved;
      }
    });
  }

  Future<void> _addPhotos() async {
    final room = maxListingPhotos - _photos.length;
    if (room <= 0) return;
    final picker = ImagePicker();
    List<XFile> files;
    try {
      // Demo: the photos stay on this phone. The backend phase uploads them.
      files = room == 1
          ? [?await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85)]
          : await picker.pickMultiImage(maxWidth: 1600, imageQuality: 85, limit: room);
    } on PlatformException {
      _toast('Photos couldn’t be opened. Allow StayNear to use your photos and try again.');
      return;
    }
    if (files.isEmpty) return;
    final added = files.take(room).toList();
    final skipped = files.length - added.length;
    _touch(() {
      for (final file in added) {
        final id = _newId();
        _photos.add(PropertyPhoto(id: id, url: file.path, thumbUrl: null, alt: '', isPrimary: false, credit: null));
        _alts[id] = TextEditingController();
      }
      _photoNote = skipped > 0
          ? '${pluralize(skipped, 'photo')} skipped. You can add $maxListingPhotos photos in all.'
          : null;
    });
  }

  void _movePhoto(int from, int to) => _touch(() {
    final photo = _photos.removeAt(from);
    _photos.insert(to, photo);
  });

  void _removePhoto(PropertyPhoto photo) => _touch(() {
    _photos.remove(photo);
    _alts.remove(photo.id)?.dispose();
    _photoNote = null;
  });

  Future<void> _pickCurfew() async {
    final parts = _curfewTime.split(':');
    final picked = await showTimePicker(
      context: context,
      helpText: 'Curfew time',
      initialTime: TimeOfDay(hour: int.tryParse(parts.first) ?? 22, minute: int.tryParse(parts.last) ?? 0),
    );
    if (picked == null) return;
    _touch(() => _curfewTime = '${'${picked.hour}'.padLeft(2, '0')}:${'${picked.minute}'.padLeft(2, '0')}');
  }

  /* ---------- Layout ---------- */

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final allErrors = listingErrors(_values);
    final complete = completeSections(allErrors);
    final errors = _tried
        ? allErrors
        : {
            if (_nameTried && allErrors.containsKey(ListingField.name))
              ListingField.name: allErrors[ListingField.name]!,
          };
    final property = _property;

    Widget section(ListingSection s, List<Widget> children) =>
        _SectionCard(key: _sectionKeys[s], section: s, complete: complete.contains(s), children: children);

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(property == null ? 'Add a property' : 'Edit listing'),
          actions: [
            if (property != null && _status == ListingStatus.active)
              TextButton(
                onPressed: () => context.push(Routes.property(property.id)),
                child: const Text('View listing'),
              ),
          ],
        ),
        bottomNavigationBar: _BottomBar(
          dirty: _dirty,
          isNew: property == null,
          canSubmit: _canSubmit,
          saving: _saving,
          onSaveDraft: _saveDraft,
          onPrimary: _primary,
        ),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (property == null)
                  Text(
                    'Save a draft any time. Submit it when every section is complete.',
                    style: text.bodyMedium!.copyWith(color: AppColors.muted),
                  )
                else ...[
                  Text(
                    property.name.isEmpty ? 'Untitled listing' : property.name,
                    style: text.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ListingStatusBadge(_status),
                      if (_status == ListingStatus.active)
                        Text(
                          'Changes appear on the live listing as soon as you save.',
                          style: text.bodySmall!.copyWith(color: AppColors.muted),
                        ),
                      if (_status == ListingStatus.pending)
                        Text(
                          'StayNear is reviewing this listing. Saved changes are part of the review.',
                          style: text.bodySmall!.copyWith(color: AppColors.muted),
                        ),
                    ],
                  ),
                ],
                if (property?.rejectionReason != null &&
                    (_status == ListingStatus.rejected || _status == ListingStatus.archived)) ...[
                  const SizedBox(height: 16),
                  _Note(
                    title: _status == ListingStatus.rejected ? 'What to change' : 'Why it was taken down',
                    body: property!.rejectionReason!,
                  ),
                ],
                const SizedBox(height: 16),
                _SectionJump(complete: complete, onTap: _scrollTo),
                const SizedBox(height: 16),
                section(ListingSection.basics, _basics(errors)),
                section(ListingSection.location, _location(errors)),
                section(ListingSection.rooms, _roomsField(errors)),
                section(ListingSection.terms, _terms(errors)),
                section(ListingSection.rules, _rules(errors)),
                section(ListingSection.photos, _photosField(errors)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? error,
    String? hint,
    String? helper,
    bool number = false,
    String? prefix,
    int maxLines = 1,
    String? counter,
    TextCapitalization capitalization = TextCapitalization.sentences,
  }) => TextField(
    controller: controller,
    onChanged: (_) => _touch(),
    keyboardType: number ? TextInputType.number : (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
    inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)] : null,
    textCapitalization: capitalization,
    minLines: maxLines > 1 ? 3 : null,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
      prefixText: prefix,
      errorText: error,
      errorMaxLines: 3,
      counterText: counter,
      alignLabelWithHint: maxLines > 1,
    ),
  );

  Widget _select<T>(String label, T value, List<T> options, String Function(T) labelOf, ValueChanged<T> onChanged) =>
      SelectField<T>(
        key: ValueKey('$label-$_generation'),
        label: label,
        value: value,
        items: [for (final o in options) (o, labelOf(o))],
        onChanged: (v) => _touch(() => onChanged(v)),
      );

  static const _gap = SizedBox(height: 16);

  List<Widget> _basics(Map<String, String> errors) => [
    _field(
      _name,
      'Listing name',
      error: errors[ListingField.name],
      helper: 'Short and specific, e.g. “Talamban Ladies Boarding House”.',
      capitalization: TextCapitalization.words,
    ),
    _gap,
    _select('Type of place', _type, PropertyType.values, (t) => t.label, (v) => _type = v),
    _gap,
    _select('Best for', _category, PropertyCategory.values, (c) => c.label, (v) => _category = v),
    _gap,
    _select('Who can stay', _genderPolicy, GenderPolicy.values, (g) => g.label, (v) => _genderPolicy = v),
    _gap,
    _select('Furnishing', _furnishing, Furnishing.values, (f) => f.label, (v) => _furnishing = v),
    _gap,
    _field(_floorArea, 'Floor area (m², optional)', error: errors[ListingField.floorArea], number: true),
    _gap,
    _field(
      _description,
      'Description',
      error: errors[ListingField.description],
      helper: 'What’s nearby, what’s shared, who it suits, and anything renters ask about.',
      maxLines: 8,
      counter: '${_description.text.length}/2000',
    ),
  ];

  List<Widget> _location(Map<String, String> errors) {
    final provinces = {for (final c in _cities) c.province}.toList()..sort();
    final cities = _cities.where((c) => c.province == _province).toList()..sort((a, b) => a.city.compareTo(b.city));
    final city = _cities.where((c) => c.city == _city && c.province == _province).firstOrNull;
    final pin = _pin;
    final fitTo = city == null
        ? null
        : [GeoPoint(city.lat, city.lng), if (_startPin != null && _startCity == city.city) _startPin!];

    void setPin(GeoPoint? point) => _touch(() => _pin = point);

    return [
      SelectField<String>(
        key: ValueKey('province-$_generation'),
        label: 'Province',
        value: _province,
        errorText: errors[ListingField.province],
        items: [('', 'Choose a province'), for (final p in provinces) (p, p)],
        onChanged: (p) => _touch(() {
          _province = p;
          _city = '';
          _pin = null;
        }),
      ),
      _gap,
      SelectField<String>(
        key: ValueKey('city-$_province-$_generation'),
        label: 'City or municipality',
        value: _city,
        errorText: errors[ListingField.city],
        items: [
          ('', _province.isEmpty ? 'Choose the province first' : 'Choose a city'),
          for (final c in cities) (c.city, c.city),
        ],
        onChanged: (c) => _touch(() {
          _city = c;
          _pin = null;
        }),
      ),
      _gap,
      RawAutocomplete<String>(
        textEditingController: _barangay,
        focusNode: _barangayFocus,
        optionsBuilder: (value) {
          final query = value.text.trim().toLowerCase();
          final all = city?.barangays ?? const <String>[];
          return all.where((b) => b.toLowerCase().contains(query) && b.toLowerCase() != query);
        },
        onSelected: (_) => _touch(),
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: (_) => _touch(),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'Barangay', errorText: errors[ListingField.barangay]),
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 220, maxWidth: MediaQuery.sizeOf(context).width - 64),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [for (final b in options) ListTile(dense: true, title: Text(b), onTap: () => onSelected(b))],
              ),
            ),
          ),
        ),
      ),
      _gap,
      _field(
        _street,
        'Street address',
        error: errors[ListingField.street],
        helper: 'Renters see the street only after you accept their inquiry.',
        capitalization: TextCapitalization.words,
      ),
      _gap,
      _field(
        _landmark,
        'Nearby landmark (optional)',
        error: errors[ListingField.landmark],
        helper: 'E.g. “5-minute walk to USC Talamban”.',
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          const Expanded(child: FieldLabel('Pin on the map')),
          if (city != null)
            TextButton(
              onPressed: () => setPin(GeoPoint(city.lat, city.lng)),
              child: Text(pin == null ? 'Pin at the city centre' : 'Reset to the city centre'),
            ),
        ],
      ),
      const SizedBox(height: 4),
      if (city == null)
        Container(
          height: 140,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: AppColors.page,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line),
          ),
          child: Text(
            'Choose the province and city first. Then tap the map where the place is.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.muted),
          ),
        )
      else
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 260,
            child: DemoMap(
              markers: const [],
              fitTo: fitTo,
              focus: pin == null ? null : MapFocus(position: pin, label: 'Your place'),
              onPick: setPin,
              semanticLabel: 'Map of ${city.city}. Tap where the entrance is to pin your place.',
            ),
          ),
        ),
      const SizedBox(height: 6),
      if (pin != null || city != null)
        Semantics(
          liveRegion: true,
          child: Text(
            pin != null
                ? 'Pinned at ${pin.lat.toStringAsFixed(4)}, ${pin.lng.toStringAsFixed(4)}. Tap the map again to move it.'
                : 'Tap the map where the entrance is. Search results use this point to measure distance.',
            style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.muted),
          ),
        ),
      ?_error(errors[ListingField.pin], icon: LucideIcons.mapPin),
    ];
  }

  Widget? _error(String? message, {IconData? icon}) => message == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 14, color: AppColors.danger),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 12, color: AppColors.danger)),
              ),
            ],
          ),
        );

  List<Widget> _roomsField(Map<String, String> errors) {
    final text = Theme.of(context).textTheme;
    return [
      if (_rooms.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          decoration: BoxDecoration(
            color: AppColors.page,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              const Icon(LucideIcons.bedDouble, size: 24, color: AppColors.muted),
              const SizedBox(height: 8),
              Text(
                'Add each room, bedspace or unit you rent out, with its own price.',
                textAlign: TextAlign.center,
                style: text.bodyMedium!.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        )
      else
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              for (final (i, room) in _rooms.indexed) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(room.name, style: text.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              '${room.type.label} · ${formatPeso(room.price)}${room.perPerson ? ' per person' : ''} · '
                              '${room.occupied}/${room.capacity} ${room.capacity == 1 ? 'slot' : 'slots'} taken',
                              style: text.bodySmall!.copyWith(color: AppColors.muted),
                            ),
                            const SizedBox(height: 6),
                            RoomStatusBadge(room.status),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit ${room.name}',
                        onPressed: () => _editRoom(room),
                        icon: const Icon(LucideIcons.pencil, size: 18),
                      ),
                      IconButton(
                        tooltip: 'Remove ${room.name}',
                        onPressed: () => _touch(() => _rooms.removeAt(i)),
                        icon: const Icon(LucideIcons.trash2, size: 18),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ?_error(errors[ListingField.rooms]),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () => _editRoom(null),
          icon: const Icon(LucideIcons.plus, size: 18),
          label: const Text('Add a room'),
        ),
      ),
    ];
  }

  List<Widget> _terms(Map<String, String> errors) => [
    _field(
      _monthlyRent,
      'Base monthly rent',
      prefix: '₱ ',
      number: true,
      error: errors[ListingField.monthlyRent],
      helper: 'Used when a renter takes the whole place. Room prices are set per room.',
    ),
    _gap,
    _field(
      _securityDeposit,
      'Security deposit',
      prefix: '₱ ',
      number: true,
      error: errors[ListingField.securityDeposit],
      helper: 'Enter 0 if there is none.',
    ),
    _gap,
    _field(
      _advancePayment,
      'Advance payment',
      prefix: '₱ ',
      number: true,
      error: errors[ListingField.advancePayment],
      helper: 'Enter 0 if there is none.',
    ),
    _gap,
    _field(_minimumStay, 'Minimum stay (months)', number: true, error: errors[ListingField.minimumStay]),
  ];

  List<Widget> _rules(Map<String, String> errors) => [
    const FieldLabel('Amenities for the whole place', padding: EdgeInsets.only(bottom: 10)),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in Amenity.values)
          ChipToggle(
            label: a.label,
            icon: amenityIcon(a),
            pressed: _amenities.contains(a),
            onTap: () => _touch(() => _amenities.contains(a) ? _amenities.remove(a) : _amenities.add(a)),
          ),
      ],
    ),
    const SizedBox(height: 24),
    _select('Visitors', _visitors, VisitorsPolicy.values, (v) => v.label, (v) => _visitors = v),
    _gap,
    _select('Pets', _pets, PetsPolicy.values, (p) => p.label, (v) => _pets = v),
    _gap,
    _select('Smoking', _smoking, SmokingPolicy.values, (s) => s.label, (v) => _smoking = v),
    const SizedBox(height: 8),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('There is a curfew'),
      value: _hasCurfew,
      onChanged: (v) => _touch(() => _hasCurfew = v),
    ),
    if (_hasCurfew) ...[
      Semantics(
        button: true,
        label: 'Curfew time, ${toDisplayTime(_curfewTime)}',
        excludeSemantics: true,
        child: InkWell(
          onTap: _pickCurfew,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Curfew time',
              errorText: errors[ListingField.curfewTime],
              suffixIcon: const Icon(LucideIcons.clock, size: 18),
            ),
            child: Text(toDisplayTime(_curfewTime), style: selectStyle(context)),
          ),
        ),
      ),
      _gap,
    ] else
      const SizedBox(height: 8),
    _field(
      _otherRules,
      'Other house rules (optional)',
      error: errors[ListingField.otherRules],
      helper: 'One rule per line, e.g. “Quiet hours from 10 PM”.',
      maxLines: 6,
    ),
  ];

  List<Widget> _photosField(Map<String, String> errors) {
    final text = Theme.of(context).textTheme;
    final full = _photos.length >= maxListingPhotos;
    return [
      Text(
        'The first photo is the cover. Add a short description to each one so people using screen readers know '
        'what it shows.',
        style: text.bodyMedium!.copyWith(color: AppColors.muted),
      ),
      const SizedBox(height: 12),
      for (final (i, photo) in _photos.indexed)
        Container(
          key: ValueKey(photo.id),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: SizedBox.square(dimension: 88, child: PropertyImage(photo.thumb, decodeWidth: 88)),
                      ),
                      if (i == 0)
                        Positioned(
                          top: 4,
                          left: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.charcoal,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Cover',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _alts[photo.id],
                      onChanged: (_) => _touch(),
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'Photo ${i + 1} description',
                        hintText: 'Bedroom with study desk',
                        errorText: errors[ListingField.photo(photo.id)],
                        errorMaxLines: 3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Move photo ${i + 1} earlier',
                    onPressed: i == 0 ? null : () => _movePhoto(i, i - 1),
                    icon: const Icon(LucideIcons.arrowUp, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Move photo ${i + 1} later',
                    onPressed: i == _photos.length - 1 ? null : () => _movePhoto(i, i + 1),
                    icon: const Icon(LucideIcons.arrowDown, size: 18),
                  ),
                  if (i > 0)
                    TextButton.icon(
                      onPressed: () => _movePhoto(i, 0),
                      icon: const Icon(LucideIcons.star, size: 16),
                      label: const Text('Make cover'),
                    ),
                  Semantics(
                    label: 'Remove photo ${i + 1}',
                    button: true,
                    excludeSemantics: true,
                    child: TextButton.icon(
                      onPressed: () => _removePhoto(photo),
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                      icon: const Icon(LucideIcons.trash2, size: 16),
                      label: const Text('Remove'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: full ? null : _addPhotos,
            icon: const Icon(LucideIcons.imagePlus, size: 18),
            label: const Text('Add photos'),
          ),
          Text('${_photos.length}/$maxListingPhotos photos', style: text.bodySmall!.copyWith(color: AppColors.muted)),
        ],
      ),
      if (_photoNote != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_photoNote!, style: text.bodySmall!.copyWith(color: AppColors.inkSoft)),
        ),
      ?_error(errors[ListingField.photos]),
    ];
  }
}

/// One section of the editor, with its "Complete" mark.
class _SectionCard extends StatelessWidget {
  const _SectionCard({super.key, required this.section, required this.complete, required this.children});

  final ListingSection section;
  final bool complete;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // A Material, so the curfew switch's ink shows on the card.
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: AppColors.panel,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.panelBorder),
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(section.title, style: text.titleMedium)),
                        const SizedBox(height: 2),
                        Text(section.description, style: text.bodySmall!.copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (complete) ...[
                    const SizedBox(width: 12),
                    const Icon(LucideIcons.circleCheck, size: 16, color: AppColors.success),
                    const SizedBox(width: 4),
                    const Text(
                      'Complete',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.success),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// "3 of 6 complete", with a chip per section that scrolls to it.
class _SectionJump extends StatelessWidget {
  const _SectionJump({required this.complete, required this.onTap});

  final Set<ListingSection> complete;
  final ValueChanged<ListingSection> onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${complete.length} of ${ListingSection.values.length} sections complete',
          style: text.labelMedium!.copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final s in ListingSection.values) ...[
                ActionChip(
                  tooltip: '${s.title}, ${complete.contains(s) ? 'complete' : 'not complete'}',
                  avatar: Icon(
                    complete.contains(s) ? LucideIcons.circleCheck : LucideIcons.circleDashed,
                    size: 16,
                    color: complete.contains(s) ? AppColors.success : AppColors.muted,
                  ),
                  label: Text(s.title),
                  onPressed: () => onTap(s),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(LucideIcons.info, size: 16, color: AppColors.danger),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(body, style: text.bodyMedium!.copyWith(color: AppColors.inkSoft)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.dirty,
    required this.isNew,
    required this.canSubmit,
    required this.saving,
    required this.onSaveDraft,
    required this.onPrimary,
  });

  final bool dirty;
  final bool isNew;
  final bool canSubmit;
  final String? saving;
  final VoidCallback onSaveDraft;
  final VoidCallback onPrimary;

  Widget _label(String label, bool busy, {Color color = Colors.white}) => busy
      ? Semantics(
          label: '$label, saving',
          child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: color)),
        )
      : Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

  @override
  Widget build(BuildContext context) {
    final busy = saving != null;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.panelSolid,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  dirty ? 'Unsaved changes' : (isNew ? 'Nothing saved yet' : 'All changes saved'),
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (canSubmit) ...[
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: busy ? null : onSaveDraft,
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: _label('Save draft', saving == 'draft', color: AppColors.charcoal),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: canSubmit ? 3 : 1,
                    child: FilledButton(
                      onPressed: busy ? null : onPrimary,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      child: _label(canSubmit ? 'Submit for review' : 'Save changes', saving == 'submit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
