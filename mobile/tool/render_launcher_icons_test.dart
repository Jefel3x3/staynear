// Renders the PNG launcher icons Android 7 needs (8 and later use the vector adaptive
// icon in res/mipmap-anydpi-v26). Run after changing the logo:
//
//   flutter test tool/render_launcher_icons_test.dart
//
// It is a test only so it can use Flutter's renderer; it writes into android/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const _charcoal = ui.Color(0xFF2F3333);

/// public/favicon.svg with a white pin and a charcoal house, for the charcoal tile.
const _mark =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
    '<path fill="#fff" d="M16 1.5c-6.4 0-11.5 5-11.5 11.3 0 7.9 9.6 16.4 10.4 17.1.6.5 1.5.5 2.2 0 .8-.7 10.4-9.2 10.4-17.1C27.5 6.5 22.4 1.5 16 1.5Z"/>'
    '<path fill="#2F3333" d="M16 7.2 9.6 12.6v6.6c0 .6.4 1 1 1h3.4v-4.4h4v4.4h3.4c.6 0 1-.4 1-1v-6.6L16 7.2Z"/>'
    '<circle cx="23.5" cy="8.5" r="2.6" fill="#2F8F5B"/></svg>';

const _densities = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192};

void main() {
  testWidgets('render launcher icons', (tester) async {
    await tester.runAsync(() async {
      final mark = await vg.loadPicture(const SvgStringLoader(_mark), null);
      for (final MapEntry(key: density, value: size) in _densities.entries) {
        for (final round in [false, true]) {
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder);
          final s = size.toDouble();
          // Legacy icons keep a 1/24 margin, as Android's own icons do.
          final tile = ui.Rect.fromLTWH(s / 24, s / 24, s * 22 / 24, s * 22 / 24);
          final paint = ui.Paint()..color = _charcoal;
          if (round) {
            canvas.drawOval(tile, paint);
          } else {
            canvas.drawRRect(ui.RRect.fromRectAndRadius(tile, ui.Radius.circular(s * 0.2)), paint);
          }
          final markSize = s * 0.58;
          canvas
            ..translate((s - markSize) / 2, (s - markSize) / 2)
            ..scale(markSize / 32);
          canvas.drawPicture(mark.picture);
          final image = await recorder.endRecording().toImage(size, size);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final name = round ? 'ic_launcher_round' : 'ic_launcher';
          File('android/app/src/main/res/mipmap-$density/$name.png')
              .writeAsBytesSync(png!.buffer.asUint8List(), flush: true);
        }
      }
      mark.picture.dispose();
    });
  });
}
