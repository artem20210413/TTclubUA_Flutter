import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Quiz/CarQuizDto.dart';
import '../../../../api/routs/car_quiz.dart';
import '../../../../components/TTLoadError.dart';
import '../../../../components/TTLoading.dart';
import '../../../../components/card/UserAvatar.dart';
import '../../../../config/default.dart';
import '../../Mention/Profile.dart';
import 'quiz_widgets.dart';

String _tries(int n) => quizCount(n, 'спроба', 'спроби', 'спроб');
String _days(int n) => quizCount(n, 'день', 'дні', 'днів');
String _times(int n) => quizCount(n, 'раз', 'рази', 'разів');

/// Статистика гри. Дані вантажаться лише коли панель відкрили.
Future<void> showQuizStatsSheet(BuildContext context) =>
    _showSheet(context, const QuizStatsSheet());

Future<void> _showSheet(BuildContext context, Widget child) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: TTColors.background_gradient_2,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FractionallySizedBox(heightFactor: 0.94, child: child),
  );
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
  bool _byTries = false;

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
        const _SheetHeader('Статистика'),
        Expanded(
          child: stats != null
              ? _buildStats(stats)
              : _hasError
                  ? TTLoadError(onRetry: _load)
                  : const TTLoading(),
        ),
      ],
    );
  }

  Widget _buildStats(QuizStatsDto stats) {
    final month = _byTries ? stats.topTries : stats.topPoints;
    return _TableScroll(
      rows: month,
      format: _byTries ? _tries : quizPoints,
      myId: _myId,
      heroPrefix: 'quiz-month',
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Section('Сьогодні'),
          _buildToday(stats),
          if (stats.bestStreaks.isNotEmpty || stats.mostFirst.isNotEmpty) ...[
            const _Section('Рекорди'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child:
                      _buildRecord('Найдовша серія', stats.bestStreaks, _days),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildRecord('Найшвидші', stats.mostFirst, _times),
                ),
              ],
            ),
          ],
          const _Section('Моя статистика'),
          QuizNumbers([
            ('${stats.myPoints}', 'Бали за місяць'),
            ('${stats.myPlace ?? '–'}', 'Місце за місяць'),
          ]),
          const SizedBox(height: 10),
          QuizNumbers([
            ('${stats.myTotalPoints}', 'Бали за весь час'),
            ('${stats.myFirstCount}', 'Перших відповідей'),
          ]),
          const SizedBox(height: 10),
          QuizNumbers([
            ('${stats.myCorrect}', 'Вгадано'),
            ('${stats.myPercent}%', 'Правильних'),
            ('${stats.myStreak}', 'Серія'),
            ('${stats.myBestStreak}', 'Найкраща'),
          ]),
          const _Section('Місяць'),
          _buildSwitch(),
          const SizedBox(height: 8),
          if (month.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Ще ніхто не грав цього місяця',
                textAlign: TextAlign.center,
                style: TTTextStyle.subtitle,
              ),
            ),
        ],
      ),
      footer: stats.lastMonth.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Section('Минулий місяць'),
                for (final row in stats.lastMonth.where((r) => r.place! <= 3))
                  _TableRow(
                    row: row,
                    format: quizPoints,
                    isMine: row.user.id == _myId,
                    heroPrefix: 'quiz-last',
                  ),
                const SizedBox(height: 8),
                QuizButton(
                  text: 'Уся таблиця',
                  onPressed: () =>
                      _openTable('Минулий місяць', stats.lastMonth, quizPoints),
                ),
              ],
            ),
    );
  }

  Widget _buildToday(QuizStatsDto stats) {
    final first = stats.firstToday;
    final others =
        stats.guessedToday.where((user) => user.id != first?.id).toList();
    final total = 'Вгадали ${stats.correctToday} з ${stats.answeredToday}';

    if (stats.guessedToday.isEmpty) {
      return QuizCard(
        child: Text(
          stats.answeredToday == 0
              ? 'Ще ніхто не відповів'
              : 'Ще ніхто не вгадав. $total',
          textAlign: TextAlign.center,
          style: TTTextStyle.subtitle,
        ),
      );
    }
    return QuizCard(
      onTap: () => _openTable(
        'Вгадали сьогодні',
        [for (final user in stats.guessedToday) QuizRowDto(user: user)],
      ),
      child: Row(
        children: [
          if (first != null) ...[
            _Avatar(first, radius: 22, heroPrefix: 'quiz-first'),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (first != null) ...[
                  Text(
                    first.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TTTextStyle.title18.copyWith(fontSize: 17),
                  ),
                  const Text('Перша правильна відповідь', style: TTTextStyle.subtitle),
                ],
                Text(total, style: TTTextStyle.subtitle),
              ],
            ),
          ),
          for (final user in others.take(3))
            Align(
              widthFactor: 0.7,
              child: _Avatar(user, radius: 15, heroPrefix: 'quiz-today'),
            ),
          if (others.length > 3)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text('+${others.length - 3}', style: TTTextStyle.subtitle),
            ),
        ],
      ),
    );
  }

  /// Лідер великим; за однакових чисел лідерів кілька — показуємо першого
  /// й скільки ще.
  Widget _buildRecord(
    String title,
    List<QuizRowDto> rows,
    String Function(int) format,
  ) {
    final leader = rows.firstOrNull;
    final sharing = rows.where((row) => row.place == 1).length - 1;
    return QuizCard(
      onTap: leader == null ? null : () => _openTable(title, rows, format),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leader != null) ...[
            Center(
              child: _Avatar(leader.user,
                  radius: 26, heroPrefix: 'quiz-record-$title'),
            ),
            const SizedBox(height: 8),
            Text(
              sharing > 0
                  ? '${leader.user.name} і ще $sharing'
                  : leader.user.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TTTextStyle.title18.copyWith(fontSize: 16),
            ),
          ],
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              leader == null ? '–' : format(leader.value!),
              style: TTTextStyle.title
                  .copyWith(color: AccentColorCache.accentColor),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(title, style: TTTextStyle.subtitle),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitch() {
    Widget tab(String text, bool byTries) {
      final isOn = _byTries == byTries;
      return Expanded(
        child: Semantics(
          selected: isOn,
          child: Material(
            color: isOn ? TTColors.input_focused : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => setState(() => _byTries = byTries),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        tab('Переможці', false),
        tab('Найактивніші', true),
      ]),
    );
  }

  void _openTable(
    String title,
    List<QuizRowDto> rows, [
    String Function(int)? format,
  ]) {
    _showSheet(
      context,
      Column(
        children: [
          _SheetHeader(title),
          Expanded(
            child: _TableScroll(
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

/// Прокрутка з таблицею: рядки будуються ліниво, свій закріплений знизу, поки
/// таблиця на екрані, а його самого не видно.
class _TableScroll extends StatefulWidget {
  final List<QuizRowDto> rows;

  /// Число з одиницею: «3 бали», «1 спроба». null — рядки без чисел.
  final String Function(int)? format;
  final int? myId;
  final String heroPrefix;
  final Widget? header;
  final Widget? footer;

  const _TableScroll({
    required this.rows,
    required this.format,
    required this.myId,
    required this.heroPrefix,
    this.header,
    this.footer,
  });

  @override
  State<_TableScroll> createState() => _TableScrollState();
}

class _TableScrollState extends State<_TableScroll> {
  final _controller = ScrollController();
  final _headerKey = GlobalKey();
  bool _isMinePinned = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updatePinned);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _myIndex =>
      widget.rows.indexWhere((row) => row.user.id == widget.myId);

  void _updatePinned() {
    if (!mounted || !_controller.hasClients) return;
    final header = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    if (header == null) return;

    final rowHeight = _TableRow.heightOf(context);
    final tableTop =
        RenderAbstractViewport.of(header).getOffsetToReveal(header, 0).offset +
            header.size.height;
    final mineTop = tableTop + _myIndex * rowHeight;
    final top = _controller.offset;
    final bottom = top + _controller.position.viewportDimension;

    final isTableVisible = tableTop + rowHeight <= bottom &&
        tableTop + widget.rows.length * rowHeight > top;
    final isMineVisible = mineTop >= top && mineTop + rowHeight <= bottom;
    final isPinned = _myIndex >= 0 && isTableVisible && !isMineVisible;
    if (isPinned != _isMinePinned) setState(() => _isMinePinned = isPinned);
  }

  @override
  Widget build(BuildContext context) {
    // Дані, перемикач або розмір екрана змінились — перерахувати після кадру.
    WidgetsBinding.instance.addPostFrameCallback((_) => _updatePinned());
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: KeyedSubtree(
                  key: _headerKey,
                  child: widget.header ?? const SizedBox(height: 4),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverFixedExtentList.builder(
                itemExtent: _TableRow.heightOf(context),
                itemCount: widget.rows.length,
                itemBuilder: (_, index) => _TableRow(
                  row: widget.rows[index],
                  format: widget.format,
                  isMine: index == _myIndex,
                  heroPrefix: widget.heroPrefix,
                ),
              ),
            ),
            SliverPadding(
              // Місце під закріплений рядок, щоб він не ховав кінець списку.
              padding: EdgeInsets.fromLTRB(
                  16, 0, 16, bottomInset + 24 + _TableRow.heightOf(context)),
              sliver: SliverToBoxAdapter(child: widget.footer),
            ),
          ],
        ),
        if (_isMinePinned)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: TTColors.background_gradient_2,
              padding: EdgeInsets.fromLTRB(16, 6, 16, bottomInset + 6),
              child: _TableRow(
                key: const ValueKey('quiz-my-pinned-row'),
                row: widget.rows[_myIndex],
                format: widget.format,
                isMine: true,
                heroPrefix: '${widget.heroPrefix}-pinned',
              ),
            ),
          ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  final QuizRowDto row;
  final String Function(int)? format;
  final bool isMine;
  final String heroPrefix;

  const _TableRow({
    super.key,
    required this.row,
    required this.format,
    required this.isMine,
    required this.heroPrefix,
  });

  static double heightOf(BuildContext context) =>
      math.max(56, MediaQuery.textScalerOf(context).scale(16) * 1.3 + 24);

  @override
  Widget build(BuildContext context) {
    final accent = AccentColorCache.accentColor;
    return SizedBox(
      height: heightOf(context),
      child: Material(
        color: isMine ? accent.withValues(alpha: 0.12) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isMine
              ? BorderSide(color: accent.withValues(alpha: 0.4))
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openProfile(context, row.user),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                if (row.place case final place?) ...[
                  SizedBox(
                    width: 30,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('$place', style: TTTextStyle.subtitle),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                _Avatar(row.user, radius: 18, heroPrefix: heroPrefix),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    row.user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TTTextStyle.title18.copyWith(fontSize: 16),
                  ),
                ),
                if (row.value case final value?) ...[
                  const SizedBox(width: 8),
                  Text(format?.call(value) ?? '$value',
                      style: TTTextStyle.title18.copyWith(fontSize: 16)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _openProfile(BuildContext context, QuizUserDto user) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Profile(id: user.id)),
  );
}

class _Avatar extends StatelessWidget {
  final QuizUserDto user;
  final double radius;

  /// Один учасник буває в кількох списках, а Hero-теги мають бути різні.
  final String heroPrefix;

  const _Avatar(this.user, {required this.radius, required this.heroPrefix});

  @override
  Widget build(BuildContext context) => UserAvatar(
        name: user.name,
        imageUrl: user.profileImage,
        radius: radius,
        enableTap: false,
        uniqueKey: '$heroPrefix-${user.id}',
      );
}

class _Section extends StatelessWidget {
  final String title;

  const _Section(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Semantics(
          header: true,
          child: Text(title, style: TTTextStyle.title18),
        ),
      );
}

class _SheetHeader extends StatelessWidget {
  final String title;

  const _SheetHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: TTColors.text_secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center, style: TTTextStyle.title18),
          ],
        ),
      );
}
