import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Services/FaFaService.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/TTLoadError.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Profile.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Rating/RatingLine.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Rating/RatingPage.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Rating/RatingTop.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Rating/rating_widgets.dart';

const _myId = 5;

/// Спільний клієнт запам'ятовує перший мок, тому відповідь — у змінній.
late FutureOr<http.Response> Function(http.Request) _server;
final _requests = <Uri>[];

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status,
        headers: {'content-type': 'application/json; charset=utf-8'});

Map<String, dynamic> _user(int id, String name) => {
      'id': id,
      'name': name,
      'profile_image': 'https://x/storage/default/profile_picture.webp',
    };

Map<String, dynamic> _car(int id, String? plate, String owner) => {
      'id': id,
      'name': 'TTS MK2',
      'license_plate': plate,
      'image': '',
      'user': _user(id, owner),
    };

Map<String, dynamic> _stats({
  int? place = 3,
  int sent = 12,
  List<Object>? hunters,
  List<Object>? cars,
}) =>
    {
      'message': null,
      'data': {
        'period': 'month',
        'me': {
          'sent': sent,
          'unique_cars': 8,
          'received': 5,
          'place': place,
        },
        'hunters': hunters ??
            [
              {
                'place': 1,
                'unique_cars': 9,
                'users_count': 1,
                'is_mine': false,
                'users': [_user(15, 'Олена')],
              },
              {
                'place': 2,
                'unique_cars': 8,
                'users_count': 17,
                'is_mine': true,
                'users': [
                  _user(21, 'Дуже Довге Ім’я Учасниці Клубу'),
                  _user(34, 'Максим'),
                  _user(48, 'Андрій'),
                ],
              },
            ],
        'cars': cars ??
            [
              {
                'place': 1,
                'count': 4,
                'cars_count': 1,
                'is_mine': false,
                'cars': [_car(7, 'AA0001AA', 'Ірина')],
              },
              {
                'place': 2,
                'count': 1,
                'cars_count': 2,
                'is_mine': true,
                'cars': [_car(8, null, 'Тарас'), _car(9, 'BC1', 'Юлія')],
              },
            ],
      },
    };

/// Сторінка мисливців: 100 учасників, 30-й — я.
Map<String, dynamic> _hunters(int page, {int shift = 0}) => {
      'data': [
        for (var i = (page - 1) * 20 + 1 - shift; i <= page * 20 - shift; i++)
          {
            'place': i,
            'user': _user(i == 30 ? _myId : 1000 + i, 'Учасник $i'),
            'unique_cars': 200 - i,
            'total': 300 - i,
          },
      ],
      'meta': {'current_page': page, 'last_page': 5},
    };

int _pageOf(http.Request request) =>
    int.parse(request.url.queryParameters['page']!);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await http.runWithClient(
    () async {
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ));
      await _settle(tester);
    },
    () => MockClient((request) async {
      _requests.add(request.url);
      return _server(request);
    }),
  );
}

Widget _garage([Key? key]) =>
    Scaffold(body: Column(key: key, children: const [RatingLine()]));

/// Перші місця й список на різних запитах.
http.Response _route(http.Request request, {Map<String, dynamic>? stats}) =>
    request.url.path.endsWith('/stats')
        ? _json(stats ?? _stats())
        : _json(_hunters(_pageOf(request)));

List<String?> _pages() => [
      for (final uri in _requests)
        if (uri.path.endsWith('/hunters')) uri.queryParameters['page'],
    ];

