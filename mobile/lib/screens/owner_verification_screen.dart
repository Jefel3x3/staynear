import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/owner.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/auth_widgets.dart' show FormAlert, SubmitButton;
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/owner_bits.dart';

/// One document StayNear asks for. Labels are stored with the request.
class _Slot {
  const _Slot(this.label, this.hint, {this.required = false});

  final String label;
  final String hint;
  final bool required;
}

/// From src/constants/verification.ts.
const _slots = {
  VerificationKind.owner: [
    _Slot('Government ID', 'Passport, UMID, driver’s licence or PhilSys ID', required: true),
    _Slot('Proof of ownership', 'Land title, tax declaration, or a lease that lets you sublet', required: true),
    _Slot('Business permit', 'If you run the place as a business'),
  ],
  VerificationKind.property: [
    _Slot('Barangay permit', 'Or a barangay clearance for the address'),
    _Slot('Mayor’s or business permit', 'For boarding houses and dormitories'),
    _Slot('Fire safety certificate', 'FSIC from the Bureau of Fire Protection'),
    _Slot('Proof of ownership', 'If it differs from the one on your owner check'),
  ],
};

typedef _Copy = ({IconData icon, String title, String body});

const _ownerCopy = <VerificationStatus, _Copy>{
  VerificationStatus.unverified: (
    icon: LucideIcons.shieldQuestion,
    title: 'You aren’t verified yet',
    body: 'Verified owners get a badge on every listing, and renters reply to them more often.',
  ),
  VerificationStatus.pending: (
    icon: LucideIcons.clock,
    title: 'Your documents are in review',
    body: 'StayNear usually checks them within two working days.',
  ),
  VerificationStatus.verified: (
    icon: LucideIcons.shieldCheck,
    title: 'You’re a verified owner',
    body: 'Your listings show the verified badge.',
  ),
  VerificationStatus.rejected: (
    icon: LucideIcons.shieldX,
    title: 'Your verification wasn’t approved',
    body: 'Read the note below, then send new documents.',
  ),
};

bool _canSend(VerificationStatus s) => s == VerificationStatus.unverified || s == VerificationStatus.rejected;

/// The owner's identity check and optional property checks. Ported from
/// src/pages/owner/OwnerVerificationPage.tsx.
class OwnerVerificationScreen extends ConsumerWidget {
  const OwnerVerificationScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, VerificationKind kind, Property? property) async {
    final user = ref.read(sessionProvider).user;
    if (user == null) return;
    final services = ref.read(servicesProvider);
    final messenger = ScaffoldMessenger.of(context);
    final sent = await showFormSheet<bool>(
      context,
      (_) => _VerificationSheet(
        kind: kind,
        eyebrow: property?.name,
        onSubmit: (documents) async {
          await services.verification.submit(
            kind: kind,
            subjectId: property?.id ?? user.id,
            submittedBy: user.id,
            documents: documents,
          );
          if (kind == VerificationKind.owner) {
            final fresh = await services.users.getById(user.id);
            if (fresh != null) ref.read(sessionProvider.notifier).userChanged(fresh);
          }
        },
      ),
    );
    if (sent != true) return;
    refreshOwnerData(ref);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          persist: false,
          content: Text('Documents sent. We’ll notify you when StayNear has checked them.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final result = ref.watch(ownerVerificationProvider);
    final data = result.value;

    Widget body;
    if (user == null) {
      body = const LoadingState();
    } else if (result.hasError && data == null) {
      body = ErrorState(
        message: 'Verification didn’t load. Check your connection and try again.',
        onRetry: () => ref.invalidate(ownerVerificationProvider),
      );
    } else if (data == null) {
      body = const LoadingState(label: 'Loading verification');
    } else {
      final (requests, properties) = data;
      VerificationRequest? latestFor(String id) => requests.where((r) => r.subjectId == id).firstOrNull;
      final status = user.ownerVerificationStatus;
      final copy = _ownerCopy[status]!;
      final ownerRequest = latestFor(user.id);

      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            'Checks that build renters’ trust. Admins review every submission.',
            style: text.bodyMedium!.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(color: AppColors.stone, shape: BoxShape.circle),
                      child: Icon(copy.icon, size: 20, color: AppColors.charcoal),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FieldLabel('Owner check'),
                          const SizedBox(height: 2),
                          Semantics(header: true, child: Text(copy.title, style: text.titleMedium)),
                          const SizedBox(height: 2),
                          Text(copy.body, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_canSend(status)) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _open(context, ref, VerificationKind.owner, null),
                    child: Text(status == VerificationStatus.rejected ? 'Send new documents' : 'Get verified'),
                  ),
                ],
                if (ownerRequest != null) _Documents(ownerRequest),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Semantics(header: true, child: Text('Property checks', style: text.titleMedium)),
          const SizedBox(height: 2),
          Text(
            'Optional. Verified listings show a badge on their photos.',
            style: text.bodyMedium!.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          if (properties.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              decoration: BoxDecoration(
                color: AppColors.page,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  Text('Add a property first.', style: text.bodyMedium!.copyWith(color: AppColors.muted)),
                  TextButton(
                    onPressed: () => context.push(Routes.ownerNewProperty),
                    child: const Text('Add a property'),
                  ),
                ],
              ),
            )
          else
            for (final property in properties)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _Card(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(LucideIcons.building, size: 16, color: AppColors.muted),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  property.name,
                                  style: text.titleSmall,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                VerificationBadge(property.verificationStatus),
                              ],
                            ),
                          ),
                          if (_canSend(property.verificationStatus)) ...[
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => _open(context, ref, VerificationKind.property, property),
                              child: Text(
                                property.verificationStatus == VerificationStatus.rejected
                                    ? 'Send new documents'
                                    : 'Verify',
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (latestFor(property.id) case final request?) _Documents(request),
                    ],
                  ),
                ),
              ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Verification')),
      body: RefreshIndicator(
        onRefresh: () {
          ref.invalidate(ownerVerificationProvider);
          return ref.read(ownerVerificationProvider.future);
        },
        child: body,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.panel,
      border: Border.all(color: AppColors.panelBorder),
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: child,
  );
}

