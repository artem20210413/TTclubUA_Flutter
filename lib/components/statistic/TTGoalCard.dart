import 'package:flutter/material.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../config/default.dart';

/// «Ще 5 балів до першого місця». [top] — результати перших трьох місць:
/// далеким від них ціль — третє. Місця може не бути, коли вище ділять кілька
/// учасників (1, 1, 3) — тоді ціль наступне вище.
String goalTitle({
  required int place,
  required int value,
  required Map<int, int> top,
  required String Function(int) format,
}) {
  if (place == 1) return 'Ти на першому місці';
  const names = ['першого', 'другого', 'третього'];
  var target = place > 3 ? 3 : place - 1;
  while (target > 1 && !top.containsKey(target)) {
    target--;
  }
  final left = (top[target] ?? 0) - value;
  if (left > 0) {
    final text = '${format(left)} до ${names[target - 1]} місця';
    return place > 3 ? '$place місце, ще $text' : 'Ще $text';
  }
  return 'Твоє місце – $place';
}

/// Мій результат і ціль; тло заповнене на мою частку від першого місця.
class TTGoalCard extends StatelessWidget {
  final String title;
  final List<String> lines;

  /// null — порівнювати нічого.
  final double? progress;

  /// На першому місці відсотки зайві.
  final bool isFirst;
  final VoidCallback? onTap;

  const TTGoalCard({
    super.key,
    required this.title,
    required this.lines,
    required this.progress,
    required this.isFirst,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    final progress = this.progress;
    // Світліший за звичайний підпис: під ним кольорова смужка.
    final caption = TTTextStyle.caption.copyWith(
      fontSize: 13,
      height: 1.35,
      color: TTColors.text.withValues(alpha: 0.7),
    );

    return Material(
      color: Colors.black.withValues(alpha: 0.25),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accent.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            if (progress != null)
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, child) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: child,
                  ),
                  child: DecoratedBox(
                    key: const ValueKey('goal-progress'),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        accent.withValues(alpha: 0.06),
                        accent.withValues(alpha: 0.3),
                      ]),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: TTTextStyle.title18.copyWith(fontSize: 16)),
                        const SizedBox(height: 3),
                        for (final line in lines) Text(line, style: caption),
                      ],
                    ),
                  ),
                  if (progress != null && !isFirst) ...[
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${(progress * 100).floor()}%',
                          style: TTTextStyle.title.copyWith(fontSize: 20),
                        ),
                        Text(
                          'до першого',
                          style: TTTextStyle.caption.copyWith(
                            color: TTColors.text.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
