import 'package:flutter/material.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../api/routs/Dto/Mention/MentionRatingDto.dart';
import '../../../../config/default.dart';
import 'rating_widgets.dart';

/// Натискання на місце: один — його профіль, кілька — рядки в списку.
typedef RatingPlaceTap = void Function(RatingPlaceDto place);

/// П'єдестал мисливців: 2, 1 і 3 місця.
class RatingPodium extends StatelessWidget {
  static const _medals = [
    Color(0xFFE9C14B),
    Color(0xFFB9C0C8),
    Color(0xFFC08552),
  ];
  static const _heights = [86.0, 62.0, 44.0];

  final List<RatingPlaceDto> places;
  final int? myId;
  final RatingPlaceTap onTap;

  const RatingPodium({
    super.key,
    required this.places,
    required this.myId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final number in const [2, 1, 3])
            Expanded(
              child: switch (
                  places.where((place) => place.place == number).firstOrNull) {
                final place? when place.entries.isNotEmpty =>
                  _buildStep(context, place),
                _ => const SizedBox.shrink(),
              },
            ),
        ],
      );

  Widget _buildStep(BuildContext context, RatingPlaceDto place) {
    final accent = AccentColorCache.accentColor;
    final medal = _medals[place.place - 1];
    final isFirst = place.place == 1;
    final others = place.count - 1;
    final me = place.entries.where((e) => e.user.id == myId).firstOrNull;
    final radius = isFirst ? 36.0 : 24.0;
    final ring = place.isMine
        ? accent
        : isFirst
            ? medal
            : TTColors.background;

    return Semantics(
      button: true,
      label: '${place.place} місце',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(place),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  RatingAvatar(me ?? place.entries.first,
                      radius: radius, ring: ring),
                  if (others > 0)
                    Align(widthFactor: 0.65, child: _More(others)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                switch (place.isMine) {
                  true when me != null => 'Ти',
                  // Я серед тих, кого сервер не показав.
                  true => 'Серед них ти',
                  false => place.entries.first.title,
                },
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TTTextStyle.title18.copyWith(
                  fontSize: 15,
                  color: place.isMine ? accent : null,
                ),
              ),
            ),
            Text(
              '${place.value} авто',
              maxLines: 1,
              style: TTTextStyle.caption.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 8),
            _buildPedestal(place.place, medal),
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

/// Мої цифри й мета: скільки авто до вищого місця.
class RatingGoal extends StatelessWidget {
  static const _names = ['першого', 'другого', 'третього'];

  final MentionRatingDto rating;

  /// Прогорнути до свого рядка; null — мене в списку немає.
  final VoidCallback? onTap;

  const RatingGoal(this.rating, {super.key, this.onTap});

  String get _title {
    final me = rating.me;
    final place = me.place;
    if (place == null) return 'Одна фа-фа – і ти в рейтингу';
    if (place == 1) return 'Ти на першому місці';

    // Сервер віддає лише три перші місця: далеким від них ціль — третє.
    final target = place > 4 ? 3 : place - 1;
    final goal = rating.hunters.where((row) => row.place == target).firstOrNull;
    final left = goal == null ? 0 : goal.value - me.uniqueCars;
    if (left <= 0) return 'Твоє місце – $place';
    final text = 'ще $left авто до ${_names[target - 1]} місця';
    return place > 3 ? '$place місце, $text' : 'Ще${text.substring(2)}';
  }

  /// Моя частка від результату першого місця; null — порівнювати нічого.
  double? get _progress {
    final leader =
        rating.hunters.where((row) => row.place == 1).firstOrNull?.value ?? 0;
    if (rating.me.place == null || leader <= 0) return null;
    return (rating.me.uniqueCars / leader).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    final me = rating.me;
    final progress = _progress;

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
                    key: const ValueKey('rating-progress'),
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
                  Expanded(child: _buildText(me)),
                  if (progress != null && me.place != 1) ...[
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

  Widget _buildText(MentionRatingMeDto me) {
    // Світліший за звичайний підпис: під ним кольорова смужка.
    final style = TTTextStyle.caption.copyWith(
      fontSize: 13,
      height: 1.35,
      color: TTColors.text.withValues(alpha: 0.7),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_title, style: TTTextStyle.title18.copyWith(fontSize: 16)),
        const SizedBox(height: 3),
        if (me.sent > 0)
          Text(
            '${me.sent} фа-фа · ${RatingKind.hunters.format(me.uniqueCars)}',
            style: style,
          ),
        Text('Зловили мене ${ratingTimes(me.received)}', style: style),
      ],
    );
  }
}

/// Найпомітніші авто: перше місце великим фото, друге й третє під ним.
class RatingTopCars extends StatelessWidget {
  static const _gap = 10.0;

  final List<RatingPlaceDto> places;
  final RatingPeriod period;
  final RatingPlaceTap onTap;

  const RatingTopCars({
    super.key,
    required this.places,
    required this.period,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shown = places.where((place) => place.entries.isNotEmpty).toList();
    if (shown.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final half = (width - _gap) / 2;
        return Column(
          children: [
            _card(shown.first,
                width: width,
                height: width * 0.66,
                radius: 24,
                child: _buildFirst(shown.first)),
            if (shown.length > 1) ...[
              const SizedBox(height: _gap),
              Row(
                children: [
                  for (final (index, place) in shown.skip(1).take(2).indexed)
                    Padding(
                      padding: EdgeInsets.only(left: index == 0 ? 0 : _gap),
                      child: _card(place,
                          width: half,
                          height: half * 0.66,
                          radius: 18,
                          child: _buildSmall(place)),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _card(
    RatingPlaceDto place, {
    required double width,
    required double height,
    required double radius,
    required Widget child,
  }) {
    final shape = BorderRadius.circular(radius);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => onTap(place),
        child: Container(
          width: width,
          height: height,
          foregroundDecoration: place.isMine
              ? BoxDecoration(
                  borderRadius: shape,
                  border:
                      Border.all(color: AccentColorCache.accentColor, width: 2),
                )
              : null,
          child: ClipRRect(
            borderRadius: shape,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RatingCarPhoto(place.entries.first.car!, width: width),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(0, -0.1),
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black],
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFirst(RatingPlaceDto place) {
    final accent = AccentColorCache.accentColor;
    final onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? Colors.white
            : Colors.black;
    final entry = place.entries.first;
    final car = entry.car!;
    final others = place.count - 1;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              period.topCarTitle,
              style:
                  TTTextStyle.title18.copyWith(fontSize: 14, color: onAccent),
            ),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          if (car.plate case final plate?) _Plate(plate),
                          if (others > 0)
                            Text(
                              '  +$others',
                              style: TTTextStyle.title18.copyWith(fontSize: 16),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${car.name} · ${entry.user.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TTTextStyle.caption
                          .copyWith(fontSize: 13, color: TTColors.text),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${place.value}',
                    style: TTTextStyle.title
                        .copyWith(fontSize: 32, height: 1.1, color: accent),
                  ),
                  Text(
                    '${ratingTimes(place.value).split(' ').last} зловили',
                    style: TTTextStyle.caption.copyWith(color: TTColors.text),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmall(RatingPlaceDto place) {
    final others = place.count - 1;
    return Padding(
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.black87,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${place.place}',
              textScaler: TextScaler.noScaling,
              style: TTTextStyle.title18.copyWith(fontSize: 14),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${place.entries.first.title}${others > 0 ? ' +$others' : ''}',
                    style: TTTextStyle.title18.copyWith(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                ratingTimes(place.value),
                style: TTTextStyle.caption.copyWith(color: TTColors.text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Номерний знак.
class _Plate extends StatelessWidget {
  final String text;

  const _Plate(this.text);

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border:
                Border(left: BorderSide(color: Color(0xFF1557C0), width: 8)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          child: Text(
            text,
            style: TTTextStyle.title18.copyWith(
              fontSize: 15,
              letterSpacing: 0.6,
              color: Colors.black,
            ),
          ),
        ),
      );
}