/// What was sent, when, and StayNear's note.
class _Documents extends StatelessWidget {
  const _Documents(this.request);

  final VerificationRequest request;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reviewed = request.reviewedAt;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: AppColors.page, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sent ${formatDate(request.submittedAt)}${reviewed == null ? '' : ' · reviewed ${formatDate(reviewed)}'}',
            style: text.bodySmall!.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          for (final d in request.documents)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(LucideIcons.fileText, size: 14, color: AppColors.muted),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${d.label}: ',
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          TextSpan(text: d.fileName),
                        ],
                      ),
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          if (request.note case final note?) ...[
            const Divider(height: 16),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Note from StayNear: ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: note),
                ],
              ),
              style: text.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}

/// Pick a photo of each document and send them. Ported from
/// src/components/owner/VerificationDialog.tsx.
class _VerificationSheet extends StatefulWidget {
  const _VerificationSheet({required this.kind, this.eyebrow, required this.onSubmit});

  final VerificationKind kind;
  final String? eyebrow;
  final Future<void> Function(List<VerificationDocument> documents) onSubmit;

  @override
  State<_VerificationSheet> createState() => _VerificationSheetState();
}

class _VerificationSheetState extends State<_VerificationSheet> {
  /// Slot label → file name.
  final _files = <String, String>{};
  bool _busy = false;
  String? _error;

  List<_Slot> get _slotsForKind => _slots[widget.kind]!;

  Future<void> _pick(_Slot slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.images),
              title: const Text('Choose from your photos'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 2000, imageQuality: 85);
      if (file == null || !mounted) return;
      setState(() {
        // A readable name instead of the camera's temporary one: "barangay-permit.jpg".
        final dot = file.name.lastIndexOf('.');
        final ext = dot < 0 ? '.jpg' : file.name.substring(dot).toLowerCase();
        final slug = slot.label.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
        _files[slot.label] = '$slug$ext';
        _error = null;
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() => _error = 'The camera or photos couldn’t be opened. Allow StayNear to use them and try again.');
    }
  }

  Future<void> _submit() async {
    final missing = _slotsForKind.where((s) => s.required && !_files.containsKey(s.label)).toList();
    final documents = [
      for (final s in _slotsForKind)
        if (_files[s.label] case final name?) VerificationDocument(label: s.label, fileName: name),
    ];
    if (missing.isNotEmpty) {
      setState(() => _error = 'Add your ${missing.map((s) => s.label.toLowerCase()).join(' and ')}.');
      return;
    }
    if (documents.isEmpty) {
      setState(() => _error = 'Add at least one document.');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await widget.onSubmit(documents);
      if (mounted) Navigator.of(context).pop(true);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The documents weren’t sent. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final owner = widget.kind == VerificationKind.owner;
    return SheetFrame(
      eyebrow: widget.eyebrow,
      title: owner ? 'Verify your identity' : 'Verify this property',
      description: owner
          ? 'StayNear checks that you are who you say and that you may rent the place out.'
          : 'Permits show renters the place meets local rules. Add whatever you have.',
      primary: SubmitButton(label: 'Send for review', busy: _busy, onPressed: _submit),
      children: [
        for (final (i, slot) in _slotsForKind.indexed) ...[
          if (i > 0) const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: slot.label),
                            if (!slot.required)
                              const TextSpan(
                                text: ' (optional)',
                                style: TextStyle(fontWeight: FontWeight.w400, color: AppColors.muted),
                              ),
                          ],
                        ),
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      if (_files[slot.label] case final name?)
                        Row(
                          children: [
                            const Icon(LucideIcons.fileCheck2, size: 14, color: AppColors.success),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall!.copyWith(color: AppColors.success),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(slot.hint, style: text.bodySmall!.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (_files.containsKey(slot.label))
                  Semantics(
                    label: 'Remove ${slot.label} file',
                    button: true,
                    excludeSemantics: true,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _files.remove(slot.label)),
                      style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
                      icon: const Icon(LucideIcons.x, size: 16),
                      label: const Text('Remove'),
                    ),
                  )
                else
                  Semantics(
                    label: 'Add a photo of your ${slot.label.toLowerCase()}',
                    button: true,
                    excludeSemantics: true,
                    child: OutlinedButton.icon(
                      onPressed: () => _pick(slot),
                      icon: const Icon(LucideIcons.paperclip, size: 16),
                      label: const Text('Add'),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Take a clear photo of each document. Only the file names are kept in this demo; nothing is uploaded.',
          style: text.bodySmall!.copyWith(color: AppColors.muted),
        ),
        if (_error != null) ...[const SizedBox(height: 16), FormAlert(_error!)],
      ],
    );
  }
}
