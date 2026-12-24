import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/Cache/HomeBannersCache.dart';
import 'package:tt_club_ua/components/TTLoading.dart';
import 'package:tt_club_ua/components/card/PromoCard.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';

late Completer<http.Response> _response;

http.Response _ok(Map<String, String> data) =>
    http.Response(jsonEncode({'data': data}), 200);

List<String> _titles(WidgetTester tester) => tester
    .widgetList<PromoCard>(find.byType(PromoCard))
    .map((c) => c.title)
    .toList();

/// Відкриває головну заново, як після повернення на вкладку.
Future<void> _openHome(WidgetTester tester) async {
  _response = Completer();
  await tester.pumpWidget(const SizedBox());
  await http.runWithClient(
    () async {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Home(onProfileTap: () {}))),
      );
      await tester.pump();
    },
    () => MockClient((_) => _response.future),
  );
}

void main() {
  testWidgets('збережений порядок одразу, свіжий — з наступного відкриття',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'home_banner_statuses':
          jsonEncode({'bazaar': 'active', 'merch': 'hidden'}),
    });
    await HomeBannersCache.init();

    await _openHome(tester);
    final before = _titles(tester);
    expect(find.byType(TTLoading), findsNothing);
    expect(before.first, 'Базар');
    expect(before, isNot(contains('Мерч')));

    _response.complete(_ok({'draws': 'active', 'bazaar': 'hidden'}));
    await tester.pump();
    await tester.pump();
    expect(_titles(tester), before);

    await _openHome(tester);
    expect(_titles(tester).first, 'Розіграші');
    expect(_titles(tester), isNot(contains('Базар')));

    // Після перезапуску застосунку порядок той самий.
    await HomeBannersCache.init();
    expect(HomeBannersCache.statuses!.keys, ['draws', 'bazaar']);
  });

  testWidgets('перший запуск: завантаження, потім порядок сервера',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await HomeBannersCache.init();

    await _openHome(tester);
    expect(find.byType(TTLoading), findsOneWidget);
    expect(find.byType(PromoCard), findsNothing);

    _response.complete(_ok({'draws': 'active'}));
    await tester.pump();
    await tester.pump();
    expect(find.byType(TTLoading), findsNothing);
    expect(_titles(tester).first, 'Розіграші');
  });

  testWidgets(
      'перший запуск, сервер мовчить: через 2 секунди звичайний порядок',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await HomeBannersCache.init();

    await _openHome(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(_titles(tester).first, 'Мерч');

    // Запізніла відповідь блоки вже не переставляє.
    _response.complete(_ok({'draws': 'active'}));
    await tester.pump();
    await tester.pump();
    expect(_titles(tester).first, 'Мерч');
    expect(HomeBannersCache.statuses!.keys, ['draws']);
  });
}
