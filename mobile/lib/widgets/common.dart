import 'dart:io' show File;

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/colors.dart';
import '../utils/format.dart';

/// Initials in a light-purple circle, or the person's photo. Same as the website's
/// `Avatar`: always the brand tint, never rotating colours.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.imageUrl, this.size = 40});

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.stone,
          border: Border.all(color: Colors.white, width: 2),
          image: url == null ? null : DecorationImage(image: imageProvider(url), fit: BoxFit.cover),
        ),
        alignment: Alignment.center,
        child: url != null
            ? null
            : Text(
                initials(name),
                style: TextStyle(
                  fontSize: (size * 0.36).clamp(11, 40),
                  fontWeight: FontWeight.w600,
                  color: AppColors.charcoal,
                  height: 1,
                ),
              ),
      ),
    );
  }
}

/// Listing photos are bundled assets in the demo and web URLs once the backend exists.
/// Bundled `assets/` images, web URLs, or photos picked on this phone (a file path).
ImageProvider imageProvider(String url) {
  if (url.startsWith('assets/')) return AssetImage(url);
  if (url.startsWith('http://') || url.startsWith('https://')) return NetworkImage(url);
  return FileImage(File(url.startsWith('file://') ? Uri.parse(url).toFilePath() : url));
}

/// Sentence-case heading above a group of rows or fields: "My renting", "Budget".
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.padding = EdgeInsets.zero});

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600, color: AppColors.muted),
      ),
    ),
  );
}

/// A small charcoal bubble with an unread or filter count.
class CountBubble extends StatelessWidget {
  const CountBubble(this.count, {super.key, this.color = AppColors.charcoal});

  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white, height: 1),
      ),
    );
  }
}

/// Centered icon, title, text and optional action, for empty lists and blocked screens.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.description, this.action});

  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: AppColors.stone, shape: BoxShape.circle),
            child: Icon(icon, size: 24, color: AppColors.charcoal),
          ),
          const SizedBox(height: 16),
          Text(title, style: text.titleMedium, textAlign: TextAlign.center),
          if (description != null) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                description!,
                style: text.bodyMedium!.copyWith(color: AppColors.muted),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry, this.title = 'This didn’t load'});

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColors.dangerSoft, shape: BoxShape.circle),
              child: const Icon(LucideIcons.cloudOff, size: 24, color: AppColors.danger),
            ),
            const SizedBox(height: 16),
            Text(title, style: text.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message,
              style: text.bodyMedium!.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}

/// A quiet spinner that only appears if loading takes longer than a moment, so quick
/// loads don't flash.
class LoadingState extends StatefulWidget {
  const LoadingState({super.key, this.label = 'Loading'});

  final String label;

  @override
  State<LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<LoadingState> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: AppMotion.medium,
      curve: AppMotion.smooth,
      child: Semantics(
        label: '${widget.label}…',
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 10),
              Text('${widget.label}…', style: const TextStyle(fontSize: 14, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reference's main action: a charcoal pill with a white circle holding an arrow.
class ArrowPillButton extends StatelessWidget {
  const ArrowPillButton({super.key, required this.label, required this.onPressed, this.loading = false});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: enabled || loading ? AppColors.charcoal : AppColors.charcoal.withValues(alpha: 0.5),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          splashColor: Colors.white24,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.only(left: 22, right: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: loading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.charcoal),
                          )
                        : const Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.charcoal),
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

/// A round frosted button, for the header and for controls over photos.
class FrostIconButton extends StatelessWidget {
  const FrostIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.badge});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Optional small widget in the top corner, e.g. an alert dot.
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Material(
        color: Colors.white.withValues(alpha: 0.85),
        shape: const CircleBorder(side: BorderSide(color: AppColors.panelBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 44,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 20, color: AppColors.ink),
                if (badge != null) Positioned(top: 9, right: 10, child: badge!),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The small red dot for unread things.
class AlertDot extends StatelessWidget {
  const AlertDot({super.key, this.ring = Colors.white});

  final Color ring;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: AppColors.alert,
      shape: BoxShape.circle,
      border: Border.all(color: ring, width: 2),
    ),
  );
}

/// The frosted panel that holds a group of facts or a form section: white at 72% with
/// a white hairline and 24 corners, no blur. Same as `frost rounded-[24px]` on the website.
class FrostPanel extends StatelessWidget {
  const FrostPanel({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.margin});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) =>
      Container(margin: margin, padding: padding, decoration: frostDecoration(), child: child);
}

/// Rows in one frosted panel, split by hairlines: menus, settings and short lists.
/// The rows reach the panel's edges, so their ink splashes are clipped to its corners.
class PanelGroup extends StatelessWidget {
  const PanelGroup({
    super.key,
    required this.children,
    this.title,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<Widget> children;
  final String? title;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) FieldLabel(title!, padding: const EdgeInsets.fromLTRB(4, 0, 4, 8)),
        DecoratedBox(
          decoration: frostDecoration(),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
