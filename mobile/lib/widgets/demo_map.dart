/// DEMO MAP: an illustrated stand-in for a real map provider, ported from
/// `src/components/map/IllustratedMap.tsx`. Pins sit at their real coordinates, but the
/// streets, parks and river are generated decoration, not real geography. The backend
/// phase replaces this with a map provider.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/property.dart';
import '../theme/colors.dart';

class MapMarker {
  const MapMarker({required this.id, required this.position, required this.label, required this.semanticLabel});

  final String id;
  final GeoPoint position;

  /// Short text on the pin: "₱3.5k"
  final String label;
  final String semanticLabel;
}

/// The place the search is measured from, with its radius.
class MapFocus {
  const MapFocus({required this.position, required this.label, this.radiusKm});

  final GeoPoint position;
  final String label;
  final int? radiusKm;
}

class _View {
  const _View(this.center, this.spanLng);

  final GeoPoint center;

  /// Visible width in degrees of longitude.
  final double spanLng;
}

const _minSpan = 0.004;
const _maxSpan = 12.0;

/// Pins closer than this many pixels merge into one bubble.
const _clusterPx = 44.0;
const _background = Color(0xFFEEF0EA);

double _cosLat(double lat) => math.cos(lat * math.pi / 180);

/// Deterministic pseudo-random number for a grid cell, so streets don't move.
double _hash(num x, num y, [num seed = 0]) {
  final s = math.sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453;
  return s - s.floorToDouble();
}

_View _fitView(List<GeoPoint> points, Size size) {
  if (points.isEmpty) return const _View(GeoPoint(12.3, 122.6), 9); // the whole country
  var north = -90.0, south = 90.0, east = -180.0, west = 180.0;
  for (final p in points) {
    north = math.max(north, p.lat);
    south = math.min(south, p.lat);
    east = math.max(east, p.lng);
    west = math.min(west, p.lng);
  }
  // Single points or tight clusters get a minimum span (~1.5 km), plus 18% padding.
  const pad = 1 + 0.18 * 2;
  final latSpan = math.max(north - south, 0.014) * pad;
  final lngSpan = math.max(east - west, 0.014) * pad;
  final center = GeoPoint((north + south) / 2, (east + west) / 2);
  final aspect = size.height / size.width;
  final spanFromLat = latSpan / (aspect * _cosLat(center.lat));
  return _View(center, math.min(_maxSpan, math.max(_minSpan * 2, math.max(lngSpan, spanFromLat))));
}

class DemoMap extends StatefulWidget {
  const DemoMap({
    super.key,
    required this.markers,
    this.selectedId,
    this.onSelect,
    this.focus,
    this.padding = EdgeInsets.zero,
    this.showControls = true,
    this.onPick,
    this.fitTo,
    this.semanticLabel = 'Map of results. Use the pins to open a place.',
  });

  final List<MapMarker> markers;
  final String? selectedId;
  final ValueChanged<String?>? onSelect;
  final MapFocus? focus;

  /// Space taken by controls laid over the map, kept clear of the zoom buttons.
  final EdgeInsets padding;

  /// Off for still previews, which can't be zoomed.
  final bool showControls;

  /// Called with the tapped point, for placing a pin (the listing editor).
  final ValueChanged<GeoPoint>? onPick;

  /// Points to fit the view to, instead of the markers and focus. Lets a moving pin
  /// stay where it is without re-zooming the map.
  final List<GeoPoint>? fitTo;

  final String semanticLabel;

  @override
  State<DemoMap> createState() => _DemoMapState();
}

class _DemoMapState extends State<DemoMap> {
  _View? _view;
  String? _fitKey;
  _View? _gestureStart;
  Offset _gestureFocal = Offset.zero;

  List<GeoPoint> get _fitPoints =>
      widget.fitTo ?? [for (final m in widget.markers) m.position, if (widget.focus != null) widget.focus!.position];

