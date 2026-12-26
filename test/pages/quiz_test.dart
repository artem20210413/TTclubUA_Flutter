import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/Cache/HomeBannersCache.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/card/PromoCard.dart';
import 'package:tt_club_ua/components/card/UserAvatar.dart';
import 'package:tt_club_ua/components/statistic/TTGoalCard.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';
import 'package:tt_club_ua/pages/Nav/Home/Quiz/QuizPage.dart';
import 'package:tt_club_ua/pages/Nav/Home/Quiz/quiz_widgets.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Profile.dart';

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
            _user(90, 'Марія'),
            _user(12, 'Олег Коваль'),
            _user(7, 'Іван Бондар'),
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
      'my': {
        'points': 70,
        'place': 30,
        'total_points': 152,
        'first_count': 4,
        'answered': 40,
        'correct': 22,
        'percent': 55,
        'streak': 7,
        'best_streak': 12,
      },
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
    expect(find.text('Чия це TT?'), findsOneWidget);
    expect(find.text('Одна спроба. Першому +3, решті +1'), findsOneWidget);
    expect(find.textContaining('Нова загадка '), findsOneWidget);
    expect(find.byType(CircleAvatar), findsNWidgets(3));
    expect(find.textContaining('Вгадали'), findsNothing);
    expect(find.textContaining('AA0001AA'), findsNothing);
    expect(find.textContaining('14 балів за місяць', findRichText: true),
        findsOneWidget); // місця ще немає
    expect(find.text('7 днів'), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });

  testWidgets('три швидкі натискання — одна відповідь', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Марія'));
    await tester.tap(find.text('Олег'));
    await tester.tap(find.text('Марія'));
    await _settle(tester);

    final sent = _sent('POST', '/car-quiz/41/answer');
    expect(sent, hasLength(1));
    expect(jsonDecode(sent.single.body), {'user_id': 90});
    expect(find.text('Не вгадано'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.text('TTS MK2 · AA0001AA · серія триває'), findsOneWidget);
    expect(find.textContaining('Вгадали 12 з 20'), findsOneWidget);

    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(_sent('POST', '/answer'), hasLength(1));
    expect(find.byType(Profile), findsNothing);
  });

  testWidgets('після відповіді власник більший і відкриває профіль',
      (tester) async {
    await _open(tester);
    double sizeOf(int id) => tester
        .getSize(find.descendant(
            of: find.byKey(ValueKey(id)), matching: find.byType(CircleAvatar)))
        .width;
    expect(sizeOf(12), sizeOf(90));
    final before = tester.getTopLeft(find.text('Марія'));

    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(sizeOf(12), greaterThan(sizeOf(90)));
    expect(tester.getTopLeft(find.text('Марія')), before);

    await tester.tap(find.text('Олег'));
    await _settle(tester);
    expect(
        tester.widget<Profile>(find.byType(Profile, skipOffstage: false)).id,
        12);
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('до відповіді ініціали, фото — лише після', (tester) async {
    // Самих фото в тестах немає, важливо лише, чи їх показують.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is! NetworkImageLoadException) onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);
    Map<String, dynamic> withPhotos(Map<String, dynamic> body) {
      for (final option in body['data']['quiz']['options'] as List) {
        option['profile_image'] = 'https://x/avatar-${option['id']}.webp';
      }
      return body;
    }

    _server = (request) async => _json(withPhotos(
        _quiz(result: request.method == 'POST' ? _result(90) : null)));
    await _open(tester);
    expect(find.text('М'), findsOneWidget);
    expect(find.text('ОК'), findsOneWidget);
    expect(find.text('ІБ'), findsOneWidget);
    expect(find.byType(UserAvatar), findsNothing);

    await tester.tap(find.text('Марія'));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(UserAvatar), findsNWidgets(3));
    expect(find.text('ОК'), findsNothing);
    FlutterError.onError = onError;
  });

  testWidgets('час вийшов — нова загадка просить себе сама, один раз',
      (tester) async {
    _server = (_) async {
      final body = _quiz();
      (body['data']['quiz'] as Map)['closes_at'] =
          DateTime.now().subtract(const Duration(minutes: 1)).toIso8601String();
      return _json(body);
    };
    await _open(tester);
    expect(_requests, hasLength(1));
    await tester.pump(const Duration(seconds: 30));
    await _settle(tester);
    expect(_requests, hasLength(2));
    await tester.pump(const Duration(seconds: 90));
    await _settle(tester);
    expect(_requests, hasLength(2));
  });

  testWidgets('вібрація: вгадав — двічі легко, не вгадав — один раз',
      (tester) async {
    final played = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        played.add('${call.arguments}'.split('.').last);
      }
      return null;
    });
    addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await _open(tester);
    await tester.tap(find.text('Олег'));
    await _settle(tester);
    expect(played, ['lightImpact', 'lightImpact']);
    played.clear();

    await tester.pumpWidget(const SizedBox());
    await _open(tester);
    await tester.tap(find.text('Марія'));
    await _settle(tester);
    expect(played, ['mediumImpact']);

    // Уже відповіли раніше: просто відкрили сторінку.
    _server = (_) async => _json(_quiz(result: _result(90)));
    await tester.pumpWidget(const SizedBox());
    await _open(tester);
    expect(played, hasLength(1));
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
    await tester.tap(find.text('Олег'));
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
    await tester.tap(find.byTooltip('Статистика'));
    await _settle(tester);
    expect(find.text('Рекорди'), findsOneWidget);
  });

  group('статистика', () {
    Future<void> openStats(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Статистика'));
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
      final scroll = find.byType(CustomScrollView).last;

      await tester.drag(scroll, const Offset(0, -300));
      await _settle(tester);
      expect(pinned, findsOneWidget);
      expect(find.descendant(of: pinned, matching: find.text('Ти')),
          findsOneWidget);
      expect(find.text('70 балів'), findsOneWidget);

      // Свій рядок на екрані: закріплений зник, виділений лишився.
      for (var i = 0;
          i < 20 && find.text('Учасник 33').hitTestable().evaluate().isEmpty;
          i++) {
        await tester.drag(scroll, const Offset(0, -150));
        await _settle(tester);
      }
      expect(pinned, findsNothing);
      expect(find.text('Ти').hitTestable(), findsOneWidget);

      // Кінець списку: видно всіх, хто грав.
      await tester.drag(scroll, const Offset(0, -2500));
      await _settle(tester);
      expect(find.text('Учасник 40').hitTestable(), findsOneWidget);
    });

    testWidgets('місяць: перші троє на п\'єдесталі, решта у списку, є ціль',
        (tester) async {
      await _open(tester);
      await openStats(tester);
      for (var i = 1; i <= 4; i++) {
        expect(find.text('Учасник $i'), findsOneWidget);
      }
      expect(find.text('30 місце, ще 27 балів до третього місця'),
          findsOneWidget);
      expect(find.text('70 балів · 20 спроб'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(find.text('Сьогодні вгадали 2 з 20'), findsOneWidget);
      expect(find.text('Перша відповідь: Андрій'), findsOneWidget);

      await tester.tap(find.text('Найактивніші'));
      await _settle(tester);
      expect(find.text('49 спроб'), findsNothing); // останній у списку
      expect(find.text('10 спроб').hitTestable(), findsOneWidget);
      Navigator.of(tester.element(find.text('10 спроб'))).pop();
      await _settle(tester);

      await tester.tap(find.text('Минулий місяць'));
      await _settle(tester);
      expect(find.text('Учасник 5').hitTestable(), findsOneWidget);
    });

    testWidgets('спільне перше місце: «+1» і всі за натисканням',
        (tester) async {
      _server = (request) async => request.url.path.endsWith('/stats')
          ? _json({
              'data': {
                'top_points': [
                  {'place': 1, 'user': _user(8, 'Богдан'), 'points': 3},
                  {'place': 1, 'user': _user(_myId, 'Я'), 'points': 3},
                  {'place': 3, 'user': _user(9, 'Вадим'), 'points': 1},
                ],
                'today': {
                  'answered_count': 1,
                  'correct_count': 1,
                  'first': _user(_myId, 'Я'),
                  'correct': [_user(_myId, 'Я')],
                },
                'my': {'points': 3, 'place': 1},
              },
            })
          : _ok(request);
      await _open(tester);
      await openStats(tester);
      expect(find.text('Ти на першому місці'), findsOneWidget);
      expect(find.text('Перша відповідь твоя'), findsOneWidget);
      expect(find.text('100%'), findsNothing);
      expect(find.text('Богдан'), findsNothing);
      expect(find.text('Вадим'), findsOneWidget);

      await tester.tap(find.text('+1'));
      await _settle(tester);
      expect(find.text('1 місце'), findsOneWidget);
      expect(find.text('Богдан').hitTestable(), findsOneWidget);
    });

    testWidgets('вкладка «Я»: влучність, серія й бали', (tester) async {
      await _open(tester);
      await openStats(tester);
      await tester.tap(find.text('Я').last);
      await _settle(tester);
      String valueOf(String label) => tester
          .widgetList<Text>(find.descendant(
              of: find.ancestor(
                  of: find.text(label), matching: find.byType(MergeSemantics)),
              matching: find.byType(Text)))
          .last
          .data!;
      expect(find.text('55%'), findsOneWidget);
      expect(find.text('Вгадано 22 з 40'), findsOneWidget);
      expect(find.text('Серія 7 днів'), findsOneWidget);
      expect(find.text('рекорд 12'), findsOneWidget);
      expect(find.text('Ще 6 днів, і буде новий рекорд'), findsOneWidget);
      expect(valueOf('Місце за місяць'), '30');
      expect(valueOf('Бали за місяць'), '70');
      expect(valueOf('Бали за весь час'), '152');
      expect(valueOf('Перших відповідей'), '4');
    });

    testWidgets('рекорд відкриває повну таблицю', (tester) async {
      await _open(tester);
      await openStats(tester);
      await tester.tap(find.text('Рекорди'));
      await _settle(tester);
      expect(find.text('31 день'), findsNWidgets(3));
      expect(find.text('9 разів'), findsNWidgets(2));

      await tester.tap(find.text('Найдовша серія'));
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
      expect(find.text('Дай відповідь – і ти в таблиці місяця'),
          findsOneWidget);
      expect(find.text('Ще ніхто не відповів'), findsOneWidget);
      expect(find.text('Минулий місяць'), findsNothing);

      await tester.tap(find.text('Я').last);
      await _settle(tester);
      expect(find.text('Ще жодної відповіді'), findsOneWidget);
      expect(find.text('Серії ще немає'), findsOneWidget);
      await tester.tap(find.text('Рекорди'));
      await _settle(tester);
      expect(find.text('Рекордів ще немає'), findsOneWidget);
    });
  });

  for (final (size, scale) in [
    (const Size(320, 640), 1.0),
    (const Size(360, 740), 1.3),
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.5),
    (const Size(820, 1180), 1.0),
  ]) {
    testWidgets('$size, шрифт $scale: усі варіанти видно без прокрутки',
        (tester) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.getRect(find.text('Бондар')).bottom,
          lessThan(size.height));
      expect(tester.getSize(find.byType(Image)).height,
          greaterThanOrEqualTo(180));
      final line = find.textContaining('14 балів', findRichText: true);
      await tester.scrollUntilVisible(line, 100,
          scrollable: find.byType(Scrollable).first);
      expect(line, findsOneWidget);

      await tester.tap(find.text('Марія'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Статистика'));
      await _settle(tester);
      expect(find.text('Рекорди'), findsOneWidget);
    });
  }

  test('скільки лишилось до нової загадки', () {
    final now = DateTime(2026, 12, 26, 9, 41);
    String left(int minutes) =>
        quizTimeLeft(now.add(Duration(minutes: minutes)), now);
    expect(left(139), 'через 2 год 19 хв');
    expect(left(60), 'через 1 год');
    expect(left(5), 'через 5 хв');
    expect(quizTimeLeft(now.add(const Duration(seconds: 10)), now),
        'через 1 хв');
    expect(left(0), 'о 09:41');
    expect(left(60 * 30), 'о 15:41');
  });

  test('ціль: скільки до вищого місця', () {
    String goal(int place, int value, Map<int, int> top) => goalTitle(
        place: place, value: value, top: top, format: quizPoints);
    expect(goal(2, 12, {1: 17, 2: 12}), 'Ще 5 балів до першого місця');
    expect(goal(3, 1, {1: 3, 3: 1}), 'Ще 2 бали до першого місця');
    expect(goal(9, 1, {1: 9, 2: 5, 3: 4}),
        '9 місце, ще 3 бали до третього місця');
  });

  test('відмінювання', () {
    expect([1, 3, 5, 11, 21, 112].map(quizPoints), [
      '1 бал', '3 бали', '5 балів', '11 балів', '21 бал', '112 балів', //
    ]);
  });
}
