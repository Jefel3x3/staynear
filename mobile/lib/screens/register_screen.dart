import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../services/contracts.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

/// Sign-up: name, email and password, and optionally the owner tools.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.returnTo});

  /// Where the person was before the sign-in pages; they go back there afterwards.
  final String? returnTo;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;
  var _listProperty = false;
  var _busy = false;
  String? _error;

  String? get _returnTo => safeReturnTo(widget.returnTo);

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    TextInput.finishAutofillContext();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ownerOk = await ref
          .read(sessionProvider.notifier)
          .register(
            fullName: _name.text,
            email: _email.text.trim(),
            password: _password.text,
            listProperty: _listProperty,
          );
      if (!mounted) return;
      if (!ownerOk) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your account is ready, but the owner tools didn’t turn on. Try again from the menu.'),
          ),
        );
      }
      // Next: confirm the email. That page then continues to where they were going.
      context.pushReplacement(withReturnTo(Routes.verifyEmail, _returnTo));
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your account wasn’t created. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AuthScaffold(
      showLogo: true,
      title: 'Create your account',
      description: 'Save places, send inquiries and message owners.',
      footer: AuthFooter(
        question: 'Already have an account?',
        action: 'Sign in',
        onPressed: () => context.pushReplacement(withReturnTo(Routes.signIn, _returnTo)),
      ),
      children: [
        Form(
          key: _form,
          autovalidateMode: _autovalidate,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  validator: validateFullName,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                  decoration: const InputDecoration(labelText: 'Email', helperText: 'We’ll send a link to confirm it.'),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  label: 'Password',
                  newPassword: true,
                  validator: validateNewPassword,
                  // Redraws the checklist as they type.
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                PasswordRulesList(value: _password.text),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _confirm,
                  label: 'Confirm password',
                  newPassword: true,
                  validator: validateConfirmPassword(() => _password.text, emptyMessage: 'Type your password again.'),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 16),
                Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    side: const BorderSide(color: AppColors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: CheckboxListTile(
                    value: _listProperty,
                    onChanged: (v) => setState(() => _listProperty = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    horizontalTitleGap: 4,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    title: Text('I also want to list a property', style: text.titleSmall),
                    subtitle: Text(
                      'Adds owner tools to this account. You can do this later too.',
                      style: text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[FormAlert(_error!), const SizedBox(height: 16)],
                SubmitButton(label: 'Create account', busy: _busy, onPressed: _submit),
                const SizedBox(height: 12),
                Text(
                  'Demo: this account only lasts until you close the app.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall!.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