void main() {
  var token = 0;

  // Тестовий шрифт удвічі ширший за справжній: рядки не влізли б.
  setUpAll(() async {
    final font = FontLoader('SF Pro Display');
    for (final style in ['Light', 'Regular', 'Semibold', 'Bold']) {
      final file = File('assets/fonts/SF-Pro-Display-$style.otf');
      font.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await font.load();
  });

  setUp(() async {
    // Новий токен — нова сесія: рядок не бере цифри з попереднього тесту.
    SharedPreferences.setMockInitialValues({});
    await UserStorage.saveToken('t${token++}');
    await UserStorage.saveUserInfo({'id': _myId, 'name': 'Я'});
    _requests.clear();
    _server = _route;
  });

  group('рядок у гаражі', () {
    testWidgets('місце, фа-фа й різні авто за місяць; відкриває рейтинг',
        (tester) async {
      await _open(tester, _garage());
      expect(find.text('3 місце за місяць'), findsOneWidget);
      expect(_requests.single.queryParameters, {'period': 'month'});
      expect(tester.getSize(find.byType(InkWell)).height,
          greaterThanOrEqualTo(44));

      await tester.tap(find.byType(RatingLine));
      await _settle(tester);
      expect(find.byType(RatingPage), findsOneWidget);
    });

    testWidgets('без фа-фа цього місяця: лише назва', (tester) async {
      _server = (_) => _json(_stats(place: null, sent: 0));
      await _open(tester, _garage());
      expect(find.text('Рейтинг фа-фа'), findsOneWidget);
    });

    for (final (name, answer) in [
      ('404', () => _json({}, 404)),
      ('обрив', () => throw http.ClientException('x')),
      ('не JSON', () => http.Response('<html>', 200)),
    ]) {
      testWidgets('помилка ($name): рядка й повідомлень немає', (tester) async {
        _server = (_) => answer();
        await _open(tester, _garage());
        expect(find.byType(Text), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('після надісланої фа-фа цифри оновлюються', (tester) async {
      await _open(tester, _garage());
      _server = (_) => _json(_stats(place: 2));
      FaFaService.sentCount.value++;
      await _settle(tester);
      expect(find.text('2 місце за місяць'), findsOneWidget);
    });

    testWidgets('повторний вхід одразу показує останні цифри', (tester) async {
      await _open(tester, _garage(const ValueKey(1)));
      final answer = Completer<http.Response>();
      _server = (_) => answer.future;
      await tester.pumpWidget(MaterialApp(home: _garage(const ValueKey(2))));
      await tester.pump();
      await tester.pump();
      expect(find.text('3 місце за місяць'), findsOneWidget);
      answer.complete(_json(_stats(place: 1)));
      await _settle(tester);
      expect(find.text('1 місце за місяць'), findsOneWidget);
    });

    testWidgets('цифри іншого учасника після перелогіну не показуються',
        (tester) async {
      await _open(tester, _garage(const ValueKey(1)));
      await UserStorage.saveToken('other');
      _server = (_) => _json({}, 500);
      await tester.pumpWidget(MaterialApp(home: _garage(const ValueKey(2))));
      await _settle(tester);
      expect(find.byType(Text), findsNothing);
    });
  });

  group('мисливці', () {
    testWidgets('подіум: 2, 1, 3; спільне місце, мета до вищого',
        (tester) async {
      _server = (request) => _route(request, stats: _stats(place: 2));
      await _open(tester, const RatingPage());
      expect(find.text('+16'), findsOneWidget);
      // Сервер мене в трійці не показав, але я на цьому місці.
      expect(find.text('Серед них ти'), findsOneWidget);
      expect(_pages(), ['1']);
      expect(find.text('Ще 1 авто до першого місця'), findsOneWidget);
      expect(find.text('12 фа-фа · 8 різних авто'), findsOneWidget);
      expect(tester.getCenter(find.text('Серед них ти')).dx,
          lessThan(tester.getCenter(find.text('Олена')).dx));
    });

    for (final (place, title) in [
      (null, 'Одна фа-фа – і ти в рейтингу'),
      (1, 'Ти на першому місці'),
      (7, 'Твоє місце – 7'),
    ]) {
      testWidgets('мета для місця $place', (tester) async {
        _server = (request) => _route(request, stats: _stats(place: place));
        await _open(tester, const RatingPage());
        expect(find.text(title), findsOneWidget);
      });
    }

    testWidgets('скільки разів зловили мене', (tester) async {
      await _open(tester, const RatingPage());
      expect(find.text('Зловили мене 5 разів'), findsOneWidget);
    });

    double progressOf(WidgetTester tester) =>
        tester.getSize(find.byKey(const ValueKey('rating-progress'))).width /
        tester.getSize(find.byType(RatingGoal)).width;

    testWidgets('смужка: частка від результату першого місця', (tester) async {
      _server = (request) => _route(request, stats: _stats(place: 2));
      await _open(tester, const RatingPage());
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('88%'), findsOneWidget);
      expect(progressOf(tester), closeTo(8 / 9, 0.01));
    });

    testWidgets('смужка: я на першому місці — повна, без відсотка',
        (tester) async {
      final hunters = [
        {
          'place': 1,
          'unique_cars': 8,
          'users_count': 1,
          'is_mine': true,
          'users': [_user(_myId, 'Я')],
        },
      ];
      _server = (request) =>
          _route(request, stats: _stats(place: 1, hunters: hunters));
      await _open(tester, const RatingPage());
      await tester.pump(const Duration(seconds: 1));
      expect(progressOf(tester), closeTo(1, 0.01));
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('смужки немає, поки немає фа-фа', (tester) async {
      _server = (request) => _route(request, stats: _stats(place: null));
      await _open(tester, const RatingPage());
      expect(find.byKey(const ValueKey('rating-progress')), findsNothing);
    });

    testWidgets('далеко від трійки: мета — третє місце', (tester) async {
      final hunters = [
        for (var i = 1; i <= 3; i++)
          {
            'place': i,
            'unique_cars': 20 - i,
            'users_count': 1,
            'is_mine': false,
            'users': [_user(i, 'М$i')],
          },
      ];
      _server = (request) =>
          _route(request, stats: _stats(place: 9, hunters: hunters));
      await _open(tester, const RatingPage());
      expect(find.text('9 місце, ще 9 авто до третього місця'), findsOneWidget);
    });

    testWidgets('один на місці: профіль без кнопки «ФА-ФА»', (tester) async {
      await _open(tester, const RatingPage());
      await tester.tap(find.text('Олена'));
      await tester.pump();
      await tester.pump();
      final profile = tester.widget<Profile>(find.byType(Profile));
      expect(profile.id, 15);
      expect(profile.fromFaFa, isFalse);
    });

    testWidgets('кілька на місці: список довантажується й гортає до нього',
        (tester) async {
      // 1 місце — 25 учасників: друге лише на другій сторінці.
      _server = (request) {
        if (request.url.path.endsWith('/stats')) return _json(_stats());
        final body = _hunters(_pageOf(request));
        for (final row in body['data'] as List) {
          row['place'] = (row['place'] as int) <= 25 ? 1 : 2;
        }
        return _json(body);
      };
      await _open(tester, const RatingPage());
      await tester.tap(find.text('+16'));
      await _settle(tester);
      await _settle(tester);
      final header = tester.getTopLeft(find.textContaining('2 місце')).dy;
      final list = tester.getTopLeft(find.byType(CustomScrollView)).dy;
      expect(header - list, inInclusiveRange(0, 40));
    });

    testWidgets('картка з метою гортає до свого рядка', (tester) async {
      // Мій рядок — 30-й, на другій сторінці.
      await _open(tester, const RatingPage());
      await tester.tap(find.byType(RatingGoal));
      await _settle(tester);
      await _settle(tester);
      expect(find.text('Ти').hitTestable(), findsOneWidget);
    });

    testWidgets('перехід після помилки сторінки пробує ще раз', (tester) async {
      _server = (request) =>
          !request.url.path.endsWith('/stats') && _pageOf(request) > 1
              ? _json({}, 500)
              : _route(request);
      await _open(tester, const RatingPage());
      await tester.tap(find.byType(RatingGoal));
      await _settle(tester);
      expect(_pages(), ['1', '2']);

      _server = _route;
      await tester.tap(find.byType(RatingGoal));
      await _settle(tester);
      await _settle(tester);
      expect(find.text('Ти').hitTestable(), findsOneWidget);
    });

    testWidgets('власна прокрутка скасовує перехід', (tester) async {
      final second = Completer<void>();
      _server = (request) async {
        if (!request.url.path.endsWith('/stats') && _pageOf(request) > 1) {
          await second.future;
        }
        return _route(request);
      };
      await _open(tester, const RatingPage());
      await tester.tap(find.byType(RatingGoal));
      await _settle(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -100));
      await _settle(tester);
      final before = tester.getTopLeft(find.byType(RatingGoal));
      second.complete();
      await _settle(tester);
      await _settle(tester);
      expect(_pages(), ['1', '2']);
      expect(tester.getTopLeft(find.byType(RatingGoal)), before);
    });
  });

  group('список', () {
    /// Гортає до кінця і повертає всі місця, які були на екрані.
    Future<Set<int>> scrollAll(WidgetTester tester) async {
      final seen = <int>{};
      for (var i = 0; i < 45; i++) {
        seen.addAll(tester
            .widgetList<RatingRow>(find.byType(RatingRow))
            .map((row) => row.row.place));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await _settle(tester);
      }
      return seen;
    }

    testWidgets('100 рядків: усі сторінки по разу, без пропусків',
        (tester) async {
      await _open(tester, const RatingPage());
      expect(_pages(), ['1']);
      expect(await scrollAll(tester), {for (var i = 1; i <= 100; i++) i});
      expect(_pages(), ['1', '2', '3', '4', '5']);
    });

    testWidgets('список зсунувся між сторінками: повторів немає',
        (tester) async {
      _server = (request) => request.url.path.endsWith('/stats')
          ? _json(_stats())
          : _json(
              _hunters(_pageOf(request), shift: _pageOf(request) == 1 ? 0 : 1));
      await _open(tester, const RatingPage(), size: const Size(390, 3000));
      expect(_pages().length, greaterThan(1));
      expect(find.text('Учасник 20'), findsOneWidget);
      expect(find.text('Учасник 21'), findsOneWidget);
    });

    testWidgets('мій рядок виділено', (tester) async {
      await _open(tester, const RatingPage(), size: const Size(390, 5000));
      final mine = tester
          .widgetList<RatingRow>(find.byType(RatingRow))
          .where((row) => row.isMine);
      expect(mine.single.row.place, 30);
      expect(find.text('Ти'), findsOneWidget);
    });

    testWidgets('помилка другої сторінки: рядки лишаються, є повтор',
        (tester) async {
      _server = (request) =>
          !request.url.path.endsWith('/stats') && _pageOf(request) > 1
              ? _json({}, 500)
              : _route(request);
      await _open(tester, const RatingPage(), size: const Size(390, 3000));
      expect(find.text('Учасник 20'), findsOneWidget);
      expect(_pages(), ['1', '2']);

      _server = _route;
      await tester.tap(find.text('Повторити'));
      await _settle(tester);
      expect(find.text('Учасник 21'), findsOneWidget);
    });

    testWidgets('невдале оновлення свайпом лишає все на місці', (tester) async {
      await _open(tester, const RatingPage());
      _server = (_) => _json({}, 500);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
      await _settle(tester);
      expect(_pages(), ['1', '1']);
      expect(find.text('Учасник 1'), findsOneWidget);
      expect(find.text('Не вдалося оновити'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await _settle(tester);
    });
  });

  group('авто', () {
    testWidgets('велике фото першого, номер або модель, спільне місце',
        (tester) async {
      await _open(tester, const RatingPage());
      await tester.tap(find.text('Авто'));
      await _settle(tester);
      expect(find.text('Авто місяця'), findsOneWidget);
      expect(find.text('AA0001AA'), findsOneWidget);
      expect(find.text('рази зловили'), findsOneWidget);
      expect(find.text('TTS MK2 +1'), findsOneWidget);
      expect(find.byType(RatingGoal), findsNothing);
    });
  });

  group('перемикачі', () {
    testWidgets('запізніла відповідь періоду не затирає інший', (tester) async {
      final month = Completer<http.Response>();
      _server = (request) => !request.url.path.endsWith('/stats')
          ? _route(request)
          : request.url.queryParameters['period'] == 'month'
              ? month.future
              : _json(_stats(sent: 777));
      await _open(tester, const RatingPage());
      await tester.tap(find.text('Весь час'));
      await _settle(tester);
      expect(find.textContaining('777 фа-фа'), findsOneWidget);

      month.complete(_json(_stats(sent: 111)));
      await _settle(tester);
      expect(find.textContaining('777 фа-фа'), findsOneWidget);
      await tester.tap(find.text('Місяць'));
      await _settle(tester);
      expect(find.textContaining('111 фа-фа'), findsOneWidget);
    });

    testWidgets('невдале оновлення рейтингу лишає дані', (tester) async {
      await _open(tester, const RatingPage());
      _server = (_) => _json({}, 500);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
      await _settle(tester);
      expect(find.text('Олена'), findsOneWidget);
      expect(find.text('Не вдалося оновити'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await _settle(tester);
    });

    testWidgets('повернення на вкладку: без нових запитів', (tester) async {
      await _open(tester, const RatingPage(), size: const Size(390, 400));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await _settle(tester);
      await tester.tap(find.text('Авто'));
      await _settle(tester);
      final count = _requests.length;
      await tester.tap(find.text('Мисливці'));
      await _settle(tester);
      expect(_requests, hasLength(count));
      final list = find.descendant(
          of: find.byType(CustomScrollView), matching: find.byType(Scrollable));
      expect(
          tester.state<ScrollableState>(list).position.pixels, greaterThan(50));
    });

    testWidgets('оновлення однієї вкладки оновлює й сусідню', (tester) async {
      await _open(tester, const RatingPage());
      await tester.tap(find.text('Авто'));
      await _settle(tester);
      await tester.tap(find.text('Мисливці'));
      await _settle(tester);
      int cars() =>
          _requests.where((uri) => uri.path.endsWith('/stats/cars')).length;
      expect(cars(), 1);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
      await _settle(tester);
      await _settle(tester);
      await tester.tap(find.text('Авто'));
      await _settle(tester);
      expect(cars(), 2);
    });

    testWidgets('порожньо', (tester) async {
      _server = (request) => request.url.path.endsWith('/stats')
          ? _json(_stats(place: null, sent: 0, hunters: [], cars: []))
          : _json({'data': [], 'meta': {}});
      await _open(tester, const RatingPage());
      expect(find.text('Цього місяця ще ніхто не фафакав'), findsOneWidget);
      expect(find.byType(RatingPodium), findsNothing);
      await tester.tap(find.text('Авто'));
      await _settle(tester);
      expect(find.text('Цього місяця ще ніхто не фафакав'), findsOneWidget);
    });

    testWidgets('помилка й повтор', (tester) async {
      _server = (_) => _json({}, 500);
      await _open(tester, const RatingPage());
      expect(find.byType(TTLoadError), findsOneWidget);
      _server = _route;
      await tester.tap(find.text('Завести знову'));
      await _settle(tester);
      expect(find.text('Олена'), findsOneWidget);
    });
  });

  for (final size in const [Size(320, 568), Size(360, 740)]) {
    testWidgets('екран ${size.width}, шрифт 100% і 150%: нічого не вилазить',
        (tester) async {
      for (final scale in [1.0, 1.5]) {
        await _open(tester, _garage(), size: size, textScale: scale);
        await _open(tester, RatingPage(key: ValueKey(scale)),
            size: size, textScale: scale);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
        await _settle(tester);
        await tester.tap(find.text('Авто'));
        await _settle(tester);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
