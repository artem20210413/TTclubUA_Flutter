import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/Cache/HomeBannersCache.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/card/PromoCard.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';
import 'package:tt_club_ua/pages/Nav/Home/Quiz/QuizPage.dart';
import 'package:tt_club_ua/pages/Nav/Home/Quiz/quiz_widgets.dart';

const _myId = 5;

/// Вузьке фото: пропорції не 4:3.
late ui.Image _image;

/// Відповідає на запит; за замовчуванням — [_ok].
late Future<http.Response> Function(http.Request) _server;
final _requests = <http.Request>[];

Iterable<http.Request> _sent(String method, String path) => _requests
    .where((r) => r.method == method && r.url.path.endsWith(path));

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status,
        headers: {'content-type': 'application/json; charset=utf-8'});

Map<String, dynamic> _user(int id, String name) => {
      'id': id,
      'name': name,
      'profile_image': 'https://x/storage/default/profile_picture.webp',
    };

Map<String, dynamic> _quiz({Map<String, dynamic>? result, int id = 41}) => {
      'data': {
        'quiz': {
          'id': id,
          'closes_at': '2026-12-27T09:00:00+02:00',
          'state': result == null ? 'new' : 'answered',
          'image_url': 'https://x/$id.webp',
          'points_first': 3,
          'points_correct': 1,
          'options': [
            {'id': 90, 'name': 'Марія'},
            {'id': 12, 'name': 'Олег Коваль'},
            {'id': 7, 'name': 'Іван Бондар'},
          ],
          'result': result,
        },
        'me': {'points': 14, 'place': null, 'streak': 7},
      },
    };

Map<String, dynamic> _result(int selected, {bool isFirst = false}) => {
      'is_correct': selected == 12,
      'points': selected != 12 ? 0 : (isFirst ? 3 : 1),
      'is_first': isFirst,
      'selected_user_id': selected,
      'owner': _user(12, 'Олег Коваль'),
      'car': {'id': 5, 'title': 'TTS MK2', 'license_plate': 'AA0001AA'},
      'answered_count': 20,
      'correct_count': 12,
    };

Map<String, dynamic> _stats({int players = 40}) {
  final rows = [
    for (var i = 1; i <= players; i++)
      {
        'place': i,
        'user': _user(i == 30 ? _myId : 1000 + i, 'Учасник $i'),
        'points': 100 - i,
        'tries': 50 - i,
        'streak': 31,
        'count': 9,
      },
  ];
  return {
    'data': {
      'today': {
        'answered_count': 20,
        'correct_count': 2,
        'first': _user(33, 'Андрій'),
        'correct': [_user(33, 'Андрій'), _user(48, 'Борис')],
      },
      'top_points': rows,
      'top_tries': rows.reversed.toList(),
      'last_month': rows.take(5).toList(),
      'best_streaks': rows,
      'most_first': rows.take(2).toList(),
      'my': {'correct': 22, 'percent': 55, 'streak': 7, 'best_streak': 12},
    },
  };
}

Future<http.Response> _ok(http.Request request) async {
  if (request.url.path.endsWith('/stats')) return _json(_stats());
  if (request.method == 'POST') {
    return _json(
        _quiz(result: _result(jsonDecode(request.body)['user_id'] as int)));
  }
  return _json(_quiz());
}

/// Фото без мережі.
class _FakePhoto extends ImageProvider<_FakePhoto> {
  final Future<ui.Image> image;

  _FakePhoto(this.image);

  @override
  Future<_FakePhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_FakePhoto key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
          image.then((image) => ImageInfo(image: image.clone())));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Future<ui.Image> Function()? photo,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final provider = <String, _FakePhoto>{};

  await http.runWithClient(
    () async {
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: QuizPage(
          photoProvider: (url) => photo != null
              ? _FakePhoto(photo())
              : provider[url] ??= _FakePhoto(SynchronousFuture(_image)),
        ),
      ));
      await _settle(tester);
    },
    () => MockClient((request) {
      _requests.add(request);
      return _server(request);
    }),
  );
}

