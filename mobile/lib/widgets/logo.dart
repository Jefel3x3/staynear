import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/colors.dart';

/// The pin-and-house mark from the website (`public/favicon.svg`).
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 28, this.color = AppColors.charcoal});

  final double size;
  final Color color;

  static String _svg(Color pin) {
    final hex = (pin.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
        '<path fill="#$hex" d="M16 1.5c-6.4 0-11.5 5-11.5 11.3 0 7.9 9.6 16.4 10.4 17.1.6.5 1.5.5 2.2 0 .8-.7 10.4-9.2 10.4-17.1C27.5 6.5 22.4 1.5 16 1.5Z"/>'
        '<path fill="#fff" d="M16 7.2 9.6 12.6v6.6c0 .6.4 1 1 1h3.4v-4.4h4v4.4h3.4c.6 0 1-.4 1-1v-6.6L16 7.2Z"/>'
        '<circle cx="23.5" cy="8.5" r="2.6" fill="#2F8F5B"/></svg>';
  }

  @override
  Widget build(BuildContext context) =>
      SvgPicture.string(_svg(color), width: size, height: size, excludeFromSemantics: true);
}

/// Mark plus the "StayNear" wordmark.
class Logo extends StatelessWidget {
  const Logo({super.key, this.large = false});

  final bool large;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'StayNear',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LogoMark(size: large ? 40 : 28),
          SizedBox(width: large ? 8 : 6),
          Flexible(
            child: Text(
              'StayNear',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: TextStyle(
                fontSize: large ? 30 : 18,
                fontWeight: FontWeight.w600,
                letterSpacing: large ? -0.6 : -0.3,
                color: AppColors.charcoal,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
