import 'package:flutter/material.dart';

import '../Storage/Cache/AccentColorCache.dart';
import '../config/default.dart';

/// Не завантажилось: пояснення і «Повторити» замість нескінченного лоадера.
class TTLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const TTLoadError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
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
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(color: accent.withValues(alpha: 0.6)),
                shape: const StadiumBorder(),
                textStyle: TTTextStyle.title18.copyWith(fontSize: 17),
              ),
              child: const Text('Повторити'),
            ),
          ],
        ),
      ),
    );
  }
}
