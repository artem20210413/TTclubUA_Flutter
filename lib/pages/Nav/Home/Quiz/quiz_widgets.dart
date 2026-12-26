import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
String quizDays(int n) => quizCount(n, 'день', 'дні', 'днів');

/// «через 2 год 19 хв». Коли годинник телефона явно хибний — час: «о 12:00».
String quizTimeLeft(DateTime closesAt, DateTime now) {
  final left = closesAt.difference(now);
  if (left <= Duration.zero || left > const Duration(days: 1)) {
    return 'о ${DateFormat('HH:mm').format(closesAt)}';
  }
  final minutes = (left.inSeconds / 60).ceil();
  final hours = minutes ~/ 60;
  return [
    'через',
    if (hours > 0) '$hours год',
    if (minutes % 60 > 0) '${minutes % 60} хв',
  ].join(' ');
}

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
