import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../widgets/auth_widgets.dart' show withReturnTo;

/// From the website's About page, "For owners".
const _points = [
  (
    LucideIcons.house,
    'One place for every room',
    'Set prices, capacity and status per room, so renters only see what’s free.',
  ),
  (
    LucideIcons.messageSquareText,
    'Inquiries with context',
    'Each inquiry comes with the renter’s occupation, school or workplace and budget.',
  ),
  (LucideIcons.shieldCheck, 'Reviewed listings', 'Every listing is checked by our team before it goes live.'),
];

/// For guests and renters: what owner tools do, and the way in.
class ListYourPropertyScreen extends ConsumerStatefulWidget {
  const ListYourPropertyScreen({super.key});

  @override
  ConsumerState<ListYourPropertyScreen> createState() => _ListYourPropertyScreenState();
}

class _ListYourPropertyScreenState extends ConsumerState<ListYourPropertyScreen> {
  bool _busy = false;

  /// Owner pages live in the owner workspace; the editor opens over its Home tab.
  void _openEditor() {
    final router = GoRouter.of(context);
    ref.read(sessionProvider.notifier).switchWorkspace(Workspace.owner);
    router.go(Routes.ownerHome);
    router.push(Routes.ownerNewProperty);
  }

  Future<void> _enable(String userId) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final updated = await ref.read(servicesProvider).users.enableOwner(userId);
      if (!mounted) return;
      ref.read(sessionProvider.notifier).userChanged(updated);
      _openEditor();
      messenger.showSnackBar(
        const SnackBar(
          persist: false,
          content: Text('Owner tools are on. Start with the basics; you can save a draft.'),
        ),
      );
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    } on Exception {
      messenger.showSnackBar(const SnackBar(content: Text('Owner tools weren’t turned on. Try again.')));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final user = ref.watch(sessionProvider.select((s) => s.user));

    final Widget actions;
    if (user == null) {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: () => context.push(withReturnTo(Routes.register, Routes.listYourProperty)),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: const Text('Create a free account'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.push(withReturnTo(Routes.signIn, Routes.listYourProperty)),
            child: const Text('I already have an account'),
          ),
        ],
      );
    } else if (!user.ownerEnabled) {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: _busy ? null : () => _enable(user.id),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: _busy
                ? Semantics(
                    label: 'Turning on owner tools',
                    child: const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
                  )
                : const Text('Turn on owner tools'),
          ),
          const SizedBox(height: 10),
          Text(
            'Owner tools are added to this account. You can switch back to renting from the menu any time.',
            textAlign: TextAlign.center,
            style: text.bodySmall!.copyWith(color: AppColors.muted),
          ),
        ],
      );
    } else {
      actions = FilledButton(
        onPressed: _openEditor,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: const Text('Add a property'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('List your property')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            decoration: BoxDecoration(color: AppColors.stone, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Have a room or apartment to rent out?',
                    style: text.headlineSmall!.copyWith(color: AppColors.charcoalStrong),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add your place, keep track of which rooms are free, and answer inquiries from one place.',
                  style: text.bodyLarge!.copyWith(color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          for (final (icon, title, body) in _points)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(color: AppColors.stone, shape: BoxShape.circle),
                    child: Icon(icon, size: 18, color: AppColors.charcoal),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleSmall),
                        const SizedBox(height: 2),
                        Text(body, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          actions,
        ],
      ),
    );
  }
}
