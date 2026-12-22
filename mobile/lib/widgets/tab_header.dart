import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../router/routes.dart';
import '../state/messages.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import 'logo.dart';

/// The top bar of each tab's first screen: the logo or a title, then the notification
/// bell for signed-in people or a sign-in link for guests, as on the website.
class TabHeader extends ConsumerWidget implements PreferredSizeWidget {
  const TabHeader({super.key, this.title, this.showSignIn = true, this.actions = const []});

  /// Null shows the StayNear logo.
  final String? title;

  /// Off on screens whose content already offers signing in.
  final bool showSignIn;

  /// Extra buttons before the bell, e.g. the list or cards switch on Search.
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final unread = session.isSignedIn ? ref.watch(unreadNotificationCountProvider) : 0;
    return AppBar(
      automaticallyImplyLeading: false,
      title: title == null ? const Logo() : Text(title!, style: Theme.of(context).textTheme.headlineSmall),
      shape: const Border(bottom: BorderSide(color: AppColors.line)),
      actions: [
        ...actions,
        if (session.isSignedIn)
          IconButton(
            tooltip: unread > 0 ? 'Notifications, $unread unread' : 'Notifications',
            icon: Badge(
              isLabelVisible: unread > 0,
              smallSize: 9,
              backgroundColor: AppColors.coral600,
              child: const Icon(LucideIcons300.bell),
            ),
            onPressed: () => context.push(Routes.notifications),
          )
        else if (session.status == SessionStatus.guest && showSignIn)
          TextButton.icon(
            onPressed: () => context.push(Routes.signIn),
            icon: const Icon(LucideIcons300.logIn, size: 18),
            label: const Text('Sign in'),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}
