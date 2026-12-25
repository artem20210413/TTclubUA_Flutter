import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../Storage/Cache/AccentColorCache.dart';
import '../config/default.dart';

/// Не завантажилось: пояснення і повтор замість нескінченного лоадера.
class TTLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const TTLoadError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    final isDarkAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: TTColors.input,
              ),
              child: SvgPicture.asset(
                'assets/svg/tire.svg',
                width: 64,
                height: 64,
                colorFilter:
                    const ColorFilter.mode(TTColors.text, BlendMode.srcIn),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Заглохли',
              textAlign: TextAlign.center,
              style: TTTextStyle.title,
            ),
            const SizedBox(height: 10),
            Text(
              'Схоже, немає інтернету. Перевірте зв’язок і заводьте знову',
              textAlign: TextAlign.center,
              style: TTTextStyle.subtitle.copyWith(
                fontSize: 16,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: isDarkAccent ? Colors.white : Colors.black,
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                shape: const StadiumBorder(),
                textStyle: TTTextStyle.title18.copyWith(fontSize: 17),
              ),
              child: const Text('Завести знову', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
