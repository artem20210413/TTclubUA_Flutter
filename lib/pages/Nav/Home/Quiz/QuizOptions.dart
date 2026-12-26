import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../api/routs/Dto/Quiz/CarQuizDto.dart';
import '../../../../components/TTLoading.dart';
import '../../../../components/card/UserAvatar.dart';
import '../../../../config/default.dart';

/// Варіанти відповіді в ряд. До відповіді в усіх ініціали: на аватарці часто
/// власне авто, і фото було б підказкою. Після відповіді кола перегортаються
/// на фото, власник більшає, а натискання на нього відкриває профіль.
class QuizOptions extends StatelessWidget {
  static const _maxWidth = 480.0;
  static const _nameGap = 10.0;
  static const _nameSize = 16.0;
  static const _duration = Duration(milliseconds: 350);
  static const _flipDuration = Duration(milliseconds: 600);

  /// Скільки місця на екрані.
  final double width;
  final List<QuizUserDto> options;

  /// null — ще не відповіли.
  final QuizResultDto? result;

  /// Обраний варіант, поки відповідь летить або чекає на повтор.
  final int? selectedId;
  final bool isSending;

  /// null — відповісти зараз не можна.
  final ValueChanged<int>? onAnswer;
  final ValueChanged<int> onOwnerTap;

  const QuizOptions({
    super.key,
    required this.width,
    required this.options,
    required this.result,
    required this.selectedId,
    required this.isSending,
    required this.onAnswer,
    required this.onOwnerTap,
  });

  static double _cellOf(double width) => math.min(width, _maxWidth) / 3;

  /// Місце під найбільшу аватарку: решта сторінки не стрибає.
  static double _avatarBox(double width) => math.min(_cellOf(width) - 6, 120);

  static double _lineHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(_nameSize) * 1.3;

  static double heightOf(BuildContext context, double width) =>
      _avatarBox(width) + _nameGap + _lineHeight(context) * 2;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final option in options)
            SizedBox(
              key: ValueKey(option.id),
              width: _cellOf(width),
              child: _buildOption(context, option, _avatarBox(width)),
            ),
        ],
      );

  Widget _buildOption(BuildContext context, QuizUserDto option, double box) {
    final result = this.result;
    final isSelected = option.id == (result?.selectedUserId ?? selectedId);
    // Власника могли видалити; тоді правильний варіант відомий, лише якщо
    // його обрали.
    final isRight = result != null &&
        (option.id == result.owner?.id || (isSelected && result.isCorrect));
    final isWrong = result != null && isSelected && !result.isCorrect;

    final onTap = switch (result) {
      null when onAnswer != null => () => onAnswer!(option.id),
      final result? when isRight && result.owner != null => () =>
          onOwnerTap(option.id),
      _ => null,
    };
    final opacity = switch (result) {
      _ when isRight => 1.0,
      null => onAnswer != null || isSelected ? 1.0 : 0.4,
      _ => isWrong ? 0.8 : 0.4,
    };
    final size = result == null
        ? box * 0.86
        : isRight
            ? box
            : box * 0.65;

    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        hint: isRight
            ? 'Власник авто'
            : isWrong
                ? 'Неправильна відповідь'
                : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          // Прямокутна пляма заважала б дивитись, як коло перегортається.
          splashColor: Colors.white10,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: AnimatedOpacity(
            opacity: opacity,
            duration: _duration,
            child: Column(
              children: [
                SizedBox(
                  height: box,
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: size),
                      duration: _duration,
                      curve: Curves.easeOutBack,
                      builder: (_, size, __) => _buildAvatar(option, size,
                          isSelected: isSelected,
                          isRight: isRight,
                          isWrong: isWrong),
                    ),
                  ),
                ),
                const SizedBox(height: _nameGap),
                _buildName(context, option.name,
                    isLink: isRight && onTap != null),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(
    QuizUserDto option,
    double size, {
    required bool isSelected,
    required bool isRight,
    required bool isWrong,
  }) {
    final isGuessed = isRight && result!.isCorrect;
    const inset = 5.0;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                width: isRight ? 3 : 2,
                color: isGuessed
                    ? TTColors.success
                    : isRight || isSelected
                        ? TTColors.text
                        : TTColors.text_secondary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(inset),
            // Ім'я читається під колом, ініціали озвучувати зайве.
            child: ExcludeSemantics(
              child: _buildFace(option, size - inset * 2),
            ),
          ),
          if (isSelected && isSending)
            const DecoratedBox(
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: Colors.black54),
              child: TTLoading(size: 40),
            ),
          if (isGuessed || isWrong)
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isGuessed ? TTColors.success : TTColors.text_secondary,
                  border: Border.all(color: TTColors.background, width: 2),
                ),
                child: Icon(isGuessed ? Icons.check : Icons.close,
                    size: 18, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFace(QuizUserDto option, double size) {
    // UserAvatar без фото має власний обідок: вийшло б два кола.
    final initials = CircleAvatar(
      backgroundColor: TTColors.input_focused,
      child: Text(
        _initialsOf(option.name),
        textScaler: TextScaler.noScaling,
        style: TTTextStyle.title.copyWith(fontSize: size * 0.36),
      ),
    );
    if (option.profileImage == null) return initials;

    return TweenAnimationBuilder<double>(
      // Уже відповіли раніше — фото одразу, без перегортання.
      tween: Tween(end: result == null ? 0 : 1),
      duration: result == null ? Duration.zero : _flipDuration,
      curve: Curves.easeInOut,
      builder: (_, turn, __) {
        final isPhoto = turn >= 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateY((isPhoto ? turn - 1 : turn) * math.pi),
          child: isPhoto
              // Той самий учасник є в профілі, тому Hero тут вимкнено.
              ? HeroMode(
                  enabled: false,
                  child: UserAvatar(
                    name: option.name,
                    imageUrl: option.profileImage,
                    radius: size / 2,
                    enableTap: false,
                  ),
                )
              : initials,
        );
      },
    );
  }

  /// «Олег Коваль» → «ОК».
  static String _initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) return '?';
    return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
  }

  /// Ім'я та прізвище окремими рядками; довгі зменшуються, а не рвуться.
  Widget _buildName(BuildContext context, String name, {required bool isLink}) {
    final words = name.trim().split(RegExp(r'\s+'));
    final lines = [words.first, words.skip(1).join(' ')];
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Column(
        children: [
          for (final (index, line) in lines.indexed)
            SizedBox(
              height: _lineHeight(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Text(line,
                          style: TTTextStyle.title18
                              .copyWith(fontSize: _nameSize)),
                      if (isLink && index == 0)
                        const Icon(Icons.chevron_right,
                            size: 18, color: TTColors.text),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
