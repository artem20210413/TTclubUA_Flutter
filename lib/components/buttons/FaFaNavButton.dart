import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tt_club_ua/config/default.dart';

/// Центральна кнопка нижнього меню, відкриває пошук машин для «Фа-Фа».
///
/// Навмисно не FloatingActionButton: в інших екранів є свої, і однаковий
/// Hero-тег дав би помилку або зайву анімацію під час переходу.
class FaFaNavButton extends StatelessWidget {
  static const double size = 72;

  final VoidCallback onTap;
  final bool isActive;

  const FaFaNavButton({
    super.key,
    required this.onTap,
    this.isActive = false,
  });

  /// Нижній відступ прокрутки на вкладках: останній елемент має виїжджати
  /// вище кнопки, яка виступає над панеллю на половину свого розміру.
  /// Враховує вищу панель на Android із системними кнопками.
  static double scrollBottomInset(BuildContext context) =>
      math.max(128, MediaQuery.paddingOf(context).bottom + size / 2 + 12);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isActive,
      label: 'Фа-Фа',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.white.withOpacity(isActive ? 0.35 : 0),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Transform.rotate(
            angle: -14 * math.pi / 180,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                // softWrap: false — інакше текст переноситься на дефісі.
                child: Text(
                  'Фа-Фа',
                  maxLines: 1,
                  softWrap: false,
                  textScaler: TextScaler.noScaling,
                  style: TTTextStyle.title.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
