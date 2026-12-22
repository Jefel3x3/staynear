import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/user.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/property_bits.dart';

/// "Profile & settings". Ported from src/pages/account/AccountPage.tsx and the forms
/// in src/components/account.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    await ref.read(sessionProvider.notifier).signOut();
    router.go(Routes.explore);
    messenger.showSnackBar(const SnackBar(content: Text('You’re signed out.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    if (user == null) return const Scaffold(body: LoadingState());
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: ListView(
          // Keyed by user so the forms reset when the demo switches accounts.
          key: ValueKey(user.id),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Member since ${formatDate(user.createdAt)}',
                style: text.bodyMedium!.copyWith(color: AppColors.muted),
              ),
            ),
            _Section(
              title: 'Your details',
              description: 'Your name appears on inquiries and messages.',
              child: _ProfileForm(user: user),
            ),
            _Section(
              title: 'Renter profile',
              description: 'Owners see this when you send an inquiry. A complete profile gets faster replies.',
              child: _RenterProfileForm(user: user),
            ),
            _Section(
              title: 'Renting out a place',
              child: _OwnerTools(user: user),
            ),
            const _Section(title: 'Password', child: _PasswordForm()),
            _Section(
              title: 'Sign out',
              description: 'Sign out of StayNear on this device.',
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => _signOut(context, ref),
                  icon: const Icon(LucideIcons.logOut, size: 18),
                  label: const Text('Sign out'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, this.description, required this.child});

  final String title;
  final String? description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: text.titleMedium)),
          if (description != null) ...[
            const SizedBox(height: 4),
            Text(description!, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Save and, once something changed, Cancel.
class _FormButtons extends StatelessWidget {
  const _FormButtons({
    required this.label,
    required this.busy,
    required this.dirty,
    required this.onSave,
    this.onCancel,
  });

  final String label;
  final bool busy;
  final bool dirty;
  final VoidCallback onSave;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      FilledButton(
        onPressed: dirty && !busy ? onSave : null,
        child: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(label),
      ),
      if (dirty && onCancel != null && !busy) ...[
        const SizedBox(width: 8),
        TextButton(
          onPressed: onCancel,
          style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
          child: const Text('Cancel'),
        ),
      ],
    ],
  );
}

