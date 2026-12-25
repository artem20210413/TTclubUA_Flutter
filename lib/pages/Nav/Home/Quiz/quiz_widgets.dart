import 'package:flutter/material.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../config/default.dart';

/// «1 бал», «3 бали», «5 балів», «11 балів».
String quizCount(int n, String one, String few, String many) {
  final tens = n % 100;
  final word = switch (n % 10) {
    _ when tens >= 11 && tens <= 14 => many,
    1 => one,
    2 || 3 || 4 => few,
    _ => many,
  };
  return '$n $word';
}

String quizPoints(int n) => quizCount(n, 'бал', 'бали', 'балів');

/// Темна картка, як рядки на екрані «Інформація».
class QuizCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const QuizCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.3),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: TTColors.input),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Кілька чисел з підписами в один рядок.
class QuizNumbers extends StatelessWidget {
  final List<(String value, String label)> items;

  const QuizNumbers(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    return QuizCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Row(
        children: [
          for (final (value, label) in items)
            Expanded(
              child: MergeSemantics(
                child: Column(
                  children: [
                    _fit(Text(value, style: TTTextStyle.title)),
                    const SizedBox(height: 2),
                    _fit(Text(label, style: TTTextStyle.caption)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Великий системний шрифт: зменшуємо замість переносу посеред слова.
  Widget _fit(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(fit: BoxFit.scaleDown, child: child),
      );
}

/// Кнопка з контуром кольору акценту.
class QuizButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const QuizButton({super.key, required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: accent.withValues(alpha: 0.6)),
        shape: const StadiumBorder(),
        textStyle: TTTextStyle.title18.copyWith(fontSize: 17),
      ),
      child: Text(text, textAlign: TextAlign.center),
    );
  }
}

/// Не завантажилось: пояснення і «Повторити».
class QuizLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const QuizLoadError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Не вдалося завантажити. Перевірте інтернет і спробуйте ще раз.',
              textAlign: TextAlign.center,
              style: TTTextStyle.subtitle,
            ),
            const SizedBox(height: 16),
            QuizButton(text: 'Повторити', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
