import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common.dart';

/// With a [code], the page the email link opens: confirm with one tap. Without one,
/// "check your inbox", shown right after sign-up.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key, this.code, this.returnTo});

  final String? code;

  /// Where to continue to afterwards; see SignInScreen.returnTo.
  final String? returnTo;

  @override
  Widget build(BuildContext context) {
    final code = this.code?.trim() ?? '';
    final next = safeReturnTo(returnTo);
    return code.isEmpty ? _CheckInbox(returnTo: next) : _ConfirmCode(code: code, returnTo: next);
  }
}

class _ConfirmCode extends ConsumerStatefulWidget {
  const _ConfirmCode({required this.code, required this.returnTo});

  final String code;
  final String? returnTo;

  @override
  ConsumerState<_ConfirmCode> createState() => _ConfirmCodeState();
}

class _ConfirmCodeState extends ConsumerState<_ConfirmCode> {
  var _busy = false;
  var _done = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final verified = await ref.read(servicesProvider).auth.confirmEmailVerification(widget.code);
      ref.read(sessionProvider.notifier).userChanged(verified);
      if (mounted) setState(() => _done = true);
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'We couldn’t confirm your email. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continue() => leaveAuth(context, ref, widget.returnTo);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final signedIn = ref.watch(sessionProvider.select((s) => s.isSignedIn));

    if (_done) {
      return AuthScaffold(
        icon: LucideIcons300.circleCheck,
        iconColor: AppColors.success,
        title: 'Email verified',
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              'Thanks. Owners will see that your email is confirmed.',
              style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
            ),
          ),
          const SizedBox(height: 20),
          signedIn
              ? SubmitButton(label: 'Continue', busy: false, onPressed: _continue)
              : SubmitButton(
                  label: 'Sign in',
                  busy: false,
                  onPressed: () => context.pushReplacement(withReturnTo(Routes.signIn, widget.returnTo)),
                ),
        ],
      );
    }

    return AuthScaffold(
      title: 'Confirm your email',
      description: 'One tap and you’re done.',
      children: [
        if (_error != null) ...[
          FormAlert(
            _error!,
            action: signedIn
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: TextButton(
                      onPressed: () => context.pushReplacement(withReturnTo(Routes.verifyEmail, widget.returnTo)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Send a new link'),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 16),
        ],
        SubmitButton(label: 'Confirm my email', busy: _busy, onPressed: _confirm),
      ],
    );
  }
}

class _CheckInbox extends ConsumerStatefulWidget {
  const _CheckInbox({required this.returnTo});

  final String? returnTo;

  @override
  ConsumerState<_CheckInbox> createState() => _CheckInboxState();
}

class _CheckInboxState extends ConsumerState<_CheckInbox> {
  static const _resendWait = 30;

  var _sends = 0;
  var _wait = 0;
  var _sending = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(servicesProvider).auth.sendEmailVerification();
      if (!mounted) return;
      setState(() {
        _sends++;
        _wait = _resendWait;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() => _wait--);
        if (_wait <= 0) t.cancel();
      });
      messenger.showSnackBar(const SnackBar(content: Text('We sent a new link')));
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception {
      messenger.showSnackBar(const SnackBar(content: Text('We couldn’t send the link. Try again.')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _continue() => leaveAuth(context, ref, widget.returnTo);

  /// The confirm page takes this one's place and continues from there, so the person
  /// doesn't come back to a page asking them to check their inbox.
  void _openLink(String link) => context.pushReplacement(withReturnTo(link, widget.returnTo));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final session = ref.watch(sessionProvider);
    final user = session.user;

    if (session.status == SessionStatus.loading) return const Scaffold(body: LoadingState());
    if (user == null) {
      return AuthScaffold(
        icon: LucideIcons300.mail,
        title: 'Sign in to verify your email',
        description: 'Then we can send you a new link.',
        children: [
          SubmitButton(
            label: 'Sign in',
            busy: false,
            // Signing in comes back here.
            onPressed: () => context.push(withReturnTo(Routes.signIn, Routes.verifyEmail)),
          ),
        ],
      );
    }

    if (user.emailVerified) {
      return AuthScaffold(
        icon: LucideIcons300.circleCheck,
        iconColor: AppColors.success,
        title: 'Your email is verified',
        children: [
          Text('${user.email} is confirmed.', style: text.bodyMedium!.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 20),
          SubmitButton(label: 'Continue', busy: false, onPressed: _continue),
        ],
      );
    }

    return AuthScaffold(
      icon: LucideIcons300.mailCheck,
      title: 'Check your inbox',
      footer: AuthFooter(action: 'Skip for now', onPressed: _continue),
      children: [
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'We sent a link to '),
              TextSpan(
                text: user.email,
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
              ),
              const TextSpan(
                text: '. Open it to confirm your email. Owners reply sooner to renters with a confirmed email.',
              ),
            ],
          ),
          style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 16),
        DemoInbox(email: user.email, kind: EmailLinkKind.verify, refreshKey: _sends, onOpen: _openLink),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: _sending || _wait > 0 ? null : _resend,
            child: _sending
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_wait > 0 ? 'Send again in ${_wait}s' : 'Send the link again'),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(LucideIcons.mailWarning, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Text('Check your spam folder too.', style: text.bodySmall!.copyWith(color: AppColors.muted)),
          ],
        ),
      ],
    );
  }
}
