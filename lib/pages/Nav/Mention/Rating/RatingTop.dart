import 'package:flutter/material.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../api/routs/Dto/Mention/MentionRatingDto.dart';
import '../../../../components/statistic/TTGoalCard.dart';
import '../../../../components/statistic/TTPodium.dart';
import '../../../../config/default.dart';
import 'rating_widgets.dart';

/// Натискання на місце: один — його профіль, кілька — рядки в списку.
typedef RatingPlaceTap = void Function(RatingPlaceDto place);

/// П'єдестал мисливців: 2, 1 і 3 місця.
class RatingPodium extends StatelessWidget {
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
  Widget build(BuildContext context) => TTPodium([
        for (final place in places)
          if (place.entries.isNotEmpty) _step(place),
      ]);

  TTPodiumStep _step(RatingPlaceDto place) {
    final me = place.entries.where((e) => e.user.id == myId).firstOrNull;
    final user = (me ?? place.entries.first).user;
    return TTPodiumStep(
      place: place.place,
      userName: user.name,
      imageUrl: user.profileImage,
      title: switch (place.isMine) {
        true when me != null => 'Ти',
        // Я серед тих, кого сервер не показав.
        true => 'Серед них ти',
        false => user.name,
      },
      value: '${place.value} авто',
      others: place.count - 1,
      isMine: place.isMine,
      onTap: () => onTap(place),
    );
  }
}

/// Мої цифри й мета: скільки авто до вищого місця.
class RatingGoal extends StatelessWidget {
  final MentionRatingDto rating;

  /// Прогорнути до свого рядка; null — мене в списку немає.
  final VoidCallback? onTap;

  const RatingGoal(this.rating, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final me = rating.me;
    final place = me.place;
    final top = {for (final row in rating.hunters) row.place: row.value};
    final leader = top[1] ?? 0;

    return TTGoalCard(
      title: place == null
          ? 'Одна фа-фа – і ти в рейтингу'
          : goalTitle(
              place: place,
              value: me.uniqueCars,
              top: top,
              format: (left) => '$left авто',
            ),
      lines: [
        if (me.sent > 0)
          '${me.sent} фа-фа · ${RatingKind.hunters.format(me.uniqueCars)}',
        'Зловили мене ${ratingTimes(me.received)}',
      ],
      progress: place == null || leader <= 0
          ? null
          : (me.uniqueCars / leader).clamp(0.0, 1.0),
      isFirst: place == 1,
      onTap: onTap,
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
