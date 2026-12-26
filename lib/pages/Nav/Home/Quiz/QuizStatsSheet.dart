import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Quiz/CarQuizDto.dart';
import '../../../../api/routs/car_quiz.dart';
import '../../../../components/TTLoadError.dart';
import '../../../../components/TTLoading.dart';
import '../../../../components/statistic/TTGoalCard.dart';
import '../../../../components/statistic/TTPodium.dart';
import '../../../../config/default.dart';
import 'QuizTable.dart';
import 'quiz_widgets.dart';

String _tries(int n) => quizCount(n, 'спроба', 'спроби', 'спроб');
String _times(int n) => quizCount(n, 'раз', 'рази', 'разів');

/// Статистика гри. Дані вантажаться лише коли панель відкрили.
Future<void> showQuizStatsSheet(BuildContext context) =>
    showQuizSheet(context, const QuizStatsSheet());

enum _Tab {
  month('Місяць'),
  me('Я'),
  records('Рекорди');

  final String title;

  const _Tab(this.title);
}

class QuizStatsSheet extends StatefulWidget {
  const QuizStatsSheet({super.key});

  @override
  State<QuizStatsSheet> createState() => _QuizStatsSheetState();
}

class _QuizStatsSheetState extends State<QuizStatsSheet> {
  QuizStatsDto? _stats;
  int? _myId;
  bool _hasError = false;
  _Tab _tab = _Tab.month;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_hasError) setState(() => _hasError = false);
    QuizStatsDto? stats;
    int? myId;
    try {
      myId = await UserStorage.getId();
      final res = await API_CAR_QUIZ_STATS(await UserStorage.getToken());
      if (res.statusCode == 200) {
        stats = QuizStatsDto.fromJson((jsonDecode(res.body)
            as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      }
    } catch (_) {
      // Мережа або парсинг: нижче покажемо помилку.
    }
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _myId = myId;
      _hasError = stats == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return Column(
      children: [
        const QuizSheetHeader('Статистика'),
        if (stats != null) _buildTabs(),
        Expanded(
          child: stats != null
              ? switch (_tab) {
                  _Tab.month => _buildMonth(stats),
                  _Tab.me => _buildPage(_buildMe(stats)),
                  _Tab.records => _buildPage(_buildRecords(stats)),
                }
              : _hasError
                  ? TTLoadError(onRetry: _load)
                  : const TTLoading(),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    Widget button(_Tab tab) {
      final isOn = _tab == tab;
      return Expanded(
        child: Semantics(
          button: true,
          selected: isOn,
          child: Material(
            color: isOn ? TTColors.input_focused : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _tab = tab),
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.title,
                    style: TTTextStyle.title18.copyWith(
                      fontSize: 15,
                      color: isOn ? null : TTColors.text_secondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(children: [for (final tab in _Tab.values) button(tab)]),
    );
  }

  /// Вкладка без таблиці.
  Widget _buildPage(List<Widget> children) => ListView(
        key: PageStorageKey(_tab),
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, MediaQuery.paddingOf(context).bottom + 24),
        children: children,
      );

  // Місяць

  Widget _buildMonth(QuizStatsDto stats) {
    final rows = stats.topPoints;
    return QuizTable(
      key: const PageStorageKey(_Tab.month),
      // Перші три місця вже на п'єдесталі.
      rows: rows.where((row) => row.place! > 3).toList(),
      format: quizPoints,
      myId: _myId,
      heroPrefix: 'quiz-month',
      header: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  'Ще ніхто не грав цього місяця',
                  textAlign: TextAlign.center,
                  style: TTTextStyle.subtitle,
                ),
              )
            else
              TTPodium([
                for (final place in const [1, 2, 3])
                  if (rows.any((row) => row.place == place))
                    _buildStep(
                        rows.where((row) => row.place == place).toList()),
              ]),
            _buildGoal(stats),
            const SizedBox(height: 12),
            _buildToday(stats),
            _buildMonthLinks(stats),
          ],
        ),
      ),
    );
  }

  TTPodiumStep _buildStep(List<QuizRowDto> rows) {
    final mine = rows.where((row) => row.user.id == _myId).firstOrNull;
    final row = mine ?? rows.first;
    return TTPodiumStep(
      place: row.place!,
      userName: row.user.name,
      imageUrl: row.user.profileImage,
      title: mine != null ? 'Ти' : row.user.name,
      value: quizPoints(row.value!),
      others: rows.length - 1,
      isMine: mine != null,
      onTap: () => rows.length == 1
          ? openQuizProfile(context, row.user)
          : _openTable('${row.place} місце', rows, quizPoints),
    );
  }

  Widget _buildGoal(QuizStatsDto stats) {
    final place = stats.myPlace;
    final points = stats.myPoints;
    final top = {
      for (final row in stats.topPoints)
        if (row.place! <= 3) row.place!: row.value!,
    };
    final leader = top[1] ?? 0;
    final tries = stats.topTries
        .where((row) => row.user.id == _myId)
        .map((row) => row.value!)
        .firstOrNull;

    return TTGoalCard(
      title: place == null
          ? 'Дай відповідь – і ти в таблиці місяця'
          // Перше місце з нулем балів — ще не перемога.
          : leader == 0
              ? 'Вгадай TT – і отримаєш перші бали'
              : goalTitle(
                  place: place, value: points, top: top, format: quizPoints),
      lines: [
        [
          quizPoints(points),
          if (tries != null) _tries(tries),
        ].join(' · '),
      ],
      progress: place == null || leader == 0
          ? null
          : (points / leader).clamp(0.0, 1.0),
      isFirst: place == 1,
    );
  }

  Widget _buildToday(QuizStatsDto stats) {
    final first = stats.firstToday;
    final guessed = stats.guessedToday;
    final subtitle = switch (stats) {
      _ when first != null && first.id == _myId => 'Перша відповідь твоя',
      _ when first != null => 'Перша відповідь: ${first.name}',
      _ when stats.answeredToday == 0 => 'Ще ніхто не відповів',
      _ when stats.correctToday == 0 => 'Ще ніхто не вгадав',
      _ => null,
    };
    return QuizCard(
      onTap: guessed.isEmpty
          ? null
          : () => _openTable(
                'Вгадали сьогодні',
                [for (final user in guessed) QuizRowDto(user: user)],
              ),
      child: Row(
        children: [
          for (final user in guessed.take(3))
            Align(
              alignment: Alignment.centerLeft,
              widthFactor: 0.75,
              child: QuizAvatar(user, radius: 18, heroPrefix: 'quiz-today'),
            ),
          if (guessed.isNotEmpty) const SizedBox(width: 21),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.answeredToday == 0
                      ? 'Сьогодні'
                      : 'Сьогодні вгадали ${stats.correctToday} з '
                          '${stats.answeredToday}',
                  style: TTTextStyle.title18.copyWith(fontSize: 16),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TTTextStyle.subtitle,
                  ),
              ],
            ),
          ),
          if (guessed.isNotEmpty) const _Chevron(),
        ],
      ),
    );
  }

  Widget _buildMonthLinks(QuizStatsDto stats) {
    final links = [
      if (stats.topTries.isNotEmpty) ('Найактивніші', stats.topTries, _tries),
      if (stats.lastMonth.isNotEmpty)
        ('Минулий місяць', stats.lastMonth, quizPoints),
    ];
    if (links.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          for (final (index, (title, rows, format)) in links.indexed) ...[
            if (index > 0) const SizedBox(width: 10),
            Expanded(
              child: QuizCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => _openTable(title, rows, format),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          style: TTTextStyle.title18.copyWith(fontSize: 15),
                        ),
                      ),
                    ),
                    const _Chevron(),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Я

  List<Widget> _buildMe(QuizStatsDto stats) => [
        QuizCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              _Accuracy(stats.myPercent),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Великий шрифт: зменшуємо замість переносу посеред слова.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        stats.myAnswered == 0
                            ? 'Ще жодної відповіді'
                            : 'Вгадано ${stats.myCorrect} з '
                                '${stats.myAnswered}',
                        style: TTTextStyle.title18.copyWith(fontSize: 20),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('за весь час', style: _noteStyle),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildStreak(stats),
        const SizedBox(height: 12),
        QuizCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final (index, (label, value)) in [
                ('Місце за місяць', '${stats.myPlace ?? '–'}'),
                ('Бали за місяць', '${stats.myPoints}'),
                ('Бали за весь час', '${stats.myTotalPoints}'),
                ('Перших відповідей', '${stats.myFirstCount}'),
              ].indexed)
                MergeSemantics(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 50),
                    decoration: index == 0
                        ? null
                        : const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: TTColors.input_focused),
                            ),
                          ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(label, style: _noteStyle),
                        ),
                        const SizedBox(width: 12),
                        Text(value, style: TTTextStyle.title18),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ];

  Widget _buildStreak(QuizStatsDto stats) {
    final streak = stats.myStreak;
    final best = stats.myBestStreak;
    final isRecord = streak > 0 && streak >= best;
    return QuizCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                color: streak > 0 ? _streakColor : TTColors.text_secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  streak > 0 ? 'Серія ${quizDays(streak)}' : 'Серії ще немає',
                  style: TTTextStyle.title18,
                ),
              ),
              if (best > 0 && !isRecord)
                Text('рекорд $best', style: _noteStyle),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: best > 0 ? (streak / best).clamp(0.0, 1.0) : 0,
              minHeight: 8,
              color: _streakColor,
              backgroundColor: TTColors.input_focused,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            streak == 0
                ? 'Відповідай щодня, щоб почати серію'
                : isRecord
                    ? 'Це твій рекорд. Не зупиняйся!'
                    : 'Ще ${quizDays(best - streak + 1)}, і буде новий рекорд',
            style: _noteStyle,
          ),
        ],
      ),
    );
  }

  // Рекорди

  List<Widget> _buildRecords(QuizStatsDto stats) {
    final records = [
      (
        'Найдовша серія',
        'Скільки днів поспіль грали',
        stats.bestStreaks,
        quizDays
      ),
      ('Найшвидші', 'Скільки разів вгадали першими', stats.mostFirst, _times),
    ].where((record) => record.$3.isNotEmpty);
    if (records.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Text(
            'Рекордів ще немає',
            textAlign: TextAlign.center,
            style: TTTextStyle.subtitle,
          ),
        ),
      ];
    }
    return [
      for (final (title, subtitle, rows, format) in records) ...[
        QuizCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => _openTable(title, rows, format),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: TTTextStyle.title18),
                            Text(subtitle, style: TTTextStyle.subtitle),
                          ],
                        ),
                      ),
                      const _Chevron(),
                    ],
                  ),
                ),
              ),
              for (final row in rows.take(3))
                QuizTableRow(
                  row: row,
                  format: format,
                  isMine: row.user.id == _myId,
                  heroPrefix: 'quiz-record-$title',
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  void _openTable(
    String title,
    List<QuizRowDto> rows, [
    String Function(int)? format,
  ]) {
    showQuizSheet(
      context,
      Column(
        children: [
          QuizSheetHeader(title),
          Expanded(
            child: QuizTable(
              rows: rows,
              format: format,
              myId: _myId,
              heroPrefix: 'quiz-table',
            ),
          ),
        ],
      ),
    );
  }
}

const _streakColor = Color(0xFFFF9D3D);

/// Світліший за звичайний підпис: на темній картці той ледь видно.
final _noteStyle =
    TTTextStyle.subtitle.copyWith(color: TTColors.text.withValues(alpha: 0.7));

/// Кільце з часткою правильних відповідей.
class _Accuracy extends StatelessWidget {
  final int percent;

  const _Accuracy(this.percent);

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: SizedBox.square(
          dimension: 116,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: percent / 100,
                strokeWidth: 10,
                strokeAlign: BorderSide.strokeAlignInside,
                strokeCap: percent > 0 ? StrokeCap.round : StrokeCap.butt,
                color: AccentColorCache.accentColor,
                backgroundColor: TTColors.input_focused,
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text('$percent%',
                          style: TTTextStyle.title.copyWith(fontSize: 28)),
                      const Text('влучність', style: TTTextStyle.caption),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(left: 8),
        child: Icon(Icons.chevron_right, color: TTColors.text_secondary),
      );
}
