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
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: TTColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => BirthdaysBottomSheet(items: items),
  );
}

class BirthdaysBottomSheet extends StatelessWidget {
  final List<BirthdayItemDto> items;

  const BirthdaysBottomSheet({
    super.key,
    required this.items,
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
                size: 50,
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

/// Аватар іменинника як у гаражі (звичайний [UserAvatar]), але без відкриття
/// фото. У сьогоднішнього — значок торта, як на картці авто в гаражі.
/// [cutout] — кільце кольору фону навколо, щоб аватарки в стопці не зливались.
class BirthdayAvatar extends StatelessWidget {
  final BirthdayItemDto item;

  /// Діаметр самого аватара.
  final double size;

  /// Hero-теги мають бути унікальні на екрані: `'$heroPrefix-${item.id}'`.
  final String heroPrefix;
  final double cutout;

  const BirthdayAvatar({
    super.key,
    required this.item,
    required this.size,
    required this.heroPrefix,
    this.cutout = 0,
  });

  @override
  Widget build(BuildContext context) {
    final outer = size + cutout * 2;
    final badgeSize = size * 0.4;

    return SizedBox(
      width: outer,
      height: outer,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: outer,
            height: outer,
            padding: EdgeInsets.all(cutout),
            decoration: cutout > 0
                ? const BoxDecoration(
                    shape: BoxShape.circle,
                    color: TTColors.background,
                  )
                : null,
            child: UserAvatar(
              name: item.name,
              imageUrl: item.hasDefaultAvatar ? null : item.profileImage,
              radius: size / 2,
              uniqueKey: '$heroPrefix-${item.id}',
              enableTap: false,
            ),
          ),
          if (item.isToday)
            Positioned(
              right: cutout - 2,
              bottom: cutout - 2,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                padding: EdgeInsets.all(badgeSize * 0.22),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: TTColors.card,
                  border: Border.all(color: TTColors.text, width: 1),
                ),
                child: SvgPicture.asset(
                  'assets/svg/cake_outlined.svg',
                  colorFilter:
                      const ColorFilter.mode(TTColors.text, BlendMode.srcIn),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
