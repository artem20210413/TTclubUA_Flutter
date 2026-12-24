import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Центральна кнопка нижнього меню, відкриває пошук машин для «Фа-Фа».
///
/// Логотип клубу, де замість «TT Club UA» написано «Фа-Фа». Напис завжди
/// білий і від акцентного кольору не залежить.
///
/// Навмисно не FloatingActionButton: в інших екранів є свої, і однаковий
/// Hero-тег дав би помилку або зайву анімацію під час переходу.
///
/// Після запуску застосунку один раз «сигналить» двічі, щоб її помітили.
class FaFaNavButton extends StatefulWidget {
  static const double size = 72;

  final VoidCallback onTap;

  /// Швидка «Фа-Фа» з камерою.
  final VoidCallback? onLongPress;
  final bool isActive;

  const FaFaNavButton({
    super.key,
    required this.onTap,
    this.onLongPress,
    this.isActive = false,
  });

  /// Нижній відступ прокрутки на вкладках: останній елемент має виїжджати
  /// вище кнопки, яка виступає над панеллю на половину свого розміру.
  /// Враховує вищу панель на Android із системними кнопками.
  static double scrollBottomInset(BuildContext context) =>
      math.max(128, MediaQuery.paddingOf(context).bottom + size / 2 + 12);

  /// Чи вже сигналила в цьому запуску. Кнопка перестворюється (клавіатура,
  /// повторний вхід), тож стан зберігається поза нею.
  static bool _hasHonked = false;

  @visibleForTesting
  static void resetHonk() => _hasHonked = false;

  @override
  State<FaFaNavButton> createState() => _FaFaNavButtonState();
}

class _FaFaNavButtonState extends State<FaFaNavButton>
    with SingleTickerProviderStateMixin {
  // Пауза, щоб екран встиг з'явитися, потім два сигнали.
  static const _duration = Duration(milliseconds: 2400);
  static const _firstHonk = 800;
  static const _secondHonk = 1250;
  static const _honkLength = 380;
  static const _waveLength = 900;

  late final _honk = AnimationController(vsync: this, duration: _duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (FaFaNavButton._hasHonked) return;
    FaFaNavButton._hasHonked = true;
    // Користувач просив систему зменшити рух.
    if (!MediaQuery.disableAnimationsOf(context)) _honk.forward();
  }

  @override
  void dispose() {
    _honk.dispose();
    super.dispose();
  }

  void _onTap() {
    _honk.reset();
    widget.onTap();
  }

  void _onLongPress() {
    _honk.reset();
    _vibrate();
    widget.onLongPress!();
  }

  /// Два сильні поштовхи, як «фа-фа».
  static Future<void> _vibrate() async {
    // На Android heavyImpact слабкий, найсильніший там vibrate. На iPhone
    // навпаки: vibrate — довге гудіння, а не поштовх.
    final impact = defaultTargetPlatform == TargetPlatform.android
        ? HapticFeedback.vibrate
        : HapticFeedback.heavyImpact;
    impact();
    await Future.delayed(const Duration(milliseconds: 140));
    impact();
  }

  /// Скільки пройшло від [start] мс, 0..1.
  double _progress(int start, int length) =>
      ((_honk.value * _duration.inMilliseconds - start) / length)
          .clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _honk,
      builder: (context, child) {
        var lift = 0.0;
        var angle = 0.0;
        for (final start in [_firstHonk, _secondHonk]) {
          final t = _progress(start, _honkLength);
          lift += math.sin(t * math.pi);
          angle += math.sin(t * math.pi * 4) * (1 - t);
        }
        return CustomPaint(
          painter: _WavesPainter([
            _progress(_firstHonk, _waveLength),
            _progress(_secondHonk, _waveLength),
          ]),
          child: Transform.rotate(
            angle: angle * 0.14,
            child: Transform.scale(scale: 1 + lift * 0.12, child: child),
          ),
        );
      },
      child: _buildButton(),
    );
  }

  Widget _buildButton() {
    final isActive = widget.isActive;
    const size = FaFaNavButton.size;
    final onLongPress = widget.onLongPress == null ? null : _onLongPress;

    return Semantics(
      button: true,
      selected: isActive,
      label: 'Фа-Фа',
      excludeSemantics: true,
      onTap: _onTap,
      onLongPress: onLongPress,
      onLongPressHint:
          onLongPress == null ? null : 'Швидка Фа-Фа з камерою',
      child: GestureDetector(
        onTap: _onTap,
        onLongPress: onLongPress,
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

/// Кільця, що розходяться від кнопки. 0 та 1 — кільця не видно.
class _WavesPainter extends CustomPainter {
  final List<double> waves;

  const _WavesPainter(this.waves);

  @override
  void paint(Canvas canvas, Size size) {
    for (final t in waves) {
      if (t <= 0 || t >= 1) continue;
      final eased = Curves.easeOut.transform(t);
      canvas.drawCircle(
        size.center(Offset.zero),
        size.width / 2 * (1 + eased * 0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - t) + 0.5
          ..color = Colors.white.withOpacity(0.6 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(_WavesPainter oldDelegate) =>
      !listEquals(oldDelegate.waves, waves);
}