void main() {
  setUpAll(() async {
    _image = await createTestImage(width: 40, height: 90, cache: false);
  });

  setUp(() async {
    _requests.clear();
    _server = _ok;
    SharedPreferences.setMockInitialValues({});
    await UserStorage.saveUserInfo({'id': _myId, 'name': 'Я', 'roles': []});
  });

  group('головна', () {
    Future<void> openHome(WidgetTester tester, Map<String, String> banners) async {
      SharedPreferences.setMockInitialValues(
          {'home_banner_statuses': jsonEncode(banners)});
      await HomeBannersCache.init();
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(home: Scaffold(body: Home(onProfileTap: () {}))),
          );
          await tester.pump();
        },
        () => MockClient((request) {
          _requests.add(request);
          return _server(request);
        }),
      );
    }

    testWidgets('банер є лише коли сервер віддав ключ і не hidden',
        (tester) async {
      await openHome(tester, {'quiz': 'active', 'merch': 'active'});
      expect(
          tester.widgetList<PromoCard>(find.byType(PromoCard)).first.title,
          'Чия це TT?');
      expect(_requests.where((r) => r.url.path.contains('car-quiz')), isEmpty);

      for (final banners in [
        {'quiz': 'hidden', 'merch': 'active'},
        {'merch': 'active'},
      ]) {
        await tester.pumpWidget(const SizedBox());
        await openHome(tester, banners);
        expect(find.text('Чия це TT?'), findsNothing);
        expect(find.text('Мерч'), findsOneWidget);
      }
    });

    testWidgets('inactive — банер не натискається', (tester) async {
      await openHome(tester, {'quiz': 'inactive'});
      await tester.tap(find.byType(PromoCard).first);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(QuizPage), findsNothing);
    });
  });

  testWidgets('до відповіді немає підказок, фото ціле', (tester) async {
    await _open(tester);

    expect(find.text('Марія'), findsOneWidget);
    expect(
        find.text('Одна спроба на день. Перша правильна відповідь – '
            '3\u00A0бали, решта по 1'),
        findsOneWidget);
    expect(find.textContaining('Нова загадка о '), findsOneWidget);
    expect(find.textContaining('Вгадали'), findsNothing);
    expect(find.textContaining('AA0001AA'), findsNothing);
    expect(find.text('–'), findsOneWidget); // місця ще немає
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });

  testWidgets('три швидкі натискання — одна відповідь', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Марія'));
    await tester.tap(find.text('Олег Коваль'));
    await tester.tap(find.text('Марія'));
    await _settle(tester);

    final sent = _sent('POST', '/car-quiz/41/answer');
    expect(sent, hasLength(1));
    expect(jsonDecode(sent.single.body), {'user_id': 90});
    expect(find.text('Не цього разу, але серія триває'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('TTS MK2 · AA0001AA'), findsOneWidget);
    expect(find.textContaining('Вгадали 12 з 20'), findsOneWidget);

    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/answer'), hasLength(1));
  });

  testWidgets('перший за день', (tester) async {
    _server = (_) async => _json(_quiz(result: _result(12, isFirst: true)));
    await _open(tester);
    expect(find.text('Найшвидша відповідь! +3 бали'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('після помилки мережі повтор шле той самий варіант',
      (tester) async {
    var isOnline = false;
    _server = (request) async {
      if (request.method == 'POST' && !isOnline) {
        throw http.ClientException('offline');
      }
      return _ok(request);
    };
    await _open(tester);
    await tester.tap(find.text('Олег Коваль'));
    await _settle(tester);
    // Інший варіант уже не обрати.
    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/answer'), hasLength(1));

    isOnline = true;
    await tester.ensureVisible(find.text('Надіслати ще раз'));
    await tester.tap(find.text('Надіслати ще раз'));
    await _settle(tester);
    expect(
        _sent('POST', '/answer').map((r) => jsonDecode(r.body)['user_id']),
        [12, 12]);
    expect(find.text('Правильно! +1 бал'), findsOneWidget);
    expect(find.text('Надіслати ще раз'), findsNothing);
  });

  testWidgets('409: текст сервера і нова загадка', (tester) async {
    var isClosed = false;
    _server = (request) async {
      if (request.method == 'POST') {
        isClosed = true;
        return _json({'message': 'Ця загадка вже закрита', 'error': 0}, 409);
      }
      return _json(_quiz(id: isClosed ? 42 : 41));
    };
    await _open(tester);
    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(find.text('Ця загадка вже закрита'), findsOneWidget);

    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/car-quiz/42/answer'), hasLength(1));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('без фото відповісти не можна, повтор завантажує його',
      (tester) async {
    var isOnline = false;
    await _open(tester,
        photo: () => isOnline
            ? SynchronousFuture(_image)
            : Future<ui.Image>.error(Exception('offline')));
    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/answer'), isEmpty);

    isOnline = true;
    await tester.tap(find.text('Завантажити ще раз'));
    await _settle(tester);
    expect(find.text('Завантажити ще раз'), findsNothing);
    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/answer'), hasLength(1));
  });

  testWidgets('фото ще вантажиться — відповісти не можна', (tester) async {
    await _open(tester, photo: () => Completer<ui.Image>().future);
    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/answer'), isEmpty);
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Завантажити ще раз'), findsOneWidget);
  });

  testWidgets('сторінка не завантажилась — «Завести знову»', (tester) async {
    _server = (_) async => http.Response('', 500);
    await _open(tester);
    _server = _ok;
    await tester.tap(find.text('Завести знову'));
    await _settle(tester);
    expect(find.text('Марія'), findsOneWidget);
  });

  testWidgets('загадки немає — рахунок і статистика працюють', (tester) async {
    _server = (request) async => request.url.path.endsWith('/stats')
        ? _json(_stats())
        : _json({
            'data': {
              'quiz': null,
              'me': {'points': 0, 'place': null, 'streak': 0},
            },
          });
    await _open(tester);
    expect(find.text('Сьогодні загадки немає. Зазирніть завтра'), findsOneWidget);
    await tester.tap(find.text('Статистика'));
    await _settle(tester);
    expect(find.text('Моя статистика'), findsOneWidget);
  });

  group('статистика', () {
    Future<void> openStats(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Статистика'));
      await tester.tap(find.text('Статистика'));
      await _settle(tester);
    }

    testWidgets('лише за кнопкою, помилка не заважає відповідати',
        (tester) async {
      _server = (request) async => request.url.path.endsWith('/stats')
          ? http.Response('', 500)
          : _ok(request);
      await _open(tester);
      expect(_sent('GET', '/stats'), isEmpty);

      await openStats(tester);
      expect(_sent('GET', '/stats'), hasLength(1));
      expect(find.text('Завести знову'), findsOneWidget);

      Navigator.of(tester.element(find.text('Завести знову'))).pop();
      await _settle(tester);
      await tester.tap(find.text('Марія'));
      await _settle(tester);
      expect(_sent('POST', '/answer'), hasLength(1));
    });

    testWidgets('свій рядок закріплений, поки його не видно в таблиці',
        (tester) async {
      final pinned = find.byKey(const ValueKey('quiz-my-pinned-row'));
      await _open(tester);
      await openStats(tester);
      final scroll = find.byType(CustomScrollView);

      await tester.drag(scroll, const Offset(0, -500));
      await _settle(tester);
      expect(pinned, findsOneWidget);
      expect(find.text('Учасник 30'), findsOneWidget);

      expect(find.text('70 балів'), findsOneWidget);

      // Свій рядок на екрані: закріплений зник, виділений лишився.
      await tester.drag(scroll, const Offset(0, -1375));
      await _settle(tester);
      expect(pinned, findsNothing);
      expect(find.text('Учасник 30').hitTestable(), findsOneWidget);

      // Кінець списку: видно всіх, хто грав.
      await tester.drag(scroll, const Offset(0, -900));
      await _settle(tester);
      expect(find.text('Учасник 40'), findsOneWidget);
      expect(find.text('Минулий місяць'), findsOneWidget);
    });

    testWidgets('свої бали й місце, у таблиці — бали або спроби',
        (tester) async {
      _server = (request) async => request.url.path.endsWith('/stats')
          ? _json({
              'data': {
                'top_points': [
                  {'place': 2, 'user': _user(_myId, 'Я'), 'points': 3},
                ],
                'top_tries': [
                  {'place': 1, 'user': _user(_myId, 'Я'), 'tries': 1},
                ],
                'my': {
                  'points': 3,
                  'place': 2,
                  'total_points': 52,
                  'first_count': 4,
                },
              },
            })
          : _ok(request);
      await _open(tester);
      await openStats(tester);
      String numberOver(String label) => tester
          .widgetList<Text>(find.descendant(
              of: find.ancestor(
                  of: find.text(label), matching: find.byType(MergeSemantics)),
              matching: find.byType(Text)))
          .first
          .data!;
      expect(numberOver('Бали за місяць'), '3');
      expect(numberOver('Місце за місяць'), '2');
      expect(numberOver('Бали за весь час'), '52');
      expect(numberOver('Перших відповідей'), '4');
      expect(find.text('3 бали'), findsOneWidget);

      await tester.tap(find.text('Найактивніші'));
      await _settle(tester);
      expect(find.text('1 спроба'), findsOneWidget);
      expect(numberOver('Бали за місяць'), '3');
    });

    testWidgets('рекорд відкриває повну таблицю', (tester) async {
      await _open(tester);
      await openStats(tester);
      expect(find.text('31 день'), findsOneWidget);
      expect(find.text('9 разів'), findsOneWidget);

      await tester.tap(find.text('31 день'));
      await _settle(tester);
      expect(find.text('Учасник 7').hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('quiz-my-pinned-row')).hitTestable(),
          findsOneWidget);
    });

    testWidgets('початок місяця без гравців', (tester) async {
      _server = (request) async => request.url.path.endsWith('/stats')
          ? _json({'data': {}})
          : _ok(request);
      await _open(tester);
      await openStats(tester);
      expect(find.text('Ще ніхто не грав цього місяця'), findsOneWidget);
      expect(find.text('Ще ніхто не відповів'), findsOneWidget);
      expect(find.text('Рекорди'), findsNothing);
      expect(find.text('Минулий місяць'), findsNothing);
    });
  });

  for (final (size, scale) in [
    (const Size(320, 640), 1.0),
    (const Size(360, 740), 1.3),
    (const Size(390, 844), 1.0),
    (const Size(820, 1180), 1.0),
  ]) {
    testWidgets('$size, шрифт $scale: усі варіанти видно без прокрутки',
        (tester) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.getRect(find.text('Іван Бондар')).bottom,
          lessThan(size.height));
      expect(tester.getSize(find.byType(Image)).height,
          greaterThanOrEqualTo(180));

      await tester.tap(find.text('Марія'));
      await _settle(tester);
      await tester.dragUntilVisible(find.text('Статистика'),
          find.byType(ListView), const Offset(0, -100));
      await _settle(tester);
      await tester.tap(find.text('Статистика'));
      await _settle(tester);
      expect(find.text('Моя статистика'), findsOneWidget);
    });
  }

  test('відмінювання', () {
    expect([1, 3, 5, 11, 21, 112].map(quizPoints), [
      '1 бал', '3 бали', '5 балів', '11 балів', '21 бал', '112 балів', //
    ]);
  });
}
