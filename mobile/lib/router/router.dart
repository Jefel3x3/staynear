import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../models/enums.dart';
import '../screens/account_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/explore_screen.dart';
import '../screens/list_your_property_screen.dart';
import '../screens/listing_editor_screen.dart';
import '../screens/map_screen.dart';
import '../screens/menu_screen.dart';
import '../screens/messages_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/owner_inquiries_screen.dart';
import '../screens/owner_overview_screen.dart';
import '../screens/owner_properties_screen.dart';
import '../screens/owner_rooms_screen.dart';
import '../screens/owner_verification_screen.dart';
import '../screens/password_reset_screens.dart';
import '../screens/placeholder_screen.dart';
import '../screens/property_screen.dart';
import '../screens/recent_screen.dart';
import '../screens/register_screen.dart';
import '../screens/renter_inquiries_screen.dart';
import '../screens/renter_profile_screen.dart';
import '../screens/saved_screen.dart';
import '../screens/sign_in_screen.dart';
import '../screens/verify_email_screen.dart';
import '../state/session.dart';
import '../widgets/app_shell.dart';
import 'routes.dart';

/// Renting tabs: Search, Saved, Messages, Menu (as on the website's phone bar).
const _renterTabs = [
  TabItem(label: 'Search', icon: LucideIcons300.search, activeIcon: LucideIcons.search),
  TabItem(label: 'Saved', icon: LucideIcons300.heart, activeIcon: LucideIcons.heart),
  TabItem(
    label: 'Messages',
    icon: LucideIcons300.messageSquare,
    activeIcon: LucideIcons.messageSquare,
    isMessages: true,
  ),
  TabItem(label: 'Menu', icon: LucideIcons300.menu, activeIcon: LucideIcons.menu),
];

/// Owner tabs: Home, Inquiries, Messages, Menu.
const _ownerTabs = [
  TabItem(label: 'Home', icon: LucideIcons300.house, activeIcon: LucideIcons.house),
  TabItem(label: 'Inquiries', icon: LucideIcons300.userCheck, activeIcon: LucideIcons.userCheck),
  TabItem(
    label: 'Messages',
    icon: LucideIcons300.messageSquare,
    activeIcon: LucideIcons.messageSquare,
    isMessages: true,
  ),
  TabItem(label: 'Menu', icon: LucideIcons300.menu, activeIcon: LucideIcons.menu),
];

GoRoute _soon(String path, String title, IconData icon, int phase, String description) => GoRoute(
  path: path,
  builder: (context, state) => PlaceholderScreen(title: title, icon: icon, phase: phase, description: description),
);

/// A full-screen page for signed-in people; [screen] shows the sign-in prompt to guests.
GoRoute _signedIn(String path, Widget Function() screen) => GoRoute(path: path, builder: (context, state) => screen());

StatefulShellBranch _branch(String path, Widget Function() screen) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      pageBuilder: (context, state) => NoTransitionPage(child: screen()),
    ),
  ],
);

