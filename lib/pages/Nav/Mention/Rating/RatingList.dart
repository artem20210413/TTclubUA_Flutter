import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Mention/MentionRatingDto.dart';
import '../../../../api/routs/mention/mention.dart';
import '../../../../components/TTLoading.dart';
import '../../../../components/TTRefreshIndicator.dart';
import '../../../../components/generalModule.dart';
import '../../../../config/default.dart';
import '../../Home/Quiz/quiz_widgets.dart';
import 'RatingTop.dart';
import 'rating_widgets.dart';

/// Одна вкладка рейтингу: перші місця зверху, під ними весь список за
/// місцями. Сторінки довантажуються під час прокрутки.
class RatingList extends StatefulWidget {
  final RatingKind kind;
  final RatingPeriod period;
  final MentionRatingDto rating;
  final int? myId;

  /// Оновити [rating] разом зі списком; false — не вдалося.
  final Future<bool> Function() onRefresh;

  const RatingList({
    super.key,
    required this.kind,
    required this.period,
    required this.rating,
    required this.myId,
    required this.onRefresh,
  });

  @override
  State<RatingList> createState() => _RatingListState();
}

class _RatingListState extends State<RatingList> {
  static const _topPadding = 14.0;

  /// За скільки до кінця просити наступну сторінку.
  static const _loadAhead = 300.0;

  final _controller = ScrollController();
  final _topKey = GlobalKey();

  /// До якого рядка гортаємо; null — нікуди.
  bool Function(RatingRowDto row)? _target;

  List<RatingRowDto> _rows = [];
  int _page = 0;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _hasError = false;

