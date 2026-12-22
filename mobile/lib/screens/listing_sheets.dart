import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/user.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/property_bits.dart';

/* ---------- Send an inquiry ---------- */

/// Opens the inquiry form. Returns the inquiry once it is sent, or null.
Future<Inquiry?> showInquirySheet(BuildContext context, {required Property property, required User user, Room? room}) =>
    showFormSheet<Inquiry>(context, (_) => InquirySheet(property: property, user: user, initialRoomId: room?.id));

/// "Send inquiry": the owner gets the message, and a chat opens so both can keep
/// talking. Ported from src/components/inquiries/InquiryDialog.tsx.
class InquirySheet extends ConsumerStatefulWidget {
  const InquirySheet({super.key, required this.property, required this.user, this.initialRoomId});

  final Property property;
  final User user;

  /// Room chosen before opening, e.g. from "Inquire about this room".
  final String? initialRoomId;

  @override
  ConsumerState<InquirySheet> createState() => _InquirySheetState();
}

class _InquirySheetState extends ConsumerState<InquirySheet> {
  final _form = GlobalKey<FormState>();
  late final List<Room> _rooms = widget.property.rooms.where((r) => r.isAvailable).toList();
  late String _roomId = _rooms.any((r) => r.id == widget.initialRoomId) ? widget.initialRoomId! : '';
  late DateTime? _moveIn = _initialMoveIn();
  late final _occupants = TextEditingController(text: '${widget.user.renterProfile?.occupants ?? 1}');
  late final _message = TextEditingController(
    text:
        'Hi! I’m ${widget.user.firstName} and I’m interested in ${widget.property.name}. '
        'Is it still available, and when can I visit?',
  );
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  String? _error;

  DateTime? _initialMoveIn() {
    final preferred = widget.user.renterProfile?.preferredMoveIn?.toLocal();
    if (preferred == null) return null;
    final now = DateTime.now();
    final day = DateTime(preferred.year, preferred.month, preferred.day);
    return day.isBefore(DateTime(now.year, now.month, now.day)) ? null : day;
  }