final routerProvider = Provider<GoRouter>((ref) {
  // The router doesn't refresh itself when the session changes. A refresh re-checks
  // every page in the stack, and the workspace redirect below would then flatten it
  // (e.g. signing up as an owner while the renting Menu tab sits underneath), leaving
  // nothing to go back to. Sign-in, sign-up, sign-out and the workspace switch each
  // navigate on their own instead. The one case left is a remembered owner session:
  // the app opens on Search while it loads, so move to the owner tabs once it does.
  late final GoRouter router;
  ref.listen(sessionProvider, (previous, next) {
    if (previous?.status == SessionStatus.loading && next.isSignedIn && next.workspace == Workspace.owner) {
      router.go(Routes.ownerHome);
    }
  });

  return router = GoRouter(
    initialLocation: Routes.explore,
    // Checked on every navigation.
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final path = state.uri.path;
      final owner = session.isSignedIn && session.workspace == Workspace.owner;
      // Each workspace has its own tabs; send people to theirs.
      if (!owner && Routes.isOwnerPath(path)) return Routes.explore;
      if (owner && Routes.renterTabs.contains(path)) return Routes.ownerHome;
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, tabs: _renterTabs),
        branches: [
          _branch(Routes.explore, () => const ExploreScreen()),
          _branch(
            Routes.saved,
            () => const SignInGate(
              title: 'Saved',
              heading: 'Sign in to see your saved places',
              icon: LucideIcons.heart,
              reason: 'Keep the places you like in one list, on any device.',
              child: SavedScreen(),
            ),
          ),
          _branch(
            Routes.messages,
            () => const SignInGate(
              title: 'Messages',
              heading: 'Sign in to see your messages',
              icon: LucideIcons.messageSquare,
              reason: 'Chat with owners about the places you’re interested in.',
              child: MessagesScreen(),
            ),
          ),
          _branch(Routes.menu, () => const MenuScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, tabs: _ownerTabs),
        branches: [
          _branch(Routes.ownerHome, () => const OwnerOverviewScreen()),
          _branch(Routes.ownerInquiries, () => const OwnerInquiriesScreen()),
          _branch(Routes.ownerMessages, () => const MessagesScreen()),
          _branch(Routes.ownerMenu, () => const MenuScreen()),
        ],
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => SignInScreen(returnTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: Routes.register,
        builder: (context, state) => RegisterScreen(returnTo: state.uri.queryParameters['from']),
      ),
      GoRoute(path: Routes.forgotPassword, builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(
        path: Routes.resetPassword,
        builder: (context, state) => ResetPasswordScreen(code: state.uri.queryParameters['code']?.trim() ?? ''),
      ),
      GoRoute(
        path: Routes.verifyEmail,
        builder: (context, state) =>
            VerifyEmailScreen(code: state.uri.queryParameters['code'], returnTo: state.uri.queryParameters['from']),
      ),
      GoRoute(path: Routes.map, builder: (context, state) => const MapScreen()),
      GoRoute(
        path: '/properties/:id',
        builder: (context, state) =>
            PropertyScreen(id: state.pathParameters['id']!, openInquiry: state.uri.queryParameters['inquire'] == '1'),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => SignInGate(
          title: 'Chat',
          heading: 'Sign in to see this conversation',
          icon: LucideIcons.messageSquare,
          reason: 'Chat with owners about the places you’re interested in.',
          child: ChatScreen(conversationId: state.pathParameters['id']!),
        ),
      ),
      _signedIn(
        Routes.notifications,
        () => const SignInGate(
          title: 'Notifications',
          heading: 'Sign in to see your notifications',
          icon: LucideIcons.bell,
          reason: 'Replies, inquiry updates and news about your listings.',
          child: NotificationsScreen(),
        ),
      ),
      _signedIn(
        Routes.account,
        () => const SignInGate(
          title: 'Profile & settings',
          heading: 'Sign in to see your profile',
          icon: LucideIcons.userRound,
          reason: 'Your details, renter profile and password live here.',
          child: AccountScreen(),
        ),
      ),
      _signedIn(
        Routes.recent,
        () => const SignInGate(
          title: 'Recently viewed',
          heading: 'Sign in to see your history',
          icon: LucideIcons.history,
          reason: 'Places you open while signed in show up here.',
          child: RecentScreen(),
        ),
      ),
      _signedIn(
        Routes.renterInquiries,
        () => const SignInGate(
          title: 'My inquiries',
          heading: 'Sign in to see your inquiries',
          icon: LucideIcons.send,
          reason: 'See where each place you asked about stands.',
          child: RenterInquiriesScreen(),
        ),
      ),
      // Owner pages: the workspace redirect keeps renters and guests out.
      GoRoute(path: Routes.ownerProperties, builder: (context, state) => const OwnerPropertiesScreen()),
      GoRoute(path: Routes.ownerNewProperty, builder: (context, state) => const ListingEditorScreen()),
      GoRoute(
        path: '/owner/properties/:id/edit',
        builder: (context, state) => ListingEditorScreen(id: state.pathParameters['id']),
      ),
      GoRoute(path: Routes.ownerRooms, builder: (context, state) => const OwnerRoomsScreen()),
      GoRoute(path: Routes.ownerVerification, builder: (context, state) => const OwnerVerificationScreen()),
      GoRoute(
        path: '/renters/:id',
        builder: (context, state) => SignInGate(
          title: 'Renter profile',
          heading: 'Sign in to see this profile',
          icon: LucideIcons.userRound,
          reason: 'Owners see renter profiles when they get an inquiry.',
          child: RenterProfileScreen(renterId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(path: Routes.listYourProperty, builder: (context, state) => const ListYourPropertyScreen()),
      _soon(Routes.about, 'About', LucideIcons.info, 7, 'What StayNear is and who it’s for.'),
      _soon(Routes.faq, 'Questions & answers', LucideIcons.circleHelp, 7, 'Answers for renters and owners.'),
      _soon(Routes.contact, 'Contact us', LucideIcons.mail, 7, 'Send the StayNear team a message.'),
    ],
  );
});