  void _setView(_View next) =>
      setState(() => _view = _View(next.center, next.spanLng.clamp(_minSpan, _maxSpan).toDouble()));

  void _zoom(double factor) {
    HapticFeedback.selectionClick();
    _setView(_View(_view!.center, _view!.spanLng * factor));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.width == 0 || size.height == 0) return const ColoredBox(color: _background);
        final points = _fitPoints;
        final key =
            '${points.map((p) => '${p.lat.toStringAsFixed(4)},${p.lng.toStringAsFixed(4)}').join('|')}'
            '@${size.width.round()}x${size.height.round()}';
        // Re-fit when the results change; keep the person's pan and zoom otherwise.
        if (_view == null || _fitKey != key) {
          _view = _fitView(points, size);
          _fitKey = key;
        }
        final view = _view!;
        final proj = _Projection(view, size);

        return Semantics(
          label: widget.semanticLabel,
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) {
                      if (widget.onPick != null) {
                        HapticFeedback.selectionClick();
                        widget.onPick!(proj.toGeo(d.localPosition));
                      } else {
                        widget.onSelect?.call(null);
                      }
                    },
                    onDoubleTap: () => _zoom(0.6),
                    onScaleStart: (d) {
                      _gestureStart = _view;
                      _gestureFocal = d.localFocalPoint;
                    },
                    onScaleUpdate: (d) {
                      final start = _gestureStart;
                      if (start == null) return;
                      final startProj = _Projection(start, size);
                      final span = (start.spanLng / d.scale).clamp(_minSpan, _maxSpan).toDouble();
                      // Keep the point under the fingers where it started.
                      final anchor = startProj.toGeo(_gestureFocal);
                      final next = _Projection(_View(start.center, span), size);
                      final moved = next.toGeo(d.localFocalPoint);
                      _setView(
                        _View(
                          GeoPoint(
                            start.center.lat + (anchor.lat - moved.lat),
                            start.center.lng + (anchor.lng - moved.lng),
                          ),
                          span,
                        ),
                      );
                    },
                    child: CustomPaint(painter: _StreetsPainter(proj, widget.focus), size: Size.infinite),
                  ),
                ),
                if (widget.focus != null) _focusPin(proj, widget.focus!),
                ..._pins(proj, size),
                if (widget.showControls)
                  Positioned(
                    right: 12 + widget.padding.right,
                    bottom: 12 + widget.padding.bottom,
                    child: _ZoomControls(
                      onIn: () => _zoom(0.6),
                      onOut: () => _zoom(1 / 0.6),
                      onFit: () => _setView(_fitView(_fitPoints, size)),
                    ),
                  ),
                Positioned(
                  left: 8 + widget.padding.left,
                  bottom: 8 + widget.padding.bottom,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: const Text(
                        'Demo map · street layout is illustrative',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _focusPin(_Projection proj, MapFocus focus) {
    final at = proj.toScreen(focus.position);
    return Positioned(
      left: at.dx - 100,
      top: at.dy - 8,
      width: 200,
      child: IgnorePointer(
        child: Column(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.charcoalSoft,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: AppShadows.raised,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(AppRadius.xs),
                boxShadow: AppShadows.card,
              ),
              child: Text(
                focus.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.charcoal),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _pins(_Projection proj, Size size) {
    final selectedId = widget.selectedId;
    // Pins closer than 44px merge into one "N places" bubble, except the selected one.
    // Fully zoomed in, nothing merges.
    final canCluster = proj.view.spanLng > _minSpan * 1.05;
    final clusters = <({List<MapMarker> members, Offset at})>[];
    final single = <MapMarker>[];
    final sorted = [...widget.markers]..sort((a, b) => b.position.lat.compareTo(a.position.lat));
    for (final marker in sorted) {
      if (!canCluster || marker.id == selectedId) {
        single.add(marker);
        continue;
      }
      final at = proj.toScreen(marker.position);
      final index = clusters.indexWhere((c) => (c.at - at).distance < _clusterPx);
      if (index < 0) {
        clusters.add((members: [marker], at: at));
      } else {
        final c = clusters[index];
        final members = [...c.members, marker];
        clusters[index] = (members: members, at: c.at + (at - c.at) / members.length.toDouble());
      }
    }
    for (final c in clusters) {
      if (c.members.length == 1) single.add(c.members.single);
    }
    single.sort((a, b) {
      final selected = (a.id == selectedId ? 1 : 0) - (b.id == selectedId ? 1 : 0);
      return selected != 0 ? selected : b.position.lat.compareTo(a.position.lat);
    });

    return [
      for (final marker in single)
        _PricePin(
          key: ValueKey(marker.id),
          at: proj.toScreen(marker.position),
          marker: marker,
          selected: marker.id == selectedId,
          onTap: () => widget.onSelect?.call(marker.id),
        ),
      for (final group in clusters.where((c) => c.members.length > 1))
        Positioned(
          key: ValueKey(group.members.map((m) => m.id).join(',')),
          left: group.at.dx - 22,
          top: group.at.dy - 22,
          child: Semantics(
            button: true,
            label: '${group.members.length} places here. Zoom in to see them.',
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                _setView(_fitView([for (final m in group.members) m.position], size));
              },
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.charcoal,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: AppShadows.card,
                ),
                child: Text(
                  '${group.members.length}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
    ];
  }
}

class _Projection {
  _Projection(this.view, this.size)
    : spanLat = view.spanLng * (size.height / size.width) * _cosLat(view.center.lat),
      west = view.center.lng - view.spanLng / 2;

  final _View view;
  final Size size;
  final double spanLat;
  final double west;

  double get north => view.center.lat + spanLat / 2;
  double get pxPerDegLng => size.width / view.spanLng;

  double x(double lng) => (lng - west) / view.spanLng * size.width;
  double y(double lat) => (north - lat) / spanLat * size.height;
  Offset toScreen(GeoPoint p) => Offset(x(p.lng), y(p.lat));
  GeoPoint toGeo(Offset o) => GeoPoint(north - o.dy / size.height * spanLat, west + o.dx / size.width * view.spanLng);
}

class _StreetsPainter extends CustomPainter {
  _StreetsPainter(this.proj, this.focus);

  final _Projection proj;
  final MapFocus? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final view = proj.view;
    final spanLat = proj.spanLat;
    final west = proj.west;
    final north = proj.north;
    canvas.drawRect(Offset.zero & size, Paint()..color = _background);

    // Street grid in geographic units so it pans and zooms with the pins.
    final minor = view.spanLng < 0.05
        ? 0.0025
        : view.spanLng < 0.3
        ? 0.01
        : view.spanLng < 2
        ? 0.08
        : 0.5;
    final major = minor * 4;

    // Parks
    final park = Paint()..color = const Color(0xFFD6E8CF);
    for (var i = 0; i < 4; i++) {
      final cx = (west / major).floor() + i;
      final cy = ((north - spanLat) / major).floor() + ((i * 3) % 4);
      if (_hash(cx, cy, 9) < 0.45) continue;
      final lng = cx * major + major * 0.2;
      final lat = cy * major + major * 0.7;
      final rect = Rect.fromLTWH(
        proj.x(lng),
        proj.y(lat),
        major * 0.45 * proj.pxPerDegLng,
        major * 0.35 / spanLat * size.height,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), park);
    }

    // River
    final riverY = proj.y(view.center.lat - spanLat * 0.18 + (_hash(view.center.lng.round(), 5) - 0.5) * spanLat * 0.2);
    final river = Path()
      ..moveTo(-20, riverY)
      ..cubicTo(size.width * 0.3, riverY - 40, size.width * 0.6, riverY + 50, size.width + 20, riverY + 10);
    canvas.drawPath(
      river,
      Paint()
        ..color = const Color(0xFFC7DCEF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (proj.pxPerDegLng * 0.004).clamp(10, 28).toDouble(),
    );

    final minorPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5;
    final majorPaint = Paint()
      ..color = const Color(0xFFFFE9A8)
      ..strokeWidth = 5;
    final startLng = (west / minor).floor() * minor;
    final startLat = ((north - spanLat) / minor).floor() * minor;
    bool isMajor(double v) => (v / major - (v / major).round()).abs() < 1e-6;

    for (var lng = startLng; lng <= west + view.spanLng + minor; lng += minor) {
      final major = isMajor(lng);
      final cell = (lng / minor).round();
      if (!major && _hash(cell, 1) < 0.25) continue;
      final wobble = (_hash(cell, 2) - 0.5) * minor * 0.6;
      canvas.drawLine(
        Offset(proj.x(lng), 0),
        Offset(proj.x(lng + wobble), size.height),
        major ? majorPaint : minorPaint,
      );
    }
    for (var lat = startLat; lat <= north + minor; lat += minor) {
      final major = isMajor(lat);
      final cell = (lat / minor).round();
      if (!major && _hash(3, cell) < 0.25) continue;
      final wobble = (_hash(4, cell) - 0.5) * minor * 0.6;
      canvas.drawLine(
        Offset(0, proj.y(lat)),
        Offset(size.width, proj.y(lat + wobble)),
        major ? majorPaint : minorPaint,
      );
    }

    // Search radius
    final f = focus;
    if (f != null && f.radiusKm != null) {
      final center = proj.toScreen(f.position);
      final radius = f.radiusKm! / (111.32 * _cosLat(f.position.lat)) * proj.pxPerDegLng;
      canvas.drawCircle(center, radius, Paint()..color = AppColors.charcoal.withValues(alpha: 0.07));
      _dashedCircle(canvas, center, radius, AppColors.charcoal.withValues(alpha: 0.45));
    }
  }

  void _dashedCircle(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final circumference = 2 * math.pi * radius;
    final steps = (circumference / 11).floor().clamp(8, 2000);
    final sweep = 2 * math.pi / steps;
    final dash = sweep * 6 / 11;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < steps; i++) {
      canvas.drawArc(rect, i * sweep, dash, false, paint);
    }
  }

  @override
  bool shouldRepaint(_StreetsPainter old) =>
      old.proj.view != proj.view || old.proj.size != proj.size || old.focus != focus;
}

/// "₱3.5k" with a small tail pointing at the place. Coral and larger when selected.
class _PricePin extends StatelessWidget {
  const _PricePin({super.key, required this.at, required this.marker, required this.selected, required this.onTap});

  final Offset at;
  final MapMarker marker;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.charcoal : AppColors.charcoal;
    // Anchored at the tail's tip, 6px above the place, and as wide as its label.
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -1),
        child: Semantics(
          button: true,
          selected: selected,
          label: marker.semanticLabel,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedScale(
              scale: selected ? 1.1 : 1,
              duration: AppMotion.fast,
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      boxShadow: AppShadows.card,
                    ),
                    child: Text(
                      marker.label,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                  ),
                  CustomPaint(size: const Size(10, 6), painter: _TailPainter(color)),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.color != color;
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({required this.onIn, required this.onOut, required this.onFit});

  final VoidCallback onIn;
  final VoidCallback onOut;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String label, VoidCallback onTap, {bool top = false}) => Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            border: top ? null : const Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Icon(icon, size: 18, color: AppColors.ink),
        ),
      ),
    );
    return Material(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(LucideIcons.plus, 'Zoom in', onIn, top: true),
          button(LucideIcons.minus, 'Zoom out', onOut),
          button(LucideIcons.expand, 'Show all results', onFit),
        ],
      ),
    );
  }
}
