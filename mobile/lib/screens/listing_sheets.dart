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
import '../widgets/form_bits.dart';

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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final profile = widget.user.renterProfile;
    return Form(
      key: _form,
      autovalidateMode: _autovalidate,
      child: SheetFrame(
        eyebrow: widget.property.name,
        title: 'Send an inquiry',
        description: 'The owner gets your message and a chat opens so you can keep talking.',
        primary: SubmitButton(label: 'Send inquiry', busy: _busy, onPressed: _submit),
        children: [
          SelectField<String>(
            label: 'Room',
            value: _roomId,
            items: [
              ('', _rooms.isNotEmpty ? 'Any open room' : 'Ask about the next opening'),
              for (final r in _rooms) (r.id, '${r.name} · ${r.type.label} · ${formatPeso(r.price)}/mo'),
            ],
            onChanged: (v) => setState(() => _roomId = v),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: DateField(
                  label: 'Move-in date',
                  emptyLabel: 'Flexible',
                  value: _moveIn,
                  onChanged: (d) => setState(() => _moveIn = d),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _occupants,
                  keyboardType: TextInputType.number,
                  validator: validateOccupants(overMessage: 'For more than 10 people, mention it in your message.'),
                  decoration: const InputDecoration(labelText: 'People staying', errorMaxLines: 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _message,
            minLines: 5,
            maxLines: 10,
            maxLength: inquiryMessageMax,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            validator: validateInquiryMessage,
            decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true, errorMaxLines: 2),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.page, borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(LucideIcons.userRound, size: 16, color: AppColors.navy700),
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
                    style: text.bodySmall!.copyWith(color: AppColors.inkSoft),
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
