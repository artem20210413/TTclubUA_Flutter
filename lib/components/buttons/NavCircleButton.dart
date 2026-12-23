import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tt_club_ua/config/default.dart';

/// Вкладка нижнього меню: іконка з підписом.
/// Натискання обробляє сама панель (AnimatedBottomNavigationBar).
class NavCircleButton extends StatelessWidget {
  final String iconAsset;
  final String label;
  final bool isActive;

  const NavCircleButton({
    super.key,
    required this.iconAsset,
    required this.label,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? Colors.white : Colors.white.withOpacity(0.55);

    return Semantics(
      button: true,
      selected: isActive,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
        child: Column(
          children: [
            SvgPicture.asset(
              iconAsset,
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.2),
                style: TTTextStyle.caption.copyWith(
                  fontSize: 10.5,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
