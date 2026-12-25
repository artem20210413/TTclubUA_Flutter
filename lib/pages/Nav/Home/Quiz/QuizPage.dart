import 'dart:convert';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Quiz/CarQuizDto.dart';
import '../../../../api/routs/car_quiz.dart';
import '../../../../components/TTLoadError.dart';
import '../../../../components/TTLoading.dart';
import '../../../../components/TTRefreshIndicator.dart';
import '../../../../components/card/UserAvatar.dart';
import '../../../../components/generalModule.dart';
import '../../../../components/layout/TTScaffold.dart';
import '../../../../components/viewers/FullImageViewer.dart';
import '../../../../config/default.dart';
import '../../Mention/Profile.dart';
import 'QuizStatsSheet.dart';
import 'quiz_widgets.dart';

/// Гра «Чия це TT?»: фото клубного авто і три імені, одна спроба на день.
/// Правильну відповідь і бали знає лише сервер.
class QuizPage extends StatefulWidget {
  /// Звідки брати фото; у тестах — без мережі.
  final ImageProvider Function(String url) photoProvider;

  const QuizPage({super.key, this.photoProvider = _cachedPhoto});

  static ImageProvider _cachedPhoto(String url) =>
      CachedNetworkImageProvider(url);

  @override
  State<QuizPage> createState() => _QuizPageState();
}

enum _Photo { loading, ready, failed }

class _QuizPageState extends State<QuizPage> {
  static const _photoTimeout = Duration(seconds: 30);
  static const _minPhotoHeight = 180.0;
  static const _optionMinHeight = 56.0;
  static const _gap = 10.0;

  CarQuizDto? _data;
  bool _hasLoadError = false;

  /// Росте з кожним запитом загадки й кожною відповіддю: запізніла відповідь
  /// на оновлення не має перекрити свіжіший результат.
  int _version = 0;

  _Photo _photo = _Photo.loading;
  String? _photoUrl;

  /// Обраний варіант: летить на сервер або чекає на повтор.
  int? _selectedId;
  bool _isSending = false;

  bool get _hasSendError => _selectedId != null && !_isSending;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final version = ++_version;
    if (_hasLoadError) setState(() => _hasLoadError = false);

    CarQuizDto? data;
    try {
      final res = await API_CAR_QUIZ(await UserStorage.getToken());
      if (res.statusCode == 200) data = _parse(res.body);
    } catch (_) {
      // Мережа або парсинг: нижче покажемо помилку.
    }
    if (!mounted || version != _version) return;

