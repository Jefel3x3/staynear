import 'package:flutter/widgets.dart';

/// StayNear colours, the same tokens as `src/index.css` on the website.
///
/// Navy for the brand, labels and active tabs; coral for primary actions; peach for
/// soft actions and banners; lavender for info bars. Coral shades that carry text were
/// darkened to pass WCAG AA (4.5:1).
abstract final class AppColors {
  // Brand navy
  static const navy950 = Color(0xFF0F0E47);
  static const navy900 = Color(0xFF13115A);
  static const navy800 = Color(0xFF1B1A75); // logo, meta labels, prices
  static const navy700 = Color(0xFF2B2A8F); // focus outlines
  static const navy600 = Color(0xFF4442A8);
  static const lavender = Color(0xFFECEBFA); // info bars, initials circles
  static const lavenderStrong = Color(0xFFDCDAF5);

  // Coral actions
  static const coral400 = Color(0xFFF37B78);
  static const coral500 = Color(0xFFEF5350); // decorative only: pins, dots
  static const coral600 = Color(0xFFD63B37); // filled buttons (white text 4.6:1)
  static const coral700 = Color(0xFFC8322E); // text links on white (5.3:1)
  static const coral800 = Color(0xFFB42B27); // text on peach (5.3:1)
  static const peach = Color(0xFFFCE6DE);
  static const peachStrong = Color(0xFFF9D6CA);

  // Neutrals
  static const ink = Color(0xFF1A1A24);
  static const inkSoft = Color(0xFF3A3A46);
  static const muted = Color(0xFF6B6B76); // secondary text (5.2:1 on white)
  static const line = Color(0xFFE6E6EA);
  static const lineStrong = Color(0xFFD6D6DC);
  static const page = Color(0xFFF6F6F7);
  static const surface = Color(0xFFFFFFFF);

  // Status
  static const success = Color(0xFF187A45);
  static const successSoft = Color(0xFFE3F4EA);
  static const danger = Color(0xFFC62828);
  static const dangerSoft = Color(0xFFFDECEC);
  static const warning = Color(0xFFA35F00);
  static const warningSoft = Color(0xFFFFF3DC);
}

/// Corner radii, as on the website.
abstract final class AppRadius {
  static const xs = 4.0;
  static const sm = 6.0;
  static const md = 8.0;
  static const lg = 12.0;
}

/// The website's two shadows, for cards and raised panels.
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0A141432), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0F141432), blurRadius: 14, offset: Offset(0, 4)),
  ];
  static const raised = [
    BoxShadow(color: Color(0x0F141432), blurRadius: 6, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x1A141432), blurRadius: 32, offset: Offset(0, 12)),
  ];
}

/// The website's two easing curves: one for things settling into place, one for
/// panels that slide.
abstract final class AppMotion {
  static const smooth = Cubic(0.22, 1, 0.36, 1);
  static const panel = Cubic(0.32, 0.72, 0, 1);
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 360);
}
