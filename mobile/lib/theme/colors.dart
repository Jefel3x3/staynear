import 'package:flutter/widgets.dart';

/// StayNear colours, the same tokens as `src/index.css` on the website.
///
/// The world from the reference design: a warm fog ground, frosted white panels and
/// charcoal for text, primary actions, selected chips and the tab bar. Green marks
/// availability; coral survives only as the small alert dot.
abstract final class AppColors {
  // The world
  static const fog = Color(0xFFECEAE6); // page ground
  static const fogDeep = Color(0xFFD9D5CE); // behind photos, deeper ground
  static const panel = Color(0xB8FFFFFF); // frosted panel, white at 72%
  static const panelBorder = Color(0xD9FFFFFF); // the panel's white hairline
  static const panelSolid = Color(0xFFF7F6F3); // sheets and dialogs
  static const charcoal = Color(0xFF2F3333); // primary actions, selected chips, tab bar
  static const charcoalStrong = Color(0xFF1F2222);
  static const charcoalSoft = Color(0xFF474C4C);
  static const available = Color(0xFF2F8F5B); // availability dot
  static const alert = Color(0xFFEF5350); // alert dot only

  // Older names, kept so every screen moves to the new world together. Navy and coral
  // are retired: they now point at charcoal shades. Renamed in step 3 of the redesign.
  static const navy950 = Color(0xFF151818);
  static const navy900 = Color(0xFF1F2222);
  static const navy800 = Color(0xFF2F3333);
  static const navy700 = Color(0xFF3D4242);
  static const navy600 = Color(0xFF555A5A);
  static const lavender = Color(0xFFE4E1DB);
  static const lavenderStrong = Color(0xFFD8D4CC);
  static const coral400 = Color(0xFFF37B78);
  static const coral500 = Color(0xFFEF5350); // alert dots
  static const coral600 = Color(0xFF2F3333); // was the coral button fill
  static const coral700 = Color(0xFF2F3333); // was the coral link colour
  static const coral800 = Color(0xFF1F2222);
  static const peach = Color(0xFFEFEBE5);
  static const peachStrong = Color(0xFFE4DED5);

  // Neutrals
  static const ink = Color(0xFF1F2222);
  static const inkSoft = Color(0xFF3E4242);
  static const muted = Color(0xFF5F5B56); // secondary text: 5.5:1 on fog, 6.4:1 on white
  static const line = Color(0xFFE0DCD5);
  static const lineStrong = Color(0xFFCFCAC2);
  static const page = Color(0xFFECEAE6);
  static const surface = Color(0xFFFFFFFF);

  // Status
  static const success = Color(0xFF1F7A4A);
  static const successSoft = Color(0xFFE1EFE5);
  static const danger = Color(0xFFB3261E);
  static const dangerSoft = Color(0xFFF8E5E2);
  static const warning = Color(0xFF8F5400);
  static const warningSoft = Color(0xFFF6EAD6);
}

/// Corner radii, as on the website: pills are full, photo cards 28, panels 24, tiles 18.
abstract final class AppRadius {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const tile = 18.0;
  static const xl = 24.0; // panels and sheets
  static const xxl = 28.0; // photo cards
}

/// The website's warm shadows, for cards and raised panels.
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0D28241E), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x1228241E), blurRadius: 24, offset: Offset(0, 8)),
  ];
  static const raised = [
    BoxShadow(color: Color(0x1428241E), blurRadius: 12, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x1F28241E), blurRadius: 40, offset: Offset(0, 18)),
  ];
}

/// The website's two easing curves: one for things settling into place, one for
/// panels that slide.
abstract final class AppMotion {
  static const smooth = Cubic(0.22, 1, 0.36, 1);
  static const panel = Cubic(0.32, 0.72, 0, 1);
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 360);
}

/// The frosted panel from the reference: white at 72% with a white hairline.
/// Real blur is kept for the few controls that sit over photos.
BoxDecoration frostDecoration({double radius = AppRadius.xl, List<BoxShadow>? shadow}) => BoxDecoration(
  color: AppColors.panel,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.panelBorder),
  boxShadow: shadow,
);