  /// Оновлення свайпом скасовує сторінку, яка ще летить.
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_loadNextIfNear);
    _load(1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// false — сторінка не завантажилась.
  Future<bool> _load(int page) async {
    final version = ++_version;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    RatingRowsPageDto? result;
    try {
      final token = await UserStorage.getToken();
      final request = switch (widget.kind) {
        RatingKind.hunters => API_MENTION_STATS_HUNTERS,
        RatingKind.cars => API_MENTION_STATS_CARS,
      };
      final res = await request(token, widget.period.name, page);
      if (res.statusCode == 200) {
        result = RatingRowsPageDto.fromJson(
            jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (e) {
      print('RatingList: $e');
    }
    if (!mounted || version != _version) return true;

    setState(() {
      _isLoading = false;
      if (result == null) {
        // Після невдалого оновлення старі рядки й довантаження лишаються.
        _hasError = page > _page;
        return;
      }
      final old = page == 1 ? const <RatingRowDto>[] : _rows;
      final ids = {for (final row in old) row.id};
      _rows = [...old, ...result.rows.where((row) => ids.add(row.id))];
      _page = page;
      _hasMore = result.hasMore;
    });
    if (result == null) {
      _target = null;
    } else {
      _scrollToTarget();
    }
    return result != null;
  }

  void _loadNext() {
    if (mounted && _hasMore && !_isLoading && !_hasError) _load(_page + 1);
  }

  void _loadNextIfNear() {
    if (_page > 0 &&
        _controller.hasClients &&
        _controller.position.extentAfter < _loadAhead) {
      _loadNext();
    }
  }

  Future<void> _refresh() async {
    final results = await Future.wait([widget.onRefresh(), _load(1)]);
    if (mounted && results.contains(false)) {
      MessageModule(context, 'Не вдалося оновити', MessageType.error);
    }
  }

  void _openPlace(RatingPlaceDto place) {
    if (place.count == 1) {
      openRatingProfile(context, place.entries.first);
    } else {
      _scrollTo((row) => row.place == place.place);
    }
  }

  void _scrollTo(bool Function(RatingRowDto row) target) {
    _target = target;
    // Натискання після помилки — теж спроба довантажити.
    _hasError = false;
    _scrollToTarget();
  }

  /// Рядка ще немає — довантажуємо, поки не з'явиться.
  void _scrollToTarget() {
    final target = _target;
    if (target == null) return;
    final index = _rows.indexWhere(target);
    if (index < 0) {
      if (_hasMore) {
        _loadNext();
      } else {
        _target = null;
      }
      return;
    }
    _target = null;
    // Нові рядки мають потрапити в список до прокрутки.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final titles = {for (final row in _rows.take(index)) row.place}.length;
      final offset = _topPadding +
          _topHeight +
          index * RatingRow.heightOf(context) +
          titles * RatingRow.titleHeightOf(context);
      _controller.animateTo(
        offset.clamp(0, _controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Верх видно, коли на нього натискають, а власна прокрутка скасовує перехід.
  double get _topHeight => _topKey.currentContext?.size?.height ?? 0;

  /// Людина гортає сама — не смикаємо список, коли сторінка довантажиться.
  bool _onScrollStart(ScrollStartNotification notification) {
    if (notification.dragDetails != null) _target = null;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Рядків може бути замало, щоб заповнити екран.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadNextIfNear();
    });
    final rowHeight = RatingRow.heightOf(context);
    final titleHeight = RatingRow.titleHeightOf(context);

    return TTRefreshIndicator(
      accentColor: AccentColorCache.accentColor,
      onRefresh: _refresh,
      child: NotificationListener<ScrollStartNotification>(
        onNotification: _onScrollStart,
        child: CustomScrollView(
          controller: _controller,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, _topPadding, 16, 0),
              sliver: SliverToBoxAdapter(
                child: KeyedSubtree(key: _topKey, child: _buildTop()),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              // Висоти відомі, тож довжина списку точна й прокрутка до рядка
              // потрапляє куди слід.
              sliver: SliverVariedExtentList.builder(
                itemCount: _rows.length,
                itemExtentBuilder: (index, _) => index >= _rows.length
                    ? null
                    : _isFirstInPlace(index)
                        ? rowHeight + titleHeight
                        : rowHeight,
                itemBuilder: (_, index) => _buildRow(index),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  16, 0, 16, MediaQuery.paddingOf(context).bottom + 24),
              sliver: SliverToBoxAdapter(child: _buildFooter()),
            ),
          ],
        ),
      ),
    );
  }

  bool _isFirstInPlace(int index) =>
      index == 0 || _rows[index - 1].place != _rows[index].place;

  Widget _buildTop() {
    final rating = widget.rating;
    if (widget.kind == RatingKind.cars) {
      return RatingTopCars(
        places: rating.cars,
        period: widget.period,
        onTap: _openPlace,
      );
    }
    return Column(
      children: [
        if (rating.hunters.isNotEmpty) ...[
          RatingPodium(
            places: rating.hunters,
            myId: widget.myId,
            onTap: _openPlace,
          ),
          const SizedBox(height: 8),
        ],
        RatingGoal(
          rating,
          onTap: rating.me.place == null
              ? null
              : () => _scrollTo((row) => row.entry.user.id == widget.myId),
        ),
      ],
    );
  }

  Widget _buildRow(int index) {
    final row = _rows[index];
    final isLast = index == _rows.length - 1;
    return RatingRow(
      kind: widget.kind,
      row: row,
      isMine: row.entry.user.id == widget.myId,
      isFirstInPlace: _isFirstInPlace(index),
      isLastInPlace: isLast ? !_hasMore : _rows[index + 1].place != row.place,
    );
  }

  Widget _buildFooter() {
    if (_hasError) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          children: [
            const Text('Не вдалося завантажити список',
                textAlign: TextAlign.center, style: TTTextStyle.subtitle),
            const SizedBox(height: 10),
            QuizButton(text: 'Повторити', onPressed: () => _load(_page + 1)),
          ],
        ),
      );
    }
    if (_hasMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: TTLoading(size: 40),
      );
    }
    if (_rows.isNotEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Text(
        widget.period.emptyText,
        textAlign: TextAlign.center,
        style: TTTextStyle.subtitle,
      ),
    );
  }
}
