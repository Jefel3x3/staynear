import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import '../widgets/common.dart';
import '../widgets/tab_header.dart';

/// The fourth tab: account, the renting/owner switch, and links that don't fit in the
/// bar. Same sections as the website's phone menu.
class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final user = session.user;
    final owner = session.workspace == Workspace.owner;

    return Scaffold(
      appBar: TabHeader(title: 'Menu', showSignIn: user != null),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (user != null) const _AccountHeader() else if (session.status == SessionStatus.guest) const _GuestHeader(),
          if (user != null)
            _Section(
              title: owner ? 'My properties' : 'My renting',
              children: owner
                  ? const [
                      _Link('My properties', LucideIcons300.building, Routes.ownerProperties),
                      _Link('Add property', LucideIcons300.plus, Routes.ownerNewProperty),
                      _Link('Rooms', LucideIcons300.bedDouble, Routes.ownerRooms),
                      _Link('Verification', LucideIcons300.shieldCheck, Routes.ownerVerification),
                      _Link('Notifications', LucideIcons300.bell, Routes.notifications),
                      _Link('Profile & settings', LucideIcons300.settings, Routes.account),
                    ]
                  : const [
                      _Link('Inquiries', LucideIcons300.send, Routes.renterInquiries),
                      _Link('Recently viewed', LucideIcons300.history, Routes.recent),
                      _Link('Notifications', LucideIcons300.bell, Routes.notifications),
                      _Link('Profile & settings', LucideIcons300.settings, Routes.account),
                    ],
            ),
          _Section(
            title: 'Browse',
            children: [
              const _Link('Map view', LucideIcons300.map, Routes.map),
              if (user == null || !user.ownerEnabled)
                const _Link('List your property', LucideIcons300.plus, Routes.listYourProperty),
            ],
          ),
          const _Section(
            title: 'StayNear',
            children: [
              _Link('About', LucideIcons300.info, Routes.about),
              _Link('Questions & answers', LucideIcons300.circleHelp, Routes.faq),
              _Link('Contact us', LucideIcons300.mail, Routes.contact),
            ],
          ),
          if (user != null) ...[
            const Divider(indent: 16, endIndent: 16),
            const SizedBox(height: 8),
            _MenuTile(label: 'Sign out', icon: LucideIcons300.logOut, onTap: () => _signOut(context, ref)),
          ],
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    await ref.read(sessionProvider.notifier).signOut();
    router.go(Routes.explore);
    messenger.showSnackBar(const SnackBar(content: Text('You’re signed out.')));
  }
}

class _GuestHeader extends StatelessWidget {
  const _GuestHeader();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _HeaderBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Find a place. Feel at home.', style: text.titleMedium),
          const SizedBox(height: 4),
          Text('Sign in to save places and message owners.', style: text.bodyMedium!.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: () => context.push(Routes.signIn), child: const Text('Sign in')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(onPressed: () => context.push(Routes.register), child: const Text('Sign up')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountHeader extends ConsumerWidget {
  const _AccountHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final user = session.user!;
    final text = Theme.of(context).textTheme;

    return _HeaderBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Avatar(name: user.fullName, imageUrl: user.avatarUrl, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName, style: text.titleMedium, overflow: TextOverflow.ellipsis),
                    Text(
                      user.email,
                      style: text.bodyMedium!.copyWith(color: AppColors.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!user.emailVerified) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                // Comes back to this menu afterwards.
                onPressed: () => context.push(
                  Uri(
                    path: Routes.verifyEmail,
                    queryParameters: {'from': GoRouterState.of(context).uri.path},
                  ).toString(),
                ),
                icon: const Icon(LucideIcons300.mailWarning, size: 18),
                label: const Text('Verify your email'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
              ),
            ),
          ],
          if (session.canOwn) ...[
            const SizedBox(height: 16),
            _WorkspaceSwitch(
              value: session.workspace,
              onChanged: (workspace) {
                HapticFeedback.selectionClick();
                ref.read(sessionProvider.notifier).switchWorkspace(workspace);
                context.go(workspace == Workspace.owner ? Routes.ownerHome : Routes.explore);
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Renting | Owner, the website's segmented switch.
class _WorkspaceSwitch extends StatelessWidget {
  const _WorkspaceSwitch({required this.value, required this.onChanged});

  final Workspace value;
  final ValueChanged<Workspace> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Switch between renting and owning',
      container: true,
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          children: [
            for (final w in Workspace.values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: w == value,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: w == value ? null : () => onChanged(w),
                    child: AnimatedContainer(
                      duration: AppMotion.medium,
                      curve: AppMotion.smooth,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: w == value ? AppColors.navy800 : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.medium,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: w == value ? Colors.white : AppColors.ink,
                        ),
                        child: Text(w.label),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderBox extends StatelessWidget {
  const _HeaderBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: child,
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(title, padding: const EdgeInsets.fromLTRB(16, 0, 16, 4)),
        ...children,
      ],
    ),
  );
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.icon, this.route);

  final String label;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) =>
      _MenuTile(label: label, icon: icon, onTap: () => context.push(route), trailing: true);
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.label, required this.icon, required this.onTap, this.trailing = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: 20, color: AppColors.muted),
      title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      trailing: trailing ? const Icon(LucideIcons300.chevronRight, size: 18, color: AppColors.lineStrong) : null,
      minLeadingWidth: 20,
      horizontalTitleGap: 14,
      minVerticalPadding: 0,
      minTileHeight: 52,
      onTap: onTap,
    );
  }
}
