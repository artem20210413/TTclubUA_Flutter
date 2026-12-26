import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Mention/MentionRatingDto.dart';
import '../../../../api/routs/mention/mention.dart';
import '../../../../components/TTLoadError.dart';
import '../../../../components/TTLoading.dart';
import '../../../../config/default.dart';
import 'RatingList.dart';
import 'rating_widgets.dart';

/// Рейтинг фа-фа: вкладки «Мисливці» й «Авто» за місяць або весь час.
class RatingPage extends StatefulWidget {
  const RatingPage({super.key});

  @override
  State<RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<RatingPage> {
  RatingPeriod _period = RatingPeriod.month;
  RatingKind _kind = RatingKind.hunters;

  /// У кожного періоду своя відповідь, тож запізніла не затре іншу.
  final _data = <RatingPeriod, MentionRatingDto>{};
  final _requests = <RatingPeriod, Future<bool>>{};

  int? _myId;

  /// Відкриті вкладки лишаються живими: прокрутка й рядки не губляться.
  final _opened = <(RatingPeriod, RatingKind)>[];

  @override
  void initState() {
    super.initState();
    _load(_period);
  }

  /// false — не завантажилось. Поки запит летить, другого не шлемо.
  Future<bool> _load(RatingPeriod period) =>
      _requests[period] ??= _request(period);

  Future<bool> _request(RatingPeriod period) async {
    MentionRatingDto? data;
    int? myId;
    try {
      myId = await UserStorage.getId();
      final res =
          await API_MENTION_STATS(await UserStorage.getToken(), period.name);
      if (res.statusCode == 200) {
        data = MentionRatingDto.fromJson((jsonDecode(res.body)
            as Map<String, dynamic>)['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      print('RatingPage: $e');
    }
    if (!mounted) return true;
    setState(() {
      _requests.remove(period);
      _myId = myId;
      if (data != null) _data[period] = data;
    });
    return data != null;
  }

  /// Перші місця спільні для обох вкладок: сусідня перезавантажить свій список,
  /// щоб він не розійшовся з ними.
  Future<bool> _refresh(RatingPeriod period, RatingKind kind) async {
    final isLoaded = await _load(period);
    if (isLoaded && mounted) {
      setState(() =>
          _opened.removeWhere((tab) => tab.$1 == period && tab.$2 != kind));
    }
    return isLoaded;
  }

  void _setPeriod(RatingPeriod period) {
    setState(() => _period = period);
    if (_data[period] == null) _load(period);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: TTColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(),
              _buildTabs(),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_data[_period] == null) {
      return _requests.containsKey(_period)
          ? const TTLoading()
          : TTLoadError(onRetry: () => _setPeriod(_period));
    }
    final current = (_period, _kind);
    if (!_opened.contains(current)) _opened.add(current);
    return IndexedStack(
      index: _opened.indexOf(current),
      sizing: StackFit.expand,
      children: [
        for (final (period, kind) in _opened)
          RatingList(
            key: ValueKey((period, kind)),
            kind: kind,
            period: period,
            rating: _data[period]!,
            myId: _myId,
            onRefresh: () => _refresh(period, kind),
          ),
      ],
    );
  }

  Widget _buildHeader() {
    // Вузький екран або великий шрифт: перемикач переїжджає під заголовок.
    final isNarrow = MediaQuery.sizeOf(context).width /
            MediaQuery.textScalerOf(context).scale(1) <
        350;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Назад',
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    header: true,
                    child:
                        const Text('Рейтинг фа-фа', style: TTTextStyle.title18),
                  ),
                ),
              ),
              if (!isNarrow) ...[const SizedBox(width: 8), _buildSwitch()],
            ],
          ),
          if (isNarrow) _buildSwitch(),
        ],
      ),
    );
  }

  /// Видно вузьку пігулку, а натискається вся висота 44.
  Widget _buildSwitch() {
    Widget side(RatingPeriod period, BorderRadius radius) {
      final isOn = period == _period;
      return Semantics(
        button: true,
        selected: isOn,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _setPeriod(period),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: radius,
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isOn ? TTColors.input_focused : null,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  period.title,
                  style: TTTextStyle.title18.copyWith(
                    fontSize: 13,
                    color: isOn ? null : TTColors.text_secondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    const round = Radius.circular(24);
    return IntrinsicWidth(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IntrinsicWidth(
            child: side(
                RatingPeriod.month, const BorderRadius.horizontal(left: round)),
          ),
          IntrinsicWidth(
            child: side(
                RatingPeriod.all, const BorderRadius.horizontal(right: round)),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final kind in RatingKind.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: kind == _kind,
                child: InkWell(
                  onTap: () => setState(() => _kind = kind),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: kind == _kind
                              ? AccentColorCache.accentColor
                              : TTColors.input_focused,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      kind.title,
                      style: TTTextStyle.title18.copyWith(
                        fontSize: 16,
                        color: kind == _kind ? null : TTColors.text_secondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
