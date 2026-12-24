import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Центральна кнопка нижнього меню, відкриває пошук машин для «Фа-Фа».
///
/// Логотип клубу, де замість «TT Club UA» написано «Фа-Фа». Напис завжди
/// білий і від акцентного кольору не залежить.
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
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.white.withOpacity(isActive ? 0.45 : 0),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          child: SvgPicture.asset(
            'assets/svg/fafa_logo.svg',
            width: size,
            height: size,
          ),
        ),
      ),
    );
  }
}
