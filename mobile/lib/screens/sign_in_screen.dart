import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../widgets/logo.dart';

/// PHASE 1 VERSION: only the demo accounts, so the renting and owner tabs can be tried.
/// Phase 3 adds email sign-in, sign-up and password reset above this block.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.returnTo});

  /// Where the person was when they were asked to sign in, e.g. a listing they tried
  /// to save. They go back there afterwards.
  final String? returnTo;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  String? _busy;
  String? _error;

  static const _accounts = [
    (role: 'renter', label: 'Renter', who: 'Andrea'),
    (role: 'owner', label: 'Owner', who: 'Ramon'),
  ];

  Future<void> _use(String role) async {
    final db = ref.read(servicesProvider);
    setState(() {
      _busy = role;
      _error = null;
    });
    try {
      final demo = await db.auth.listDemoAccounts();
      final user = demo.firstWhere((u) => role == 'owner' ? u.ownerEnabled : !u.ownerEnabled);
      await ref.read(sessionProvider.notifier).signInAsDemo(user.id);
      // The router refreshes for the new session on the next frame; navigating before
      // that would be undone by the refresh.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final session = ref.read(sessionProvider);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Welcome back, ${session.user!.firstName}')));
      final back = widget.returnTo;
      if (back != null && back.startsWith('/') && context.canPop()) {
        context.pop();
      } else if (back != null && back.startsWith('/')) {
        context.go(back);
      } else {
        context.go(session.workspace == Workspace.owner ? Routes.ownerHome : Routes.explore);
      }
    } on ServiceException catch (e) {
      setState(() {
        _error = e.message;
        _busy = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            const Align(alignment: Alignment.centerLeft, child: Logo()),
            const SizedBox(height: 24),
            Text('Sign in', style: text.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Save places, send inquiries and message owners.',
              style: text.bodyMedium!.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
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
                  Text(
                    'Sample data only. Nothing you do here is saved after you close the app.',
                    style: text.bodySmall!.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (i, a) in _accounts.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busy == null ? () => _use(a.role) : null,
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
            if (_error != null) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: text.bodyMedium!.copyWith(color: AppColors.danger)),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Signing in with your email, signing up and resetting a password come in phase 3.',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
