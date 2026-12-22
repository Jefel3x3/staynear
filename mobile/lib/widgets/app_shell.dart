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

  /// Coral dot for unread messages.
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

class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.tabs, required this.currentIndex, required this.onSelect});

  final List<TabItem> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [BoxShadow(color: Color(0x0D141432), blurRadius: 20, offset: Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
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
    final color = active ? AppColors.navy800 : AppColors.ink;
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
          radius: 32,
          highlightColor: Colors.transparent,
          child: Stack(
            // Fill the whole tab so the line sits on the bar's top edge.
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              // The short navy line above the active tab's icon, as in the references.
              Positioned(
                top: 0,
                child: AnimatedOpacity(
                  opacity: active ? 1 : 0,
                  duration: AppMotion.medium,
                  curve: AppMotion.smooth,
                  child: Container(
                    width: 40,
                    height: 3,
                    decoration: const BoxDecoration(
                      color: AppColors.navy800,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                    ),
                  ),
                ),
              ),
              Center(
                child: AnimatedSwitcher(
                  duration: AppMotion.fast,
                  child: Stack(
                    key: ValueKey(active),
                    clipBehavior: Clip.none,
                    children: [
                      Icon(active ? item.activeIcon : item.icon, size: 24, color: color),
                      if (item.showDot)
                        Positioned(
                          top: -2,
                          right: -4,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.coral500,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
