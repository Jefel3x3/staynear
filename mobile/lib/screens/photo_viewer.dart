import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/property.dart';
import '../widgets/common.dart';

/// Full-screen photos on black, with pinch to zoom and the photo credit, as in the
/// website's lightbox. Licensed stock photos must show their author and licence.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.photos, required this.name, this.initialIndex = 0});

  final List<PropertyPhoto> photos;
  final String name;
  final int initialIndex;

  static Future<void> open(BuildContext context, List<PropertyPhoto> photos, String name, int index) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => PhotoViewer(photos: photos, name: name, initialIndex: index),
        ),
      );

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _openLink(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn’t open that link.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photos[_index];
    final credit = photo.credit;
    const muted = Color(0xB3FFFFFF);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Close photos',
          icon: const Icon(LucideIcons.x, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '${widget.name}  ${_index + 1} / ${widget.photos.length}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: widget.photos.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => InteractiveViewer(
                maxScale: 4,
                child: Center(
                  child: Image(
                    image: ResizeImage.resizeIfNeeded(
                      (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) * 1.5).round(),
                      null,
                      imageProvider(widget.photos[i].url),
                    ),
                    fit: BoxFit.contain,
                    semanticLabel: widget.photos[i].alt,
                    errorBuilder: (context, error, stack) =>
                        const Icon(LucideIcons.imageOff, size: 32, color: Colors.white54),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(photo.alt, style: const TextStyle(fontSize: 14, color: Colors.white)),
                  if (credit != null) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Photo: ', style: TextStyle(fontSize: 12, color: muted)),
                        _Link(credit.author, () => _openLink(credit.source)),
                        const Text(', ', style: TextStyle(fontSize: 12, color: muted)),
                        _Link(credit.license, () => _openLink(credit.licenseUrl)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.text, this.onTap);

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
            decoration: TextDecoration.underline,
            decorationColor: Colors.white,
          ),
        ),
      ),
    ),
  );
}
