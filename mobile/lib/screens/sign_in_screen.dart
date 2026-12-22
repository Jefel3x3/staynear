import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

/// Email and password sign-in, with the demo accounts under it.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.returnTo});

  /// Where the person was when they were asked to sign in, e.g. a listing they tried
  /// to save. They go back there afterwards.
  final String? returnTo;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;

  /// 'form', or the demo role being signed in, while a request is out.
  String? _busy;
  String? _error;

  static const _accounts = [
    (role: 'renter', label: 'Renter', who: 'Andrea'),
    (role: 'owner', label: 'Owner', who: 'Ramon'),
  ];

  /// DEMO: every sample account uses this password.
  static const _demoPassword = 'staynear-demo';

  String? get _returnTo => safeReturnTo(widget.returnTo);

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(String busy, Future<void> Function() signIn) async {
    setState(() {
      _busy = busy;
      _error = null;
    });
    try {
      await signIn();
      if (!mounted) return;
      final user = ref.read(sessionProvider).user!;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Welcome back, ${user.firstName}')));
      leaveAuth(context, ref, _returnTo);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Sign-in failed. Try again.');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _submit() {
    if (_busy != null) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    TextInput.finishAutofillContext();
    _run('form', () => ref.read(sessionProvider.notifier).signIn(_email.text.trim(), _password.text));
  }

  Future<void> _forgotPassword() async {
    final changed = await context.push<bool>(Routes.forgotPassword);
    if (changed != true || !mounted) return;
    _password.clear();
    setState(() => _error = null);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Password updated. Sign in with your new one.')));
  }

  void _useDemo(String role) => _run(role, () async {
    final demo = await ref.read(servicesProvider).auth.listDemoAccounts();
    final user = demo.firstWhere((u) => role == 'owner' ? u.ownerEnabled : !u.ownerEnabled);
    await ref.read(sessionProvider.notifier).signInAsDemo(user.id);
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AuthScaffold(
      showLogo: true,
      title: 'Sign in',
      description: _returnTo != null ? 'Sign in to continue where you left off.' : 'Welcome back to StayNear.',
      footer: AuthFooter(
        question: 'New to StayNear?',
        action: 'Create an account',
        onPressed: () => context.pushReplacement(withReturnTo(Routes.register, _returnTo)),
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
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  label: 'Password',
                  validator: validateSignInPassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: _forgotPassword, child: const Text('Forgot password?')),
                ),
                const SizedBox(height: 4),
                if (_error != null) ...[FormAlert(_error!), const SizedBox(height: 16)],
                SubmitButton(label: 'Sign in', busy: _busy == 'form', onPressed: _busy == null ? _submit : null),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.lavender.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.lavenderStrong),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(LucideIcons.flaskConical, size: 16, color: AppColors.navy900),
                  const SizedBox(width: 8),
                  Text('Try a demo account', style: text.titleSmall!.copyWith(color: AppColors.navy900)),
                ],
              ),
              const SizedBox(height: 4),
              Text.rich(
                const TextSpan(
                  children: [
                    TextSpan(text: 'Or sign in with any sample email and the password '),
                    TextSpan(
                      text: _demoPassword,
                      style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
                    ),
                    TextSpan(text: '. Nothing you do is kept after you close the app.'),
                  ],
                ),
                style: text.bodySmall!.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final (i, a) in _accounts.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy == null ? () => _useDemo(a.role) : null,
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                        child: _busy == a.role
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(a.label),
                                  Text(a.who, style: text.bodySmall!.copyWith(fontSize: 11)),
                                ],
                              ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