/* ---------- Your details ---------- */

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.user});

  final User user;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController();
  late final _phone = TextEditingController();
  late final _city = TextEditingController();
  final _cityFocus = FocusNode();
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fill(widget.user);
    for (final c in [_name, _phone, _city]) {
      c.addListener(_changed);
    }
  }

  void _fill(User user) {
    _name.text = user.fullName;
    _phone.text = user.phoneNumber ?? '';
    _city.text = user.city ?? '';
  }

  void _changed() => setState(() {});

  bool get _dirty =>
      _name.text != widget.user.fullName ||
      _phone.text != (widget.user.phoneNumber ?? '') ||
      _city.text != (widget.user.city ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  void _cancel() {
    _fill(widget.user);
    setState(() {
      _error = null;
      _autovalidate = AutovalidateMode.disabled;
    });
    _form.currentState!.reset();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(servicesProvider)
          .users
          .update(
            widget.user.id,
            fullName: _name.text.trim(),
            phoneNumber: normalizePhone(_phone.text) ?? '',
            city: _city.text.trim(),
          );
      if (!mounted) return;
      ref.read(sessionProvider.notifier).userChanged(updated);
      _fill(updated);
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your changes weren’t saved. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final user = widget.user;
    final cities = {for (final c in ref.read(servicesProvider).places.cities) c.city}.toList()..sort();

    return Form(
      key: _form,
      autovalidateMode: _autovalidate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _AvatarPicker(user: user),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: AppColors.page, borderRadius: BorderRadius.circular(AppRadius.sm)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Email', style: text.bodySmall!.copyWith(color: AppColors.muted)),
                      Text(
                        user.email,
                        style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (user.emailVerified)
                            const StatusBadge('Verified', tone: BadgeTone.success, icon: LucideIcons.badgeCheck)
                          else ...[
                            const StatusBadge('Not verified', tone: BadgeTone.warning),
                            InkWell(
                              onTap: () => context.push(
                                Uri(path: Routes.verifyEmail, queryParameters: {'from': Routes.account}).toString(),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Text(
                                  'Verify now',
                                  style: text.bodyMedium!.copyWith(
                                    color: AppColors.coral700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            validator: validateFullName,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.next,
            validator: validatePhone,
            decoration: const InputDecoration(
              labelText: 'Mobile number (optional)',
              hintText: '0917 555 0142',
              helperText: 'Owners see it only after they accept your inquiry.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 16),
          RawAutocomplete<String>(
            textEditingController: _city,
            focusNode: _cityFocus,
            optionsBuilder: (value) {
              final q = value.text.trim().toLowerCase();
              if (q.isEmpty) return const Iterable<String>.empty();
              return cities.where((c) => c.toLowerCase().contains(q) && c.toLowerCase() != q);
            },
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextFormField(
              controller: controller,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.addressCity],
              validator: maxLength(80),
              onFieldSubmitted: (_) => onSubmitted(),
              decoration: const InputDecoration(labelText: 'City you live in (optional)'),
            ),
            optionsViewBuilder: (context, onSelected, options) => Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 220, maxWidth: MediaQuery.sizeOf(context).width - 32),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    children: [
                      for (final c in options) ListTile(dense: true, title: Text(c), onTap: () => onSelected(c)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_error != null) ...[const SizedBox(height: 16), FormAlert(_error!)],
          const SizedBox(height: 20),
          _FormButtons(label: 'Save profile', busy: _busy, dirty: _dirty, onSave: _save, onCancel: _cancel),
        ],
      ),
    );
  }
}

/* ---------- Renter profile ---------- */

const _presentationMax = 600;

class _RenterProfileForm extends ConsumerStatefulWidget {
  const _RenterProfileForm({required this.user});

  final User user;

  @override
  ConsumerState<_RenterProfileForm> createState() => _RenterProfileFormState();
}

class _RenterProfileFormState extends ConsumerState<_RenterProfileForm> {
  final _form = GlobalKey<FormState>();
  final _detail = TextEditingController();
  final _school = TextEditingController();
  final _budget = TextEditingController();
  final _occupants = TextEditingController();
  final _about = TextEditingController();
  late Occupation _occupation;
  DateTime? _moveIn;
  var _formKey = 0; // Bumped on Cancel so the dropdown shows the saved value again.
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fill(widget.user.renterProfile);
    for (final c in [_detail, _school, _budget, _occupants, _about]) {
      c.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  static DateTime? _day(DateTime? d) {
    if (d == null) return null;
    final local = d.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  void _fill(RenterProfile? p) {
    _occupation = p?.occupation ?? Occupation.student;
    _detail.text = p?.occupationDetail ?? '';
    _school.text = p?.schoolOrWorkplace ?? '';
    _budget.text = '${p?.budgetMonthly ?? 5000}';
    _occupants.text = '${p?.occupants ?? 1}';
    _moveIn = _day(p?.preferredMoveIn);
    _about.text = p?.presentation ?? '';
  }

  bool get _hasProfile => widget.user.renterProfile != null;

  bool get _dirty {
    final p = widget.user.renterProfile;
    return _occupation != (p?.occupation ?? Occupation.student) ||
        _detail.text != (p?.occupationDetail ?? '') ||
        _school.text != (p?.schoolOrWorkplace ?? '') ||
        _budget.text != '${p?.budgetMonthly ?? 5000}' ||
        _occupants.text != '${p?.occupants ?? 1}' ||
        _moveIn != _day(p?.preferredMoveIn) ||
        _about.text != (p?.presentation ?? '');
  }

  @override
  void dispose() {
    for (final c in [_detail, _school, _budget, _occupants, _about]) {
      c.dispose();
    }
    super.dispose();
  }

  void _cancel() {
    _fill(widget.user.renterProfile);
    setState(() {
      _formKey++;
      _error = null;
      _autovalidate = AutovalidateMode.disabled;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final created = !_hasProfile;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(servicesProvider)
          .users
          .updateRenterProfile(
            widget.user.id,
            RenterProfile(
              budgetMonthly: int.parse(_budget.text.trim()),
              occupation: _occupation,
              occupationDetail: _detail.text,
              schoolOrWorkplace: _school.text,
              preferredMoveIn: _moveIn,
              occupants: int.parse(_occupants.text.trim()),
              presentation: _about.text,
              // Set by StayNear after an ID check; the service keeps the stored value.
              certified: widget.user.renterProfile?.certified ?? false,
            ),
          );
      if (!mounted) return;
      ref.read(sessionProvider.notifier).userChanged(updated);
      _fill(updated.renterProfile);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${created ? 'Renter profile created' : 'Renter profile saved'}. Owners will see it with your next inquiry.',
          ),
        ),
      );
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your profile wasn’t saved. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final student = _occupation == Occupation.student;
    final certified = widget.user.renterProfile?.certified ?? false;

    return Form(
      key: _form,
      autovalidateMode: _autovalidate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: certified
                ? const StatusBadge('ID checked by StayNear', tone: BadgeTone.navy, icon: LucideIcons.badgeCheck)
                : const StatusBadge('ID not checked yet'),
          ),
          const SizedBox(height: 16),
          SelectField<Occupation>(
            key: ValueKey('occupation-$_formKey'),
            label: 'Occupation',
            value: _occupation,
            items: [for (final o in Occupation.values) (o, o.label)],
            onChanged: (o) => setState(() => _occupation = o),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _detail,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            validator: maxLength(80),
            decoration: InputDecoration(
              labelText: 'Details (optional)',
              helperText: _occupation.detailHint,
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _school,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: maxLength(100),
            decoration: InputDecoration(
              labelText: student ? 'School (optional)' : 'Workplace (optional)',
              hintText: student ? 'University of San Carlos' : 'Company or area, e.g. Cebu IT Park',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _budget,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  validator: validateBudget,
                  decoration: const InputDecoration(labelText: 'Monthly budget', prefixText: '₱ ', errorMaxLines: 2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _occupants,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: validateOccupants(),
                  decoration: const InputDecoration(labelText: 'People staying', errorMaxLines: 2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DateField(
            label: 'Preferred move-in',
            emptyLabel: 'Not set',
            value: _moveIn,
            onChanged: (d) => setState(() => _moveIn = d),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _about,
            minLines: 4,
            maxLines: 8,
            maxLength: _presentationMax,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            validator: maxLength(_presentationMax),
            decoration: const InputDecoration(
              labelText: 'About you (optional)',
              alignLabelWithHint: true,
              helperText: 'Your routine, who you’ll live with, and anything an owner should know.',
              helperMaxLines: 2,
            ),
          ),
          if (_error != null) ...[const SizedBox(height: 16), FormAlert(_error!)],
          const SizedBox(height: 20),
          _FormButtons(
            label: _hasProfile ? 'Save renter profile' : 'Create renter profile',
            busy: _busy,
            dirty: !_hasProfile || _dirty,
            onSave: _save,
            onCancel: _cancel,
          ),
          if (!_hasProfile)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Nothing is shared until you send an inquiry.',
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
            ),
        ],
      ),
    );
  }
}

/* ---------- Renting out a place ---------- */

(String, BadgeTone) _ownerStatus(VerificationStatus status) => switch (status) {
  VerificationStatus.unverified => ('Not verified', BadgeTone.neutral),
  VerificationStatus.pending => ('Under review', BadgeTone.warning),
  VerificationStatus.verified => ('Verified owner', BadgeTone.success),
  VerificationStatus.rejected => ('Not approved', BadgeTone.danger),
};

class _OwnerTools extends ConsumerStatefulWidget {
  const _OwnerTools({required this.user});

  final User user;

  @override
  ConsumerState<_OwnerTools> createState() => _OwnerToolsState();
}

class _OwnerToolsState extends ConsumerState<_OwnerTools> {
  var _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final updated = await ref.read(servicesProvider).users.enableOwner(widget.user.id);
      ref.read(sessionProvider.notifier)
        ..userChanged(updated)
        ..switchWorkspace(Workspace.owner);
      router.go(Routes.ownerHome);
      messenger.showSnackBar(
        const SnackBar(content: Text('Owner tools are on. Add your first property to start getting inquiries.')),
      );
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    } on Exception {
      messenger.showSnackBar(const SnackBar(content: Text('Owner tools weren’t turned on. Try again.')));
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Owner pages live in the owner workspace, so switch to it first. [page] opens
  /// over the owner Home tab, so back leads there.
  void _openOwner([String? page]) {
    final router = GoRouter.of(context);
    ref.read(sessionProvider.notifier).switchWorkspace(Workspace.owner);
    router.go(Routes.ownerHome);
    if (page != null) router.push(page);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final user = widget.user;
    final box = BoxDecoration(
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(AppRadius.sm),
    );

    if (!user.ownerEnabled) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: box,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.building, size: 28, color: AppColors.navy700),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Have a room or apartment to rent out? Owner tools add listings, rooms and inquiries to this same account.',
                    style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _enable,
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy800),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Turn on owner tools'),
            ),
          ],
        ),
      );
    }

    final (label, tone) = _ownerStatus(user.ownerVerificationStatus);
    final verified = user.ownerVerificationStatus == VerificationStatus.verified;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: box,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Owner verification:', style: text.bodyMedium!.copyWith(color: AppColors.inkSoft)),
              StatusBadge(label, tone: tone, icon: verified ? LucideIcons.badgeCheck : null),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: _openOwner,
                style: FilledButton.styleFrom(backgroundColor: AppColors.navy800),
                child: const Text('Owner dashboard'),
              ),
              if (!verified)
                OutlinedButton(
                  onPressed: () => _openOwner(Routes.ownerVerification),
                  child: const Text('Get verified'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/* ---------- Password ---------- */

class _PasswordForm extends ConsumerStatefulWidget {
  const _PasswordForm();

  @override
  ConsumerState<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends ConsumerState<_PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(servicesProvider).auth.changePassword(_current.text, _password.text);
      if (!mounted) return;
      _current.clear();
      _password.clear();
      _confirm.clear();
      setState(() => _autovalidate = AutovalidateMode.disabled);
      _form.currentState!.reset();
      messenger.showSnackBar(const SnackBar(content: Text('Password changed')));
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your password wasn’t changed. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Form(
        key: _form,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PasswordField(controller: _current, label: 'Current password', validator: validateCurrentPassword),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => context.push(Routes.forgotPassword), child: const Text('Forgot it?')),
            ),
            PasswordField(
              controller: _password,
              label: 'New password',
              newPassword: true,
              validator: validateNewPassword,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            PasswordRulesList(value: _password.text),
            const SizedBox(height: 16),
            PasswordField(
              controller: _confirm,
              label: 'Confirm new password',
              newPassword: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              validator: validateConfirmPassword(() => _password.text, emptyMessage: 'Type your new password again.'),
            ),
            if (_error != null) ...[const SizedBox(height: 16), FormAlert(_error!)],
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(backgroundColor: AppColors.navy800),
                child: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Change password'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The profile photo: tap to take or choose one, or remove it. Demo: the photo stays on
/// this phone. Ported from `AvatarPicker` in src/components/account/ProfileForm.tsx.
class _AvatarPicker extends ConsumerStatefulWidget {
  const _AvatarPicker({required this.user});

  final User user;

  @override
  ConsumerState<_AvatarPicker> createState() => _AvatarPickerState();
}

enum _PhotoAction { camera, gallery, remove }

class _AvatarPickerState extends ConsumerState<_AvatarPicker> {
  var _busy = false;

  Future<void> _choose() async {
    final hasPhoto = widget.user.avatarUrl != null;
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(_PhotoAction.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.images),
              title: const Text('Choose from your photos'),
              onTap: () => Navigator.of(context).pop(_PhotoAction.gallery),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(LucideIcons.trash2, color: AppColors.danger),
                title: const Text('Remove photo', style: TextStyle(color: AppColors.danger)),
                onTap: () => Navigator.of(context).pop(_PhotoAction.remove),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == _PhotoAction.remove) return _save('');
    try {
      final file = await ImagePicker().pickImage(
        source: action == _PhotoAction.camera ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 600,
        imageQuality: 85,
      );
      if (file != null && mounted) await _save(file.path);
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The camera or photos couldn’t be opened. Allow StayNear to use them and try again.'),
          ),
        );
      }
    }
  }

  /// An empty [avatarUrl] removes the photo.
  Future<void> _save(String avatarUrl) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final updated = await ref.read(servicesProvider).users.update(widget.user.id, avatarUrl: avatarUrl);
      ref.read(sessionProvider.notifier).userChanged(updated);
      messenger.showSnackBar(SnackBar(content: Text(avatarUrl.isEmpty ? 'Photo removed' : 'Photo updated')));
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception {
      messenger.showSnackBar(const SnackBar(content: Text('Your photo wasn’t saved. Try again.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = widget.user.avatarUrl != null;
    return Semantics(
      button: true,
      label: hasPhoto ? 'Change or remove your profile photo' : 'Add a profile photo',
      excludeSemantics: true,
      child: InkWell(
        onTap: _busy ? null : _choose,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: 64,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Avatar(name: widget.user.fullName, imageUrl: widget.user.avatarUrl, size: 64),
              if (_busy)
                const Positioned.fill(
                  child: Center(
                    child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.navy800,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(LucideIcons.camera, size: 13, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
