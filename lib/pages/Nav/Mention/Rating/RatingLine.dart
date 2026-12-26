import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../Services/FaFaService.dart';
import '../../../../Storage/Cache/AccentColorCache.dart';
import '../../../../Storage/UserStorage.dart';
import '../../../../api/routs/Dto/Mention/MentionRatingDto.dart';
import '../../../../api/routs/mention/mention.dart';
import '../../../../config/LoadingTypeConfig.dart';
import '../../../../config/default.dart';
import 'RatingPage.dart';
import 'rating_widgets.dart';

/// Тонкий рядок над пошуком у гаражі: своє місце за місяць і вхід у рейтинг.
/// Поки даних немає або сервер їх не віддав — лише відступ, гараж працює далі.
class RatingLine extends StatefulWidget {
  const RatingLine({super.key});

  @override
  State<RatingLine> createState() => _RatingLineState();
}

class _RatingLineState extends State<RatingLine> {
  /// Вкладка гаража щоразу створюється заново: з останніми цифрами цієї ж
  /// сесії пошук не стрибає, поки летить нова відповідь.
  static (String? token, MentionRatingMeDto me)? _last;

  MentionRatingMeDto? _me;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    if (!LoadingTypeConfig.hasFaFA) return;
    FaFaService.sentCount.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    FaFaService.sentCount.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final version = ++_version;
    try {
      final token = await UserStorage.getToken();
      if (!mounted) return;
      if (_last case (final savedToken, final me)
          when _me == null && savedToken == token) {
        setState(() => _me = me);
      }

      final res = await API_MENTION_STATS(token, RatingPeriod.month.name);
      if (res.statusCode != 200) return;
      final me = MentionRatingDto.fromJson((jsonDecode(res.body)
              as Map<String, dynamic>)['data'] as Map<String, dynamic>)
          .me;
      if (!mounted || version != _version) return;
      _last = (token, me);
      setState(() => _me = me);
    } catch (e) {
      print('RatingLine: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    if (me == null) return const SizedBox(height: 8);
    final place = me.place;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RatingPage()),
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.only(left: 26, right: 24),
          child: Row(
            children: [
              Icon(Icons.emoji_events_rounded,
                  size: 22, color: AccentColorCache.accentColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: place == null ? 'Рейтинг фа-фа' : '$place місце',
                      style: TTTextStyle.title18.copyWith(
                        fontSize: 14,
                        color: AccentColorCache.accentColor,
                      ),
                    ),
                    if (place != null) const TextSpan(text: ' за місяць'),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TTTextStyle.subtitle,
                ),
              ),
              const Icon(Icons.chevron_right,
                  size: 18, color: TTColors.text_secondary),
            ],
          ),
        ),
      ),
    );
  }
}
