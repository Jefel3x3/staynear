import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../theme/colors.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

/// Step 1: ask for a link to choose a new password.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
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
    final email = _email.text.trim();
    try {
      await ref.read(servicesProvider).auth.sendPasswordReset(email);
      if (mounted) setState(() => _sentTo = email);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'We couldn’t send the link. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// [passwordChanged] tells the sign-in form to clear the old password and error.
  void _backToSignIn({bool passwordChanged = false}) =>
      context.canPop() ? context.pop(passwordChanged) : context.pushReplacement(Routes.signIn);

  /// Opens the reset page from the demo inbox. When the password is saved there and the
  /// person taps Sign in, this page closes too, so they land on the sign-in form.
  Future<void> _openLink(String link) async {
    final done = await context.push<bool>(link);
    if (done == true && mounted) _backToSignIn(passwordChanged: true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final footer = AuthFooter(action: 'Back to sign in', onPressed: _backToSignIn);
    final sentTo = _sentTo;

    if (sentTo != null) {
      return AuthScaffold(
        icon: LucideIcons300.mailCheck,
        title: 'Check your email',
        footer: footer,
        children: [
          Semantics(
            liveRegion: true,
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'If an account uses '),
                  TextSpan(
                    text: sentTo,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                  const TextSpan(text: ', we sent it a link to choose a new password. The link works for 30 minutes.'),
                ],
              ),
              style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
            ),
          ),
          const SizedBox(height: 16),
          DemoInbox(email: sentTo, kind: EmailLinkKind.reset, onOpen: _openLink),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () => setState(() => _sentTo = null),
              child: const Text('Use a different email'),
            ),
          ),
        ],
      );
    }

    return AuthScaffold(
      title: 'Forgot your password?',
      description: 'Enter the email you signed up with and we’ll send you a link to choose a new one.',
      footer: footer,
      children: [
        Form(
          key: _form,
          autovalidateMode: _autovalidate,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                autofocus: true,
                textInputAction: TextInputAction.send,
                onFieldSubmitted: (_) => _submit(),
                validator: validateEmail,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[FormAlert(_error!), const SizedBox(height: 16)],
              SubmitButton(label: 'Send reset link', busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ],
    );
  }
}

/// Step 2, opened from the email link: choose the new password.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.code});

  /// The one-time code from the link. Empty if the link was cut short.
  final String code;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  var _done = false;
  String? _error;

  @override
  void dispose() {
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
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(servicesProvider).auth.resetPassword(widget.code, _password.text);
      if (mounted) setState(() => _done = true);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your password wasn’t changed. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Back to the forgot-password page if it opened this one, or else to a fresh one.
  void _requestNew() => context.canPop() ? context.pop() : context.pushReplacement(Routes.forgotPassword);

  /// Tells the forgot-password page underneath to close as well (see its _openLink).
  void _signIn() => context.canPop() ? context.pop(true) : context.pushReplacement(Routes.signIn);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final requestNew = AuthFooter(action: 'Ask for a new link', onPressed: _requestNew);

    if (widget.code.isEmpty) {
      return AuthScaffold(
        icon: LucideIcons300.link,
        iconColor: AppColors.muted,
        title: 'This link is incomplete',
        footer: requestNew,
        children: [
          Text(
            'Open the link from your email again, or ask for a new one. Links work for 30 minutes.',
            style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
          ),
        ],
      );
    }

    if (_done) {
      return AuthScaffold(
        icon: LucideIcons300.circleCheck,
        iconColor: AppColors.success,
        title: 'Password updated',
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              'You can now sign in with your new password.',
              style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
            ),
          ),
          const SizedBox(height: 20),
          SubmitButton(label: 'Sign in', busy: false, onPressed: _signIn),
        ],
      );
    }

    return AuthScaffold(
      title: 'Choose a new password',
      footer: requestNew,
      children: [
        Form(
          key: _form,
          autovalidateMode: _autovalidate,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PasswordField(
                  controller: _password,
                  label: 'New password',
                  newPassword: true,
                  autofocus: true,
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
                  validator: validateConfirmPassword(
                    () => _password.text,
                    emptyMessage: 'Type your new password again.',
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[FormAlert(_error!), const SizedBox(height: 16)],
                SubmitButton(label: 'Save new password', busy: _busy, onPressed: _submit),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
