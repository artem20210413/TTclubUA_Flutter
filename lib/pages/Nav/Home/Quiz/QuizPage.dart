import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Quiz/CarQuizDto.dart';
import '../../../../api/routs/car_quiz.dart';
import '../../../../components/TTLoadError.dart';
import '../../../../components/TTLoading.dart';
import '../../../../components/TTRefreshIndicator.dart';
import '../../../../components/generalModule.dart';
import '../../../../components/layout/TTScaffold.dart';
import '../../../../components/viewers/FullImageViewer.dart';
import '../../../../config/default.dart';
import '../../Mention/Profile.dart';
import 'QuizOptions.dart';
import 'QuizStatsSheet.dart';
import 'quiz_widgets.dart';

/// Гра «Чия це TT?»: фото клубного авто і троє учасників, одна спроба на день.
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
  static const _gap = 18.0;
  static const _side = 12.0;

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

  late final Timer _timer;

  /// Загадка, час якої вийшов і нову вже просили.
  int? _expiredId;

  bool get _hasSendError => _selectedId != null && !_isSending;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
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

  CarQuizDto _parse(String body) =>
      CarQuizDto.fromJson((jsonDecode(body) as Map<String, dynamic>)['data']
          as Map<String, dynamic>);

  void _show(CarQuizDto data) {
    setState(() {
      _data = data;
      _hasLoadError = false;
      if (!_isSending) _selectedId = null;
    });
    final url = data.quiz?.imageUrl;
    if (url != null && url != _photoUrl) _loadPhoto(url);
    // Щоб після відповіді кола перегорнулись одразу на фото, а не на порожнє.
    for (final option in data.quiz?.options ?? const <QuizUserDto>[]) {
      if (option.profileImage case final image?) {
        precacheImage(NetworkImage(image), context, onError: (_, __) {});
      }
    }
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
      _vibrate(isCorrect: data.quiz?.result?.isCorrect == true);
    } else if (status == 409 || status == 422 || status == 404) {
      // Загадка змінилась або такого варіанта вже немає. Спробу не витрачено.
      setState(() => _selectedId = null);
      MessageModule(
          context, message ?? 'Ця загадка вже закрита', MessageType.error);
      await _load();
    }
  }

  /// Навмисно м'яко: вгадав — два легкі поштовхи, не вгадав — один короткий.
  /// Системна «помилка» на iPhone — кілька різких ударів.
  static Future<void> _vibrate({required bool isCorrect}) async {
    if (!isCorrect) return HapticFeedback.mediumImpact();
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 120));
    HapticFeedback.lightImpact();
  }

  /// Раз на пів хвилини: оновлює «через 2 год 19 хв», а коли час вийшов,
  /// забирає нову загадку.
  void _tick() {
    final quiz = _data?.quiz;
    final closesAt = quiz?.closesAt;
    if (closesAt == null) return;
    // Обрана відповідь ще не дійшла: загадку з-під неї не міняємо. Годинник
    // телефона може поспішати, тож ту саму загадку просимо один раз.
    if (!closesAt.isAfter(DateTime.now()) &&
        _selectedId == null &&
        _expiredId != quiz!.id) {
      _expiredId = quiz.id;
      _load();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final streak = data?.me.streak ?? 0;
    return TTScaffold(
      // Із загадкою питання стоїть під фото.
      title: data?.quiz == null ? 'Чия це TT?' : null,
      toolbarHeight: 48,
      actions: data == null
          ? null
          : [
              if (streak > 0) _buildStreak(streak),
              IconButton(
                tooltip: 'Статистика',
                icon: const Icon(Icons.bar_chart_rounded,
                    color: TTColors.text, size: 26),
                onPressed: () => showQuizStatsSheet(context),
              ),
              const SizedBox(width: 4),
            ],
      body: data != null
          ? LayoutBuilder(
              builder: (context, constraints) => TTRefreshIndicator(
                accentColor: AccentColorCache.accentColor,
                onRefresh: _load,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    // Рахунок притиснутий до низу, коли місця вистачає.
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (data.quiz case final quiz?)
                            ..._buildQuiz(quiz, constraints)
                          else
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                  vertical: 64, horizontal: 16),
                              child: Text(
                                'Сьогодні загадки немає. Зазирніть завтра',
                                textAlign: TextAlign.center,
                                style: TTTextStyle.title18,
                              ),
                            ),
                          const Spacer(),
                          _buildFooter(data),
                        ],
                      ),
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

  Widget _buildStreak(int streak) => Center(
        child: Semantics(
          label: 'Серія: ${quizDays(streak)}',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department_rounded,
                    size: 18, color: Color(0xFFFF9D3D)),
                const SizedBox(width: 5),
                Text(quizDays(streak),
                    style: TTTextStyle.title18.copyWith(fontSize: 14)),
              ],
            ),
          ),
        ),
      );

  List<Widget> _buildQuiz(QuizDto quiz, BoxConstraints constraints) {
    final result = quiz.result;
    final canAnswer =
        result == null && _selectedId == null && _photo == _Photo.ready;
    return [
      _buildPhoto(quiz, _photoHeight(constraints)),
      const SizedBox(height: _gap),
      _buildTitle(quiz),
      const SizedBox(height: _gap),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: _side),
        child: QuizOptions(
          width: constraints.maxWidth - _side * 2,
          options: quiz.options,
          result: result,
          selectedId: _selectedId,
          isSending: _isSending,
          onAnswer: canAnswer ? _answer : null,
          onOwnerTap: (id) => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Profile(id: id)),
          ),
        ),
      ),
      if (_hasSendError && result == null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              Text(
                'Відповідь не надіслано. Спробу не втрачено.',
                textAlign: TextAlign.center,
                style: _noteStyle,
              ),
              const SizedBox(height: 10),
              QuizButton(
                text: 'Надіслати ще раз',
                onPressed: () => _answer(_selectedId!),
              ),
            ],
          ),
        ),
    ];
  }

  /// Світліший за звичайний підпис: правила й час мають читатися.
  static final _noteStyle = TTTextStyle.caption.copyWith(
    fontSize: 15,
    color: TTColors.text.withValues(alpha: 0.7),
  );

  double get _titleHeight => MediaQuery.textScalerOf(context).scale(56);

  /// 4:3 на всю ширину, але всі варіанти мають вміститися без прокрутки.
  double _photoHeight(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final available = constraints.maxHeight -
        MediaQuery.paddingOf(context).bottom -
        _titleHeight -
        QuizOptions.heightOf(context, width - _side * 2) -
        _gap * 2 -
        8;
    return math.max(_minPhotoHeight, math.min(width * 3 / 4, available));
  }

  Widget _buildPhoto(QuizDto quiz, double height) {
    return SizedBox(
      height: height,
      child: switch (_photo) {
        _Photo.loading => const TTLoading(),
        _Photo.failed => Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Фото не завантажилось',
                    textAlign: TextAlign.center,
                    style: _noteStyle,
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
    );
  }

  /// Питання й правила, а після відповіді — результат і авто. Висота
  /// однакова, щоб аватарки не стрибали.
  Widget _buildTitle(QuizDto quiz) {
    final result = quiz.result;
    final (title, note) = result == null
        ? (
            'Чия це TT?',
            'Одна спроба. Першому +${quiz.pointsFirst}, '
                'решті +${quiz.pointsCorrect}',
          )
        : (
            !result.isCorrect
                ? 'Не вгадано'
                : '${result.isFirst ? 'Найшвидша відповідь!' : 'Правильно!'} '
                    '+${quizPoints(result.points)}',
            [
              result.carTitle,
              result.licensePlate,
              if (!result.isCorrect) 'серія триває',
            ].where((s) => s != null && s.isNotEmpty).join(' · '),
          );

    return Container(
      height: _titleHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Semantics(
        liveRegion: result != null,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              Text(
                title,
                style: TTTextStyle.title.copyWith(
                  fontSize: 26,
                  height: 1.2,
                  color: result?.isCorrect == true ? TTColors.success : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(note, style: _noteStyle),
            ],
          ),
        ),
      ),
    );
  }

  /// Коли буде нова загадка і свій рахунок за місяць.
  Widget _buildFooter(CarQuizDto data) {
    final quiz = data.quiz;
    final result = quiz?.result;
    final me = data.me;
    final note = [
      if (result != null)
        'Вгадали ${result.correctCount} з ${result.answeredCount}',
      if (quiz?.closesAt case final closesAt?)
        'нова загадка ${quizTimeLeft(closesAt, DateTime.now())}',
    ].join(' · ');

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, _gap, 16, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        children: [
          if (note.isNotEmpty) ...[
            Text(
              note[0].toUpperCase() + note.substring(1),
              textAlign: TextAlign.center,
              style: _noteStyle,
            ),
            const SizedBox(height: 12),
          ],
          QuizCard(
            onTap: () => showQuizStatsSheet(context),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: quizPoints(me.points),
                        style: TTTextStyle.title18.copyWith(fontSize: 16),
                      ),
                      TextSpan(
                        text: me.place == null
                            ? ' за місяць'
                            : ' · ${me.place} місце за місяць',
                      ),
                    ]),
                    style: _noteStyle,
                  ),
                ),
                const Icon(Icons.chevron_right, color: TTColors.text_secondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
