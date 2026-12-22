import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/property.dart';
import '../screens/filter_sheet.dart' show ChipToggle;
import '../services/contracts.dart';
import '../utils/listing_form.dart';
import 'auth_widgets.dart' show FormAlert, SubmitButton;
import 'common.dart';
import 'form_bits.dart';
import 'property_bits.dart';

/// Adds or edits one room. [onSave] stores it (the Rooms page) or keeps it in the
/// editor; a [ServiceException] it throws shows in the sheet. Returns the saved room.
/// Ported from src/components/owner/RoomDialog.tsx.
Future<Room?> showRoomSheet(
  BuildContext context, {
  Room? room,
  String? eyebrow,
  required Future<void> Function(Room room) onSave,
}) => showFormSheet<Room>(context, (_) => RoomSheet(room: room, eyebrow: eyebrow, onSave: onSave));

class RoomSheet extends StatefulWidget {
  const RoomSheet({super.key, this.room, this.eyebrow, required this.onSave});

  /// Null adds a new room.
  final Room? room;

  /// Shown above the title, e.g. the property name.
  final String? eyebrow;
  final Future<void> Function(Room room) onSave;

  @override
  State<RoomSheet> createState() => _RoomSheetState();
}

class _RoomSheetState extends State<RoomSheet> {
  late final Room _start = widget.room ?? emptyRoom;
  late final _name = TextEditingController(text: _start.name);
  late final _price = TextEditingController(text: '${_start.price}');
  late final _capacity = TextEditingController(text: '${_start.capacity}');
  late final _occupied = TextEditingController(text: '${_start.occupied}');
  late RoomType _type = _start.type;
  late RoomStatus _status = _start.status;
  late final Set<Amenity> _amenities = {..._start.amenities};

  /// Errors show after the first try, then update as the fields change.
  bool _tried = false;
  bool _busy = false;
  String? _submitError;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _capacity.dispose();
    _occupied.dispose();
    super.dispose();
  }

  Map<String, String> get _errors =>
      roomErrors(name: _name.text, price: _price.text, capacity: _capacity.text, occupied: _occupied.text);

  Future<void> _save() async {
    setState(() {
      _tried = true;
      _submitError = null;
    });
    if (_errors.isNotEmpty) return;
    final capacity = int.parse(_capacity.text.trim());
    final occupied = int.parse(_occupied.text.trim());
    final room = Room(
      id: widget.room?.id ?? '',
      name: _name.text.trim(),
      type: _type,
      price: int.parse(_price.text.trim()),
      capacity: capacity,
      occupied: occupied,
      // Keep the status honest: a room can't be open when every slot is taken.
      status: _status == RoomStatus.available && occupied >= capacity ? RoomStatus.full : _status,
      amenities: [
        for (final a in roomAmenities)
          if (_amenities.contains(a)) a,
      ],
    );
    setState(() => _busy = true);
    try {
      await widget.onSave(room);
      if (mounted) Navigator.of(context).pop(room);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _submitError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final errors = _tried ? _errors : const <String, String>{};
    final perPerson = _type == RoomType.bedspace || _type == RoomType.shared;

    Widget number(TextEditingController controller, String label, String key, {String? prefix}) => TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
      textInputAction: TextInputAction.next,
      onChanged: (_) => _tried ? setState(() {}) : null,
      decoration: InputDecoration(labelText: label, prefixText: prefix, errorText: errors[key], errorMaxLines: 2),
    );

    return SheetFrame(
      eyebrow: widget.eyebrow,
      title: widget.room == null ? 'Add a room' : 'Edit ${widget.room!.name}',
      description: 'Each room or unit has its own price and capacity.',
      primary: SubmitButton(label: widget.room == null ? 'Add room' : 'Save room', busy: _busy, onPressed: _save),
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _tried ? setState(() {}) : null,
          decoration: InputDecoration(labelText: 'Room name', hintText: 'Room 2A', errorText: errors['name']),
        ),
        const SizedBox(height: 16),
        SelectField<RoomType>(
          label: 'Type',
          value: _type,
          items: [for (final t in RoomType.values) (t, t.label)],
          onChanged: (t) => setState(() => _type = t),
        ),
        const SizedBox(height: 16),
        number(_price, perPerson ? 'Price per person, monthly' : 'Monthly price', 'price', prefix: '₱ '),
        const SizedBox(height: 16),
        SelectField<RoomStatus>(
          label: 'Status',
          value: _status,
          items: [for (final s in RoomStatus.values) (s, s.label)],
          onChanged: (s) => setState(() => _status = s),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: number(_capacity, perPerson ? 'Beds' : 'People who can stay', 'capacity')),
            const SizedBox(width: 12),
            Expanded(child: number(_occupied, perPerson ? 'Beds taken' : 'People staying now', 'occupied')),
          ],
        ),
        const FieldLabel('In this room', padding: EdgeInsets.only(top: 24, bottom: 10)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in roomAmenities)
              ChipToggle(
                label: a.label,
                icon: amenityIcon(a),
                pressed: _amenities.contains(a),
                onTap: () => setState(() => _amenities.contains(a) ? _amenities.remove(a) : _amenities.add(a)),
              ),
          ],
        ),
        if (_submitError != null) ...[const SizedBox(height: 20), FormAlert(_submitError!)],
      ],
    );
  }
}