    if (data != null) {
      _show(data);
    } else if (_data == null) {
      setState(() => _hasLoadError = true);
    } else {
      MessageModule(context, 'Не вдалося оновити', MessageType.error);
    }
  }

  CarQuizDto _parse(String body) => CarQuizDto.fromJson(
      (jsonDecode(body) as Map<String, dynamic>)['data']
          as Map<String, dynamic>);

  void _show(CarQuizDto data) {
    setState(() {
      _data = data;
      _hasLoadError = false;
      if (!_isSending) _selectedId = null;
    });
    final url = data.quiz?.imageUrl;
    if (url != null && url != _photoUrl) _loadPhoto(url);
  }

  /// Поки фото немає на екрані, відповідати не можна.
  Future<void> _loadPhoto(String url) async {
    setState(() {
      _photoUrl = url;
      _photo = _Photo.loading;
    });

    var isReady = url.isNotEmpty;
    if (isReady) {
      try {
        await precacheImage(
          widget.photoProvider(url),
          context,
          onError: (_, __) => isReady = false,
        ).timeout(_photoTimeout);
      } catch (_) {
        isReady = false;
      }
    }
    if (!mounted || url != _photoUrl) return;
    setState(() => _photo = isReady ? _Photo.ready : _Photo.failed);
  }

  Future<void> _retryPhoto() async {
    final url = _photoUrl!;
    setState(() => _photo = _Photo.loading);
    await widget.photoProvider(url).evict();
    if (mounted && url == _photoUrl) await _loadPhoto(url);
  }

  Future<void> _answer(int userId) async {
    final quiz = _data?.quiz;
    if (_isSending || quiz == null || quiz.result != null) return;
    _version++;
    setState(() {
      _selectedId = userId;
      _isSending = true;
    });

    CarQuizDto? data;
    int? status;
    String? message;
    try {
      final res = await API_CAR_QUIZ_ANSWER(
        await UserStorage.getToken(),
        quizId: quiz.id,
        userId: userId,
      );
      status = res.statusCode;
      if (status == 200) {
        data = _parse(res.body);
      } else if (status == 409 || status == 422) {
        message = (jsonDecode(res.body) as Map)['message']?.toString();
      }
    } catch (_) {
      // Мережа або парсинг: варіант лишається обраним, можна надіслати ще раз.
    }
    if (!mounted) return;
    setState(() => _isSending = false);

    if (data != null) {
      _version++;
      _show(data);
      final isCorrect = data.quiz?.result?.isCorrect == true;
      isCorrect ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    } else if (status == 409 || status == 422 || status == 404) {
      // Загадка змінилась або такого варіанта вже немає. Спробу не витрачено.
      setState(() => _selectedId = null);
      MessageModule(
          context, message ?? 'Ця загадка вже закрита', MessageType.error);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return TTScaffold(
      title: 'Чия це TT?',
      body: data != null
          ? LayoutBuilder(
              builder: (context, constraints) => TTRefreshIndicator(
                accentColor: AccentColorCache.accentColor,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(
                      16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    if (data.quiz case final quiz?)
                      ..._buildQuiz(quiz, constraints)
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64),
                        child: Text(
                          'Сьогодні загадки немає. Зазирніть завтра',
                          textAlign: TextAlign.center,
                          style: TTTextStyle.title18,
                        ),
                      ),
                    const SizedBox(height: 16),
                    QuizNumbers([
                      ('${data.me.points}', 'Бали'),
                      ('${data.me.place ?? '–'}', 'Місце'),
                      ('${data.me.streak}', 'Серія'),
                    ]),
                    const SizedBox(height: 12),
                    QuizButton(
                      text: 'Статистика',
                      onPressed: () => showQuizStatsSheet(context),
                    ),
                  ],
                ),
              ),
            )
          : _hasLoadError
              ? TTLoadError(onRetry: _load)
              : const TTLoading(),
    );
  }

  List<Widget> _buildQuiz(QuizDto quiz, BoxConstraints constraints) {
    final result = quiz.result;
    return [
      _buildPhoto(quiz, _photoHeight(quiz, constraints)),
      const SizedBox(height: 12),
      // Однакова висота до й після відповіді, щоб кнопки не стрибали.
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: _textHeight),
        child: Center(
          child: result != null ? _buildSummary(result) : _buildRules(quiz),
        ),
      ),
      for (final option in quiz.options) ...[
        const SizedBox(height: _gap),
        _buildOption(option, quiz),
      ],
      if (_hasSendError && result == null) ...[
        const SizedBox(height: 14),
        const Text(
          'Відповідь не надіслано. Спробу не втрачено.',
          textAlign: TextAlign.center,
          style: TTTextStyle.subtitle,
        ),
        const SizedBox(height: 10),
        QuizButton(
          text: 'Надіслати ще раз',
          onPressed: () => _answer(_selectedId!),
        ),
      ],
      if (result?.owner case final owner?) ...[
        const SizedBox(height: 14),
        _buildOwner(owner, result!),
      ],
      const SizedBox(height: 12),
      Text(
        [
          if (result != null)
            'Вгадали ${result.correctCount} з ${result.answeredCount}',
          if (quiz.closesAt case final closesAt?)
            'Нова загадка о ${DateFormat('HH:mm').format(closesAt)}',
        ].join(' · '),
        textAlign: TextAlign.center,
        style: TTTextStyle.subtitle,
      ),
    ];
  }

  /// Два рядки пояснення або підсумку.
  double get _textHeight => MediaQuery.textScalerOf(context).scale(14) * 2.9;

  /// 4:3, але фото й усі варіанти мають вміститися без прокрутки.
  double _photoHeight(QuizDto quiz, BoxConstraints constraints) {
    final scaler = MediaQuery.textScalerOf(context);
    final option = math.max(_optionMinHeight, scaler.scale(17) * 1.3 + 24);
    final rest = 8 + 12 + _textHeight + quiz.options.length * (_gap + option);
    final available = constraints.maxHeight -
        MediaQuery.paddingOf(context).bottom -
        rest -
        8;
    return math.max(
      _minPhotoHeight,
      math.min((constraints.maxWidth - 32) * 3 / 4, available),
    );
  }

  Widget _buildPhoto(QuizDto quiz, double height) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height,
        color: Colors.black,
        child: switch (_photo) {
          _Photo.loading => const TTLoading(),
          _Photo.failed => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Фото не завантажилось',
                      textAlign: TextAlign.center,
                      style: TTTextStyle.subtitle,
                    ),
                    const SizedBox(height: 12),
                    QuizButton(
                      text: 'Завантажити ще раз',
                      onPressed: _retryPhoto,
                    ),
                  ],
                ),
              ),
            ),
          _Photo.ready => GestureDetector(
              onTap: quiz.result == null
                  ? null
                  : () => FullImageViewer.show(context, quiz.imageUrl),
              child: Image(
                image: widget.photoProvider(quiz.imageUrl),
                fit: BoxFit.contain,
                width: double.infinity,
                gaplessPlayback: true,
                semanticLabel: 'Фото авто',
              ),
            ),
        },
      ),
    );
  }

  Widget _buildRules(QuizDto quiz) => Text(
        'Одна спроба на день. Перша правильна відповідь – '
        // Нерозривний пробіл: «3 бали» лишається в одному рядку.
        '${quizPoints(quiz.pointsFirst).replaceAll(' ', '\u00A0')}, '
        'решта по ${quiz.pointsCorrect}',
        textAlign: TextAlign.center,
        style: TTTextStyle.subtitle,
      );

  Widget _buildSummary(QuizResultDto result) {
    final text = !result.isCorrect
        ? 'Не цього разу, але серія триває'
        : '${result.isFirst ? 'Найшвидша відповідь!' : 'Правильно!'} '
            '+${quizPoints(result.points)}';
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TTTextStyle.title18.copyWith(
          color: result.isCorrect ? TTColors.success : null,
        ),
      ),
    );
  }

  Widget _buildOption(QuizOptionDto option, QuizDto quiz) {
    final result = quiz.result;
    final isSelected = option.id == (result?.selectedUserId ?? _selectedId);
    // Власника могли видалити; тоді правильний варіант відомий, лише якщо
    // його обрали.
    final isRight = result != null &&
        (option.id == result.owner?.id || (isSelected && result.isCorrect));
    final isWrong = result != null && isSelected && !result.isCorrect;
    final color = isRight
        ? TTColors.success
        : isWrong
            ? TTColors.danger
            : null;
    final canTap =
        result == null && _selectedId == null && _photo == _Photo.ready;
    final isDimmed = !canTap && !isSelected && color == null;

    return Semantics(
      button: true,
      enabled: canTap,
      hint: isRight
          ? 'Правильна відповідь'
          : isWrong
              ? 'Неправильна відповідь'
              : null,
      child: Material(
        color: color?.withValues(alpha: 0.17) ?? Colors.black.withValues(alpha: 0.3),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: color ??
                (isSelected
                    ? AccentColorCache.accentColor
                    : TTColors.input_focused),
          ),
        ),
        child: InkWell(
          onTap: canTap ? () => _answer(option.id) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _optionMinHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const SizedBox(width: 32),
                  Expanded(
                    child: Text(
                      option.name,
                      textAlign: TextAlign.center,
                      style: TTTextStyle.title18.copyWith(
                        fontSize: 17,
                        color: isDimmed ? TTColors.text_secondary : null,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 32,
                    child: color != null
                        ? Icon(isRight ? Icons.check : Icons.close,
                            color: color.withValues(alpha: 1))
                        : isSelected && _isSending
                            ? const TTLoading(size: 32)
                            : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOwner(QuizUserDto owner, QuizResultDto result) {
    final car = [result.carTitle, result.licensePlate]
        .where((s) => s != null && s.isNotEmpty)
        .join(' · ');
    return QuizCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => Profile(id: owner.id)),
      ),
      child: Row(
        children: [
          UserAvatar(
            name: owner.name,
            imageUrl: owner.profileImage,
            radius: 23,
            enableTap: false,
            uniqueKey: 'quiz-owner-${owner.id}',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(owner.name,
                    style: TTTextStyle.title18.copyWith(fontSize: 17)),
                if (car.isNotEmpty) Text(car, style: TTTextStyle.subtitle),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AccentColorCache.accentColor),
        ],
      ),
    );
  }
}
