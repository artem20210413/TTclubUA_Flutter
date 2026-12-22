import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../api/routs/Dto/User/BirthdayItemDto.dart';
import '../../config/default.dart';
import '../TTNeumorphicBox.dart';
import 'BirthdaysBottomSheet.dart';

/// Блок «Дні народження» на головному: ряд аватарок іменинників тижня.
/// Не влазять усі — N − 1 аватарок і «+K». Нажаття відкриває повний список.
/// [items] не порожній: порожній список Home не показує взагалі.
class BirthdaysStrip extends StatelessWidget {
  final List<BirthdayItemDto> items;

  /// Скільки іменинників усього; [items] може бути коротшим (бекенд віддає до 50).
  final int total;

  /// false (банер `birthdays` = inactive) — блок видно, але він не нажимається.
  final bool enabled;

  const BirthdaysStrip({
    super.key,
    required this.items,
    required this.total,
    this.enabled = true,
  });

  static const double _avatarSize = 40;
  static const double _overlap = 10;

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    final nearest = items.first;

    final box = TTNeumorphicBox(
      width: MediaQuery.sizeOf(context).width * 0.90,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Дні народження', style: TTTextStyle.title18),
                    const SizedBox(height: 4),
                    Text(
                      '${_nearestDay(nearest)} — ${nearest.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TTTextStyle.subtitle,
                    ),
                  ],
                ),
              ),
              if (enabled)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: SvgPicture.asset(
                    'assets/svg/arrow.svg',
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) => _avatarRow(constraints.maxWidth),
          ),
        ],
      ),
    );

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () =>
                showBirthdaysBottomSheet(context, items: items, total: total)
            : null,
        child: box,
      ),
    );
  }

  /// Для підпису про найближчого: «Сьогодні», «Завтра» або дата «24.12».
  String _nearestDay(BirthdayItemDto item) {
    if (item.isToday || item.daysUntil <= 0) return 'Сьогодні';
    if (item.daysUntil == 1) return 'Завтра';
    return item.birthday;
  }

  Widget _avatarRow(double maxWidth) {
    const step = _avatarSize - _overlap;
    final fits = maxWidth <= _avatarSize
        ? 1
        : ((maxWidth - _avatarSize) / step).floor() + 1;

    final count = math.max(total, items.length);
    final shown = count <= fits && items.length >= count
        ? count
        : math.min(items.length, math.max(1, fits - 1));
    final rest = count - shown;
    final slots = shown + (rest > 0 ? 1 : 0);

    return SizedBox(
      width: _avatarSize + (slots - 1) * step,
      height: _avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        // Справа наліво: найближчий іменинник лежить зверху стопки,
        // і значок торта в нього не перекривається сусідом.
        children: [
          for (var i = slots - 1; i >= 0; i--)
            Positioned(
              left: i * step,
              child: i < shown
                  ? BirthdayAvatar(
                      item: items[i],
                      size: _avatarSize,
                      heroPrefix: 'birthday-strip',
                    )
                  : _restBubble(rest),
            ),
        ],
      ),
    );
  }

  Widget _restBubble(int rest) {
    return Container(
      width: _avatarSize,
      height: _avatarSize,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: TTColors.input_focused,
        border: Border.all(color: TTColors.card, width: 2),
      ),
      child: FittedBox(
        child:
            Text('+$rest', style: TTTextStyle.title18.copyWith(fontSize: 13)),
      ),
    );
  }
}
