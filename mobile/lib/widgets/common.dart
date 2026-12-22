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
          color: AppColors.lavender,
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
                  color: AppColors.navy800,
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

/// Uppercase grey label used above groups and in detail tables: "MY RENTING", "BUDGET".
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
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          height: 16 / 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.66,
          color: AppColors.muted,
        ),
      ),
    ),
  );
}

/// A small coral bubble with an unread count (navy for filter counts).
class CountBubble extends StatelessWidget {
  const CountBubble(this.count, {super.key, this.color = AppColors.coral600});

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
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white, height: 1),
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
            decoration: const BoxDecoration(color: AppColors.lavender, shape: BoxShape.circle),
            child: Icon(icon, size: 24, color: AppColors.navy800),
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
