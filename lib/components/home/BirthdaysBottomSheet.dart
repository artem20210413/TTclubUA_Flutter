import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../Storage/Cache/DeviceInsetsCache.dart';
import '../../api/routs/Dto/User/BirthdayItemDto.dart';
import '../../config/default.dart';
import '../../pages/Nav/Mention/Profile.dart';
import '../TTNeumorphicBox.dart';
import '../card/UserAvatar.dart';

/// «Сьогодні», «Завтра» або «через N дн.».
String birthdayWhenLabel(BirthdayItemDto item) {
  if (item.isToday || item.daysUntil <= 0) return 'Сьогодні';
  if (item.daysUntil == 1) return 'Завтра';
  return 'через ${item.daysUntil} дн.';
}

/// Повний список іменинників тижня. Дані вже завантажені на головному,
/// тож повторного запиту немає.
Future<void> showBirthdaysBottomSheet(
  BuildContext context, {
  required List<BirthdayItemDto> items,
  required int total,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: TTColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => BirthdaysBottomSheet(items: items, total: total),
  );
}

class BirthdaysBottomSheet extends StatelessWidget {
  final List<BirthdayItemDto> items;
  final int total;

  const BirthdaysBottomSheet({
    super.key,
    required this.items,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: DeviceInsetsCache.viewPaddingBottom + 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: TTColors.text_secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child:
                  Text('Дні народження на тиждень', style: TTTextStyle.title18),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.6,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: items.length,
                itemBuilder: (context, index) =>
                    _BirthdayRow(item: items[index]),
              ),
            ),
            if (total > items.length)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Показано ${items.length} з $total',
                    style: TTTextStyle.caption),
              ),
          ],
        ),
      ),
    );
  }
}

class _BirthdayRow extends StatelessWidget {
  final BirthdayItemDto item;

  const _BirthdayRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TTNeumorphicBox(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        radius: 20,
        child: InkWell(
          onTap: () {
            final navigator = Navigator.of(context);
            navigator.pop();
            navigator.push(
              MaterialPageRoute(builder: (_) => Profile(id: item.id)),
            );
          },
          child: Row(
            children: [
              BirthdayAvatar(
                item: item,
                size: 46,
                heroPrefix: 'birthday-sheet',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TTTextStyle.title18.copyWith(
                    fontSize: 16,
                    color: item.isToday ? accent : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(item.birthday,
                      style: TTTextStyle.title18.copyWith(fontSize: 14)),
                  Text(
                    birthdayWhenLabel(item),
                    style: TTTextStyle.caption.copyWith(
                      color: item.isToday ? accent : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios,
                  color: TTColors.text_secondary, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// Аватар іменинника, що не відкриває фото. Кільце кольору картки, щоб
/// аватарки в ряду не зливались; у сьогоднішнього — акцентне кільце і торт.
class BirthdayAvatar extends StatelessWidget {
  final BirthdayItemDto item;
  final double size;

  /// Hero-теги мають бути унікальні на екрані: `'$heroPrefix-${item.id}'`.
  final String heroPrefix;

  const BirthdayAvatar({
    super.key,
    required this.item,
    required this.size,
    required this.heroPrefix,
  });

  static const double _ring = 2;
  static const double _gap = 1;

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    final badgeSize = size * 0.42;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(_gap),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: TTColors.card,
              border: Border.all(
                color: item.isToday ? accent : TTColors.card,
                width: _ring,
              ),
            ),
            child: UserAvatar(
              name: item.name,
              imageUrl: item.hasDefaultAvatar ? null : item.profileImage,
              radius: size / 2 - _ring - _gap,
              uniqueKey: '$heroPrefix-${item.id}',
              enableTap: false,
            ),
          ),
          if (item.isToday)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                padding: EdgeInsets.all(badgeSize * 0.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: TTColors.card,
                  border: Border.all(color: accent, width: 1.5),
                ),
                child: SvgPicture.asset(
                  'assets/svg/cake_outlined.svg',
                  colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
