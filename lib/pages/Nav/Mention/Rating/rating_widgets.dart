import 'package:flutter/material.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../api/routs/Dto/Mention/MentionRatingDto.dart';
import '../../../../components/card/UserAvatar.dart';
import '../../../../config/default.dart';
import '../../Home/Quiz/quiz_widgets.dart';
import '../Profile.dart';

/// Періоди рейтингу; [name] іде в запит.
enum RatingPeriod {
  month('Місяць', 'Авто місяця', 'Цього місяця ще ніхто не фафакав'),
  all('Весь час', 'Авто всіх часів', 'Ще ніхто не фафакав');

  final String title;
  final String topCarTitle;
  final String emptyText;

  const RatingPeriod(this.title, this.topCarTitle, this.emptyText);
}

enum RatingKind {
  hunters('Мисливці'),
  cars('Авто');

  final String title;

  const RatingKind(this.title);

  /// «4 різні авто» в мисливця, «4 рази» в авто.
  String format(int value) => switch (this) {
        hunters => quizCount(value, 'різне авто', 'різні авто', 'різних авто'),
        cars => ratingTimes(value),
      };
}

String ratingTimes(int n) => quizCount(n, 'раз', 'рази', 'разів');

void openRatingProfile(BuildContext context, RatingEntryDto entry) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Profile(id: entry.user.id)),
  );
}

/// Учасник буває на екрані двічі, тому Hero тут вимкнено.
class RatingAvatar extends StatelessWidget {
  final RatingEntryDto entry;
  final double radius;
  final Color? ring;

  const RatingAvatar(this.entry, {super.key, required this.radius, this.ring});

  @override
  Widget build(BuildContext context) {
    final avatar = HeroMode(
      enabled: false,
      child: UserAvatar(
        name: entry.user.name,
        imageUrl: entry.user.profileImage,
        radius: radius,
        enableTap: false,
      ),
    );
    final ring = this.ring;
    if (ring == null) return avatar;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2),
      ),
      child: avatar,
    );
  }
}

/// Фото авто на все відведене місце.
class RatingCarPhoto extends StatelessWidget {
  final RatingCarDto car;

  /// Ширина на екрані: більшим фото в пам'яті не тримаємо.
  final double width;

  const RatingCarPhoto(this.car, {super.key, required this.width});

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: TTColors.input_focused,
      child: Center(
        child: Icon(Icons.directions_car, color: TTColors.text_secondary),
      ),
    );
    if (car.imageUrl.isEmpty) return placeholder;
    return Image.network(
      car.imageUrl,
      fit: BoxFit.cover,
      // Запас на широкі фото: вони обрізаються з боків.
      cacheWidth:
          (width * MediaQuery.devicePixelRatioOf(context) * 1.5).round(),
      frameBuilder: (_, child, frame, isSync) => isSync || frame != null
          ? child
          : const ColoredBox(color: TTColors.input_focused),
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

/// Аватар мисливця або фото авто в рядку.
class RatingPicture extends StatelessWidget {
  final RatingEntryDto entry;

  const RatingPicture(this.entry, {super.key});

  @override
  Widget build(BuildContext context) => switch (entry.car) {
        null => RatingAvatar(entry, radius: 18),
        final car => ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 54,
              height: 38,
              child: RatingCarPhoto(car, width: 54),
            ),
          ),
      };
}

/// Рядок списку. Рядки одного місця злиті в одну картку з підписом зверху.
class RatingRow extends StatelessWidget {
  static const _radius = Radius.circular(18);

  final RatingKind kind;
  final RatingRowDto row;
  final bool isMine;
  final bool isFirstInPlace;
  final bool isLastInPlace;

  const RatingRow({
    super.key,
    required this.kind,
    required this.row,
    required this.isMine,
    required this.isFirstInPlace,
    required this.isLastInPlace,
  });

  /// Висоти сталі, щоб знати, куди гортати до потрібного місця.
  static double heightOf(BuildContext context) {
    final text = MediaQuery.textScalerOf(context).scale(16) * 2.3;
    return text + 16 < 54 ? 54 : text + 16;
  }

  static double titleHeightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) * 1.4 + 24;

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    final entry = row.entry;
    final car = entry.car;
    final radius = BorderRadius.vertical(
      top: isFirstInPlace ? _radius : Radius.zero,
      bottom: isLastInPlace ? _radius : Radius.zero,
    );

    final line = SizedBox(
      height: heightOf(context),
      child: Material(
        color: isMine
            ? Color.alphaBlend(
                accent.withValues(alpha: 0.16), TTColors.background)
            : Colors.black.withValues(alpha: 0.22),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => openRatingProfile(context, entry),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                RatingPicture(entry),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        car == null && isMine ? 'Ти' : entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TTTextStyle.title18.copyWith(
                          fontSize: 16,
                          color: isMine ? accent : null,
                        ),
                      ),
                      if (car != null)
                        Text(
                          isMine ? 'Твоє авто' : entry.user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TTTextStyle.caption,
                        ),
                    ],
                  ),
                ),
                if (row.total case final total?) ...[
                  const SizedBox(width: 8),
                  Text('$total фа-фа', style: TTTextStyle.subtitle),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (!isFirstInPlace) return line;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: titleHeightOf(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: '${row.place} місце',
                    style: TTTextStyle.title18.copyWith(fontSize: 16),
                  ),
                  TextSpan(text: '   ${kind.format(row.value)}'),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TTTextStyle.subtitle,
              ),
            ),
          ),
        ),
        line,
      ],
    );
  }
}
