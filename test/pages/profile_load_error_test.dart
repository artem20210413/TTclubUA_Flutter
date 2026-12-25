import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/TTLoadError.dart';
import 'package:tt_club_ua/components/TTLoading.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Profile.dart';
import 'package:tt_club_ua/pages/Onboarding.dart';

typedef _Answer = Future<http.Response> Function();

Future<http.Response> _json(Object data) async => http.Response(
      jsonEncode({'data': data}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

final _me = {'id': 7, 'name': 'Я', 'roles': [], 'cars': [], 'cities': []};
final _sender = {
  'id': 9,
  'name': 'Відправник',
  'roles': [],
  'cars': [],
  'cities': [],
};

Future<http.Response> _offline() async =>
    throw const SocketException('offline');
Future<http.Response> _hang() => Completer<http.Response>().future;
Future<http.Response> _broken() async => http.Response('', 500);
Future<http.Response> _meOk() => _json({'user': _me});
Future<http.Response> _senderOk() => _json(_sender);

late _Answer _session;
late _Answer _profile;

final _error = find.text('Заглохли');

Future<void> _run(Future<void> Function() body) => http.runWithClient(
      body,
      () => MockClient((request) =>
          request.url.path.endsWith('/9') ? _profile() : _session()),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openProfile(WidgetTester tester, {int id = 9}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Profile(id: id)));
  await _settle(tester);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await UserStorage.saveToken('t');
    await UserStorage.saveUserInfo(_me);
    _session = _meOk;
    _profile = _senderOk;
  });

  for (final (name, answer) in [
    ('немає мережі', _offline),
    ('помилка сервера', _broken),
  ]) {
    testWidgets('профіль: $name → «Завести знову» відкриває', (tester) async {
      await _run(() async {
        _session = answer;
        _profile = answer;
        await _openProfile(tester);
        expect(_error, findsOneWidget);
        expect(find.byType(TTLoading), findsNothing);

        _session = _meOk;
        _profile = _senderOk;
        await tester.tap(find.text('Завести знову'));
        await _settle(tester);
        expect(find.text('Відправник'), findsOneWidget);
        expect(_error, findsNothing);
        await tester.pump(const Duration(seconds: 1));
      });
    });
  }

  testWidgets('помилка вміщується на 320 і зі шрифтом 200%', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TTLoadError(onRetry: () => retries++)),
    ));
    await tester.ensureVisible(find.text('Завести знову'));
    await tester.pump();
    await tester.tap(find.text('Завести знову'));
    expect(retries, 1);
  });

  testWidgets('профіль: сервер мовчить → помилка через 15 с', (tester) async {
    await _run(() async {
      _session = _hang;
      _profile = _hang;
      await _openProfile(tester);
      expect(find.byType(TTLoading), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
      await _settle(tester);
      expect(_error, findsOneWidget);
    });
  });

  testWidgets('профіль відкривається, якщо не пройшла лише перевірка входу',
      (tester) async {
    await _run(() async {
      _session = _offline;
      await _openProfile(tester);
      expect(find.text('Відправник'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });
  });

  testWidgets('власний профіль без мережі — зі збережених даних',
      (tester) async {
    await _run(() async {
      _session = _offline;
      await _openProfile(tester, id: 7);
      expect(find.text('Я'), findsWidgets);
      expect(_error, findsNothing);
      await tester.pump(const Duration(seconds: 1));
    });
  });

  testWidgets('старт без мережі: помилка, «Завести знову» веде в застосунок',
      (tester) async {
    await _run(() async {
      _session = _offline;
      await tester.pumpWidget(MaterialApp(
        home: const Onboarding(),
        routes: {'/nav': (_) => const Text('NAV')},
      ));
      await _settle(tester);
      expect(_error, findsOneWidget);
      expect(await UserStorage.getToken(), 't');

      _session = _meOk;
      await tester.tap(find.text('Завести знову'));
      await _settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('NAV'), findsOneWidget);
    });
  });
}
