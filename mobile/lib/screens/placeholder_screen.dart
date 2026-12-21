import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../router/routes.dart';
import '../state/session.dart';
import '../widgets/common.dart';
import '../widgets/tab_header.dart';

/// Stands in for a screen a later build phase adds, so navigation can be tried end to
/// end now. Each one says which phase replaces it.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.phase,
    required this.description,
    this.isTabRoot = false,
    this.showLogo = false,
  });

  final String title;
  final IconData icon;
  final int phase;
  final String description;

  /// Tab roots get the tab header (logo or title, bell); other screens a back button.
  final bool isTabRoot;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: isTabRoot ? TabHeader(title: showLogo ? null : title) : AppBar(title: Text(title)),
      body: Center(
        child: SingleChildScrollView(
          child: EmptyState(icon: icon, title: '$title comes in phase $phase', description: description),
        ),
      ),
    );
  }
}

/// Shown on tabs that need an account, such as Saved and Messages, when nobody is
/// signed in.
class SignInGate extends ConsumerWidget {
  const SignInGate({
    super.key,
    required this.title,
    required this.heading,
    required this.icon,
    required this.reason,
    required this.child,
  });

  final String title;

  /// "Sign in to see your saved places"
  final String heading;
  final IconData icon;

  /// "Keep the places you like in one list, on any device."
  final String reason;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(sessionProvider.select((s) => s.status));
    if (status == SessionStatus.signedIn) return child;
    return Scaffold(
      // The page's own button is the sign-in action, so the header doesn't repeat it.
      appBar: TabHeader(title: title, showSignIn: false),
      body: status == SessionStatus.loading
          ? const LoadingState()
          : Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: icon,
                  title: heading,
                  description: reason,
                  action: FilledButton.icon(
                    onPressed: () => context.push(Routes.signIn),
                    icon: const Icon(LucideIcons.logIn, size: 18),
                    label: const Text('Sign in'),
                  ),
                ),
              ),
            ),
    );
  }
}
