import 'package:flutter/material.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../config/default.dart';
import '../card/UserAvatar.dart';

/// Місце на п'єдесталі: один учасник і скільки ще ділять це місце з ним.
class TTPodiumStep {
  final int place;

  /// Чиє фото показуємо.
  final String userName;
  final String? imageUrl;

  /// Підпис під фото: ім'я або «Ти».
  final String title;
  final String value;
  final int others;
  final bool isMine;
  final VoidCallback onTap;

  const TTPodiumStep({
    required this.place,
    required this.userName,
    required this.imageUrl,
    required this.title,
    required this.value,
    required this.others,
    required this.isMine,
    required this.onTap,
  });
}

/// П'єдестал: 2, 1 і 3 місця. Місця, якого немає, просто не видно.
class TTPodium extends StatelessWidget {
  static const _medals = [
    Color(0xFFE9C14B),
    Color(0xFFB9C0C8),
    Color(0xFFC08552),
  ];
  static const _heights = [86.0, 62.0, 44.0];

  final List<TTPodiumStep> steps;

  const TTPodium(this.steps, {super.key});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final number in const [2, 1, 3])
            Expanded(
              child: switch (
                  steps.where((step) => step.place == number).firstOrNull) {
                final step? => _buildStep(step),
                null => const SizedBox.shrink(),
              },
            ),
        ],
      );

  Widget _buildStep(TTPodiumStep step) {
    final accent = AccentColorCache.accentColor;
    final medal = _medals[step.place - 1];
    final isFirst = step.place == 1;
    final ring = step.isMine
        ? accent
        : isFirst
            ? medal
            : TTColors.background;

    return Semantics(
      button: true,
      label: '${step.place} місце',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: step.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: ring, width: 2),
                    ),
                    // Учасник буває на екрані двічі, тому Hero тут вимкнено.
                    child: HeroMode(
                      enabled: false,
                      child: UserAvatar(
                        name: step.userName,
                        imageUrl: step.imageUrl,
                        radius: isFirst ? 36 : 24,
                        enableTap: false,
                      ),
                    ),
                  ),
                  if (step.others > 0)
                    Align(widthFactor: 0.65, child: _More(step.others)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                step.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TTTextStyle.title18.copyWith(
                  fontSize: 15,
                  color: step.isMine ? accent : null,
                ),
              ),
            ),
            Text(
              step.value,
              maxLines: 1,
              style: TTTextStyle.caption.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 8),
            _buildPedestal(step.place, medal),
          ],
        ),
      ),
    );
  }

  Widget _buildPedestal(int number, Color medal) => Container(
        height: _heights[number - 1],
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.only(top: 6),
        alignment: Alignment.topCenter,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              medal.withValues(alpha: 0.34),
              medal.withValues(alpha: 0),
            ],
          ),
          border: Border(top: BorderSide(color: medal, width: 2)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: TTTextStyle.title
                .copyWith(fontSize: number == 1 ? 34 : 26, color: medal),
          ),
        ),
      );
}

class _More extends StatelessWidget {
  final int count;

  const _More(this.count);

  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: TTColors.input_focused,
          border: Border.all(color: TTColors.background, width: 2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('+$count',
              style: TTTextStyle.title18.copyWith(fontSize: 15)),
        ),
      );
}
