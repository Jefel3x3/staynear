import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/messages.dart';
import '../theme/colors.dart';

/// One slot in the bottom bar. The bar shows icons only, as on the website; the label
/// is read out by screen readers and shown on long press.
class TabItem {
  const TabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.showDot = false,
    this.isMessages = false,
  });

  final String label;

  /// Thin stroke when inactive, regular stroke when active (as on the website).
  final IconData icon;
  final IconData activeIcon;

  /// Alert dot for unread messages.
  final bool showDot;

  /// The Messages tab, which gets the dot while any chat has something unread.
  final bool isMessages;

  TabItem withDot(bool dot) =>
      TabItem(label: label, icon: icon, activeIcon: activeIcon, showDot: dot, isMessages: isMessages);
}

/// The phone layout: the current tab's screen above the bottom bar. Each tab keeps its
/// own navigation stack and scroll position.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell, required this.tabs});

  final StatefulNavigationShell shell;
  final List<TabItem> tabs;

  void _select(int index) {
    if (index != shell.currentIndex) HapticFeedback.selectionClick();
    // Tapping the current tab again goes back to its first screen.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadChats = ref.watch(unreadChatCountProvider) > 0;
    return Scaffold(
      body: shell,
      bottomNavigationBar: AppTabBar(
        tabs: [for (final t in tabs) t.isMessages ? t.withDot(unreadChats) : t],
        currentIndex: shell.currentIndex,
        onSelect: _select,
      ),
    );
  }
}

/// The floating dark capsule from the reference. It sits on the fog below the page
/// rather than over it, so nothing scrolls underneath and no blur is needed.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.tabs, required this.currentIndex, required this.onSelect});

  final List<TabItem> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.fog,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: const BoxDecoration(
              color: AppColors.charcoal,
              borderRadius: BorderRadius.all(Radius.circular(height / 2)),
              // The small shadow: a deep one would be cut off by the screen edge below.
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: _Tab(item: tabs[i], active: i == currentIndex, onTap: () => onSelect(i)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.active, required this.onTap});

  final TabItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: item.showDot ? '${item.label}, unread messages' : item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        triggerMode: TooltipTriggerMode.longPress,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          highlightColor: Colors.transparent,
          splashColor: Colors.white24,
          child: Center(
            // The active tab sits in a white circle, as in the reference.
            child: AnimatedContainer(
              duration: AppMotion.medium,
              curve: AppMotion.smooth,
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: active ? Colors.white : Colors.transparent, shape: BoxShape.circle),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    active ? item.activeIcon : item.icon,
                    size: 23,
                    color: active ? AppColors.charcoal : Colors.white.withValues(alpha: 0.78),
                  ),
                  if (item.showDot)
                    Positioned(
                      top: 11,
                      right: 10,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.alert,
                          shape: BoxShape.circle,
                          border: Border.all(color: active ? Colors.white : AppColors.charcoal, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