  @override
  void dispose() {
    _occupants.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final inquiry = await ref
          .read(servicesProvider)
          .inquiries
          .create(
            propertyId: widget.property.id,
            roomId: _roomId.isEmpty ? null : _roomId,
            renterId: widget.user.id,
            message: _message.text,
            moveInDate: _moveIn,
            occupants: int.parse(_occupants.text.trim()),
          );
      if (mounted) Navigator.of(context).pop(inquiry);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your inquiry wasn’t sent. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setOccupants(int next) {
    final value = next.clamp(1, 10);
    _occupants.text = '$value';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final profile = widget.user.renterProfile;
    final property = widget.property;
    final terms = property.terms;
    final today = DateUtils.dateOnly(DateTime.now());
    final days = [for (var i = 0; i < 14; i++) today.add(Duration(days: i))];
    final inStrip = _moveIn != null && days.any((d) => DateUtils.isSameDay(d, _moveIn));
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(inStrip ? _moveIn! : today);
    final occupants = int.tryParse(_occupants.text.trim()) ?? 1;
    // The field is narrow, so its error shows on its own line under the stepper.
    final occupantsError = _autovalidate == AutovalidateMode.disabled ? null : _occupantsRule(_occupants.text);
    final photo = property.primaryPhoto;

    return Form(
      key: _form,
      autovalidateMode: _autovalidate,
      child: SheetFrame(
        title: 'Send an inquiry',
        description: 'The owner gets your message, and a chat opens so you can keep talking.',
        primary: ArrowPillButton(label: 'Send inquiry', loading: _busy, onPressed: _submit),
        children: [
          // What they're asking about
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox.square(
                    dimension: 64,
                    child: photo == null
                        ? const ColoredBox(color: AppColors.fogDeep)
                        : PropertyImage(photo.thumb, decodeWidth: 64),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        property.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      LocationLine(property),
                      const SizedBox(height: 2),
                      PriceText(property, size: PriceSize.sm),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Room
          Semantics(header: true, child: Text('Room', style: text.titleSmall)),
          const SizedBox(height: 8),
          _ChoiceRow(
            selected: _roomId.isEmpty,
            title: _rooms.isNotEmpty ? 'Any open room' : 'Ask about the next opening',
            detail: _rooms.isNotEmpty ? 'Let the owner suggest one' : 'Every room is taken right now',
            onTap: () => setState(() => _roomId = ''),
          ),
          for (final r in _rooms) ...[
            const SizedBox(height: 8),
            _ChoiceRow(
              selected: _roomId == r.id,
              title: r.name,
              detail: '${r.type.label} · ${r.perPerson ? '${pluralize(r.openSlots, 'bed')} left' : 'Open'}',
              price: formatPeso(r.price),
              priceNote: r.perPerson ? 'per person /mo' : '/mo',
              onTap: () => setState(() => _roomId = r.id),
            ),
          ],
          const SizedBox(height: 24),

          // Move-in day
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      text: 'Move-in date',
                      children: [
                        TextSpan(
                          text: ' (optional)',
                          style: text.bodyMedium!.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                    style: text.titleSmall,
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(monthLabel, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 76,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                _DayPill(
                  selected: _moveIn == null,
                  label: 'Not sure yet',
                  top: 'Not',
                  bottom: 'sure',
                  onTap: () => setState(() => _moveIn = null),
                ),
                for (final (i, d) in days.indexed)
                  _DayPill(
                    selected: _moveIn != null && DateUtils.isSameDay(d, _moveIn),
                    label: MaterialLocalizations.of(context).formatFullDate(d),
                    top: i == 0 ? 'Today' : _weekdays[d.weekday - 1],
                    bottom: '${d.day}',
                    onTap: () => setState(() => _moveIn = d),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          DateField(
            label: 'Or pick a date',
            emptyLabel: 'Flexible',
            value: _moveIn,
            onChanged: (d) => setState(() => _moveIn = d),
          ),
          const SizedBox(height: 24),

          // People
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('People staying', style: text.titleSmall),
                    Text('Up to 10. For more, say so in your message.', style: text.bodySmall!.copyWith(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _StepButton(
                icon: LucideIcons.minus,
                tooltip: 'One fewer person',
                onPressed: occupants > 1 ? () => _setOccupants(occupants - 1) : null,
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 60,
                child: TextFormField(
                  controller: _occupants,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  onChanged: (_) => setState(() {}),
                  validator: _occupantsRule,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    hintText: '1',
                    errorStyle: TextStyle(height: 0, fontSize: 0),
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _StepButton(
                icon: LucideIcons.plus,
                tooltip: 'One more person',
                onPressed: occupants < 10 ? () => _setOccupants(occupants + 1) : null,
              ),
            ],
          ),
          if (occupantsError != null) ...[
            const SizedBox(height: 6),
            Text(occupantsError, style: text.bodySmall!.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: 24),

          // Message
          TextFormField(
            controller: _message,
            minLines: 4,
            maxLines: 10,
            maxLength: inquiryMessageMax,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            validator: validateInquiryMessage,
            decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true, errorMaxLines: 2),
          ),
          const SizedBox(height: 16),

          // Money, so nobody is surprised at move-in
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.fog, borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text('Paid to the owner at move-in', style: text.titleSmall)),
                const SizedBox(height: 6),
                _CostRow('Advance', terms.advancePayment > 0 ? formatPeso(terms.advancePayment) : 'None'),
                _CostRow('Security deposit', terms.securityDeposit > 0 ? formatPeso(terms.securityDeposit) : 'None'),
                _CostRow(
                  'Total before moving in',
                  formatPeso(terms.advancePayment + terms.securityDeposit),
                  strong: true,
                ),
                _CostRow('Minimum stay', pluralize(terms.minimumStayMonths, 'month'), last: true),
                const SizedBox(height: 6),
                Text(
                  'You pay the owner directly. StayNear never handles payments.',
                  style: text.bodySmall!.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(LucideIcons.userRound, size: 16, color: AppColors.charcoal),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    profile != null
                        ? 'The owner will also see your renter profile: '
                              '${profile.occupationDetail.isEmpty ? 'occupation' : profile.occupationDetail}, '
                              '${profile.schoolOrWorkplace.isEmpty ? 'school or workplace' : profile.schoolOrWorkplace} '
                              'and a ${formatPeso(profile.budgetMonthly)} budget. You can change it in Profile & settings.'
                        : 'Owners reply faster when they know who’s asking. Add a renter profile in Profile & settings.',
                    style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[const SizedBox(height: 16), FormAlert(_error!)],
        ],
      ),
    );
  }
}

final _occupantsRule = validateOccupants(overMessage: 'For more than 10 people, mention it in your message.');

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// One choice drawn as a tappable row with a radio circle.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.selected,
    required this.title,
    required this.detail,
    required this.onTap,
    this.price,
    this.priceNote,
  });

  final bool selected;
  final String title;
  final String detail;
  final String? price;
  final String? priceNote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    label: [title, detail, if (price != null) '$price $priceNote'].join(', '),
    excludeSemantics: true,
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        side: BorderSide(color: selected ? AppColors.charcoal : AppColors.line, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: AppMotion.fast,
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: selected ? AppColors.charcoal : AppColors.lineStrong, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(color: AppColors.charcoal, shape: BoxShape.circle),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(detail, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ),
                if (price != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(price!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(priceNote ?? '', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// A day in the move-in strip: weekday over the date; charcoal when picked.
class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.selected,
    required this.label,
    required this.top,
    required this.bottom,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final String top;
  final String bottom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.charcoal : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          side: BorderSide(color: selected ? AppColors.charcoal : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 58,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(top, style: TextStyle(fontSize: 12, color: selected ? Colors.white : AppColors.muted)),
                const SizedBox(height: 2),
                Text(
                  bottom,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    style: IconButton.styleFrom(
      fixedSize: const Size(48, 48),
      backgroundColor: AppColors.surface,
      disabledBackgroundColor: AppColors.surface.withValues(alpha: 0.5),
      side: const BorderSide(color: AppColors.lineStrong),
    ),
  );
}

class _CostRow extends StatelessWidget {
  const _CostRow(this.label, this.value, {this.strong = false, this.last = false});

  final String label;
  final String value;
  final bool strong;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: AppColors.lineStrong, width: 0.6)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
              color: strong ? AppColors.ink : AppColors.muted,
            ),
          ),
        ),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

/* ---------- Report a listing ---------- */

/// Opens the report form. Returns true once the report is sent.
Future<bool> showReportSheet(BuildContext context, {required Property property, required String reporterId}) async =>
    await showFormSheet<bool>(
      context,
      (_) => ReportSheet(
        targetType: ReportTarget.property,
        targetId: property.id,
        targetName: property.name,
        reporterId: reporterId,
      ),
    ) ??
    false;

/// The same form for a chat. [otherName] is the person on the other side.
Future<bool> showConversationReportSheet(
  BuildContext context, {
  required String conversationId,
  required String otherName,
  required String reporterId,
}) async =>
    await showFormSheet<bool>(
      context,
      (_) => ReportSheet(
        targetType: ReportTarget.conversation,
        targetId: conversationId,
        targetName: 'Your conversation with $otherName',
        reporterId: reporterId,
      ),
    ) ??
    false;

/// Reasons that fit a listing. Harassment is only offered for people and chats.
const listingReportReasons = [
  ReportReason.misleading,
  ReportReason.wrongPrice,
  ReportReason.notAvailable,
  ReportReason.scam,
  ReportReason.inappropriate,
  ReportReason.other,
];

/// Reasons that fit a chat.
const conversationReportReasons = [
  ReportReason.scam,
  ReportReason.harassment,
  ReportReason.inappropriate,
  ReportReason.other,
];

/// Ported from src/components/inquiries/ReportDialog.tsx.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({
    super.key,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.reporterId,
  });

  final ReportTarget targetType;
  final String targetId;

  /// Shown above the title: the listing's name, or "Your conversation with Ramon C."
  final String targetName;
  final String reporterId;

  bool get isListing => targetType == ReportTarget.property;

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final _form = GlobalKey<FormState>();
  final _details = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;
  ReportReason? _reason;
  var _tried = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final fieldsOk = _form.currentState!.validate();
    setState(() => _tried = true);
    if (!fieldsOk || _reason == null) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(servicesProvider)
          .reports
          .create(
            targetType: widget.targetType,
            targetId: widget.targetId,
            reporterId: widget.reporterId,
            reason: _reason!,
            details: _details.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your report wasn’t sent. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Form(
      key: _form,
      autovalidateMode: _autovalidate,
      child: SheetFrame(
        eyebrow: widget.targetName,
        title: widget.isListing ? 'Report this listing' : 'Report this conversation',
        description: widget.isListing
            ? 'Reports are private. The owner won’t see who sent them.'
            : 'Reports are private. The other person won’t see who sent them. Our team may read this chat.',
        primary: FilledButton(
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            disabledBackgroundColor: AppColors.danger.withValues(alpha: 0.5),
            minimumSize: const Size.fromHeight(52),
          ),
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Send report'),
        ),
        children: [
          Semantics(header: true, child: Text('What went wrong?', style: text.titleSmall)),
          const SizedBox(height: 8),
          RadioGroup<ReportReason>(
            groupValue: _reason,
            onChanged: (r) => setState(() => _reason = r),
            child: Column(
              children: [
                for (final reason in widget.isListing ? listingReportReasons : conversationReportReasons) ...[
                  _ReasonTile(
                    reason: reason,
                    selected: _reason == reason,
                    onTap: () => setState(() => _reason = reason),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          if (_tried && _reason == null)
            Semantics(
              liveRegion: true,
              child: Text('Choose what went wrong.', style: text.bodySmall!.copyWith(color: AppColors.danger)),
            ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _details,
            minLines: 4,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            validator: validateReportDetails,
            decoration: const InputDecoration(
              labelText: 'Details',
              hintText: 'What happened, and when?',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[const SizedBox(height: 16), FormAlert(_error!)],
        ],
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({required this.reason, required this.selected, required this.onTap});

  final ReportReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: selected ? AppColors.lavender.withValues(alpha: 0.6) : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: selected ? AppColors.navy800 : AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Radio<ReportReason>(value: reason, activeColor: AppColors.navy800),
              const SizedBox(width: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(reason.label, style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(reason.hint, style: text.bodySmall!.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
