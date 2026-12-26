import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../api/routs/Dto/Quiz/CarQuizDto.dart';
import '../../../../components/card/UserAvatar.dart';
import '../../../../config/default.dart';
import '../../Mention/Profile.dart';

Future<void> showQuizSheet(BuildContext context, Widget child) {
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

/// Прокрутка з таблицею: рядки будуються ліниво, свій закріплений знизу, поки
/// таблиця на екрані, а його самого не видно.
class QuizTable extends StatefulWidget {
  final List<QuizRowDto> rows;

  /// Число з одиницею: «3 бали», «1 спроба». null — рядки без чисел.
  final String Function(int)? format;
  final int? myId;
  final String heroPrefix;
  final Widget? header;

  const QuizTable({
    super.key,
    required this.rows,
    required this.format,
    required this.myId,
    required this.heroPrefix,
    this.header,
  });

  @override
  State<QuizTable> createState() => _QuizTableState();
}

class _QuizTableState extends State<QuizTable> {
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

    final rowHeight = QuizTableRow.heightOf(context);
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
    // Дані або розмір екрана змінились — перерахувати після кадру.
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
              sliver: DecoratedSliver(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
                sliver: SliverFixedExtentList.builder(
                  itemExtent: QuizTableRow.heightOf(context),
                  itemCount: widget.rows.length,
                  itemBuilder: (_, index) => QuizTableRow(
                    row: widget.rows[index],
                    format: widget.format,
                    isMine: index == _myIndex,
                    heroPrefix: widget.heroPrefix,
                  ),
                ),
              ),
            ),
            SliverPadding(
              // Місце під закріплений рядок, щоб він не ховав кінець списку.
              padding: EdgeInsets.fromLTRB(
                  16, 0, 16, bottomInset + 24 + QuizTableRow.heightOf(context)),
              sliver: const SliverToBoxAdapter(),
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
              child: QuizTableRow(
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

class QuizTableRow extends StatelessWidget {
  final QuizRowDto row;
  final String Function(int)? format;
  final bool isMine;
  final String heroPrefix;

  const QuizTableRow({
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
        color: isMine ? accent.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openQuizProfile(context, row.user),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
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
                QuizAvatar(row.user, radius: 18, heroPrefix: heroPrefix),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isMine ? 'Ти' : row.user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TTTextStyle.title18.copyWith(
                      fontSize: 16,
                      color: isMine ? accent : null,
                    ),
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

void openQuizProfile(BuildContext context, QuizUserDto user) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Profile(id: user.id)),
  );
}

class QuizAvatar extends StatelessWidget {
  final QuizUserDto user;
  final double radius;

  /// Один учасник буває в кількох списках, а Hero-теги мають бути різні.
  final String heroPrefix;

  const QuizAvatar(this.user,
      {super.key, required this.radius, required this.heroPrefix});

  @override
  Widget build(BuildContext context) => UserAvatar(
        name: user.name,
        imageUrl: user.profileImage,
        radius: radius,
        enableTap: false,
        uniqueKey: '$heroPrefix-${user.id}',
      );
}

class QuizSheetHeader extends StatelessWidget {
  final String title;

  const QuizSheetHeader(this.title, {super.key});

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
