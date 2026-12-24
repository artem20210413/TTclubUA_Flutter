import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/components/buttons/CircleButton.dart';
import 'package:tt_club_ua/components/card/CarCompactRow.dart';
import 'package:tt_club_ua/components/viewers/ZoomablePhoto.dart';
import 'package:tt_club_ua/pages/Nav/Mention/QuickFaFaScreen.dart';

import '../helpers/fake_photos.dart';

Map<String, dynamic> _car(int id, String name, {bool active = true}) => {
      'id': id,
      'license_plate': 'AA 000$id TT',
      'gene': {'name': '8J'},
      'model': {'name': 'TT'},
      'imageUrls': [],
      'user': {'id': id, 'name': name, 'active': active},
    };

http.Response _json(Object data) =>
    http.Response.bytes(utf8.encode(jsonEncode({'data': data})), 200,
        headers: {'content-type': 'application/json'});

void main() {
  late FakePhotos photos;
  late Directory dir;

  /// Відповіді сервера, кожен тест задає свої.
  late FutureOr<http.Response> Function(String query) onSearch;
  late FutureOr<http.Response> Function(http.Request request) onSend;
  late List<String> searches;
  late List<http.Request> sent;

  // Спільний клієнт застосунку створюється один раз, тож і зона одна на всі.
  final client = MockClient((request) async {
    if (request.url.path.contains('mention')) {
      sent.add(request);
      return onSend(request);
    }
    final query = request.url.queryParameters['search']!;
    searches.add(query);
    return onSearch(query);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'token': 't'});
    dir = Directory.systemTemp.createTempSync('quick_fafa');
    photos = FakePhotos(dir);
    searches = [];
    sent = [];
    onSearch = (_) => _json([_car(7, 'Олена')]);
    onSend = (_) => http.Response('{}', 200);
  });
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  void run(String name, Future<void> Function(WidgetTester t) body) =>
      testWidgets(name, (t) => http.runWithClient(() => body(t), () => client));

  /// Читання файлу й мережа йдуть справжнім часом, екран — тестовим.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 15)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester t, {Size size = const Size(390, 844)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => QuickFaFaScreen.open(context),
            child: const Text('відкрити'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('відкрити'));
    await settle(t);
  }

  Finder numberField() => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Номер авто');

  Future<void> search(WidgetTester t, String number) async {
    await t.enterText(numberField(), number);
    await t.pump();
    await t.tap(find.byType(CircleButton));
    await settle(t);
  }

  run('знімок, номер, відправлення зі знімком і текстом', (t) async {
    await open(t);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    expect(photos.shots, 1);

    // Сам пошук не запускається, лише кнопкою або клавішею «Знайти».
    await t.enterText(numberField(), '1234');
    await settle(t);
    expect(searches, isEmpty);
    await t.tap(find.byType(CircleButton));
    await settle(t);
    expect(searches, ['1234']);
    expect(find.text('Олена'), findsOneWidget);

    await t.enterText(find.byType(TextFormField), 'Привіт!');
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(sent.single.url.path, endsWith('/7'));
    final body = latin1.decode(sent.single.bodyBytes);
    expect(body, contains('filename="shot_1.png"'));
    expect(utf8.decode(sent.single.bodyBytes, allowMalformed: true),
        contains('Привіт!'));

    await t.pumpAndSettle();
    expect(find.byType(QuickFaFaScreen), findsNothing);
    expect(find.text('Вітання передано'), findsOneWidget);
    await settle(t);
    expect(photos.lastShot!.existsSync(), isFalse);
  });

  run('після помилки знімок, авто й текст лишаються, повтор проходить',
      (t) async {
    onSend = (_) => throw const SocketException('offline');
    await open(t);
    await search(t, '1234');
    await t.enterText(find.byType(TextFormField), 'Привіт!');
    await t.tap(find.text('ФА-ФА'));
    await settle(t);

    expect(find.textContaining('Не вдалося надіслати'), findsOneWidget);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    expect(find.text('Олена'), findsOneWidget);
    expect(find.text('Привіт!'), findsOneWidget);
    expect(photos.lastShot!.existsSync(), isTrue);

    onSend = (_) => http.Response('{}', 200);
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(sent, hasLength(2));
    await t.pumpAndSettle();
    expect(find.byType(QuickFaFaScreen), findsNothing);
  });

  run('кілька натискань надсилають одну, вийти під час відправлення не можна',
      (t) async {
    final answer = Completer<http.Response>();
    onSend = (_) => answer.future;
    await open(t);
    await search(t, '1234');
    final button = t.getCenter(find.text('ФА-ФА'));
    for (var i = 0; i < 5; i++) {
      await t.tapAt(button);
    }
    await settle(t);
    expect(sent, hasLength(1));
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(QuickFaFaScreen), findsOneWidget);
    expect(find.text('Закрити без відправки?'), findsNothing);

    // Сервер мовчить: через хвилину окремий текст, без автоповтору.
    await t.pump(const Duration(seconds: 61));
    await settle(t);
    expect(find.textContaining('вже надіслана'), findsOneWidget);
    expect(sent, hasLength(1));
  });

  run('пізня відповідь на старий номер не показується', (t) async {
    final late = Completer<http.Response>();
    onSearch =
        (q) => q == '1234' ? late.future : _json([_car(8, 'Новий власник')]);
    await open(t);
    await search(t, '1234');
    await search(t, '1235');
    expect(find.text('Новий власник'), findsOneWidget);
    late.complete(_json([_car(7, 'Старий власник')]));
    await settle(t);
    expect(find.text('Новий власник'), findsOneWidget);
    expect(find.text('Старий власник'), findsNothing);
  });

  run('кілька авто: надсилається обране', (t) async {
    onSearch = (_) => _json([_car(1, 'Перший'), _car(2, 'Другий')]);
    await open(t);
    await search(t, '1234');
    expect(find.byType(CarCompactRow), findsNWidgets(2));
    await t.tap(find.text('Другий'));
    await settle(t);
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(sent.single.url.path, endsWith('/2'));
  });

  run('обрали не те авто: зі списку береться інше, текст і знімок на місці',
      (t) async {
    onSearch = (_) => _json([_car(1, 'Перший'), _car(2, 'Другий')]);
    await open(t);
    await search(t, '1234');
    await t.tap(find.text('Перший'));
    await settle(t);
    await t.enterText(find.byType(TextFormField), 'Привіт!');
    await t.tap(find.text('Змінити'));
    await settle(t);
    expect(find.byType(CarCompactRow), findsNWidgets(2));
    await t.tap(find.text('Другий'));
    await settle(t);
    expect(find.text('Привіт!'), findsOneWidget);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(sent.single.url.path, endsWith('/2'));
    expect(searches, hasLength(1));
  });

  run('знайшлось лише одне й не те: «Змінити» повертає до номера', (t) async {
    await open(t);
    await search(t, '1234');
    await t.tap(find.text('Змінити'));
    await settle(t);
    expect(find.text('1234'), findsOneWidget);
    expect(find.text('ФА-ФА'), findsNothing);
    onSearch = (_) => _json([_car(8, 'Новий власник')]);
    await search(t, '1235');
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(sent.single.url.path, endsWith('/8'));
  });

  run('нікого не знайдено, номер можна виправити', (t) async {
    onSearch = (_) => _json([]);
    await open(t);
    await search(t, '1234');
    expect(find.text('Ця ТТ ще не в гаражі...'), findsOneWidget);
    expect(find.text('1234'), findsOneWidget);
    expect(t.testTextInput.isVisible, isTrue);
    await t.enterText(numberField(), '123');
    await t.pump();
  });

  run('пошук без мережі: повідомлення і повтор', (t) async {
    onSearch = (_) => throw const SocketException('offline');
    await open(t);
    await search(t, '1234');
    expect(find.text('1234'), findsOneWidget);
    onSearch = (_) => _json([_car(7, 'Олена')]);
    expect(find.textContaining('Не вдалося знайти'), findsOneWidget);
    // Сповіщення не закриває лупу: повторити можна одразу.
    await t.tap(find.byType(CircleButton));
    await settle(t);
    expect(find.text('Олена'), findsOneWidget);
  });

  run('неактивному власнику надіслати не можна', (t) async {
    onSearch = (_) => _json([_car(7, 'Олена', active: false)]);
    await open(t);
    await search(t, '1234');
    expect(find.textContaining('не бажає бути частиною клубу'), findsOneWidget);
    expect(find.text('ФА-ФА'), findsNothing);
  });

  run('іменний номер літерами, пошук із клавіатури', (t) async {
    await open(t);
    await t.enterText(numberField(), 'AUDI');
    await settle(t);
    expect(searches, isEmpty);
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    expect(searches, ['AUDI']);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    expect(find.text('Олена'), findsOneWidget);
  });

  run('перезняти: номер лишається, старий знімок видалено', (t) async {
    await open(t);
    final first = photos.lastShot!;
    await t.enterText(numberField(), '12');

    // Камеру закрили без знімка: попередній лишається.
    photos.isCancelled = true;
    await t.tap(find.byTooltip('Перезняти'));
    await settle(t);
    expect(find.text('12'), findsOneWidget);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    expect(first.existsSync(), isTrue);

    photos.isCancelled = false;
    await t.tap(find.byTooltip('Перезняти'));
    await settle(t);
    expect(find.text('12'), findsOneWidget);
    expect(first.existsSync(), isFalse);
    expect(photos.lastShot!.existsSync(), isTrue);
  });

  run('камеру закрили: вибір, з якого можна вийти без запитання', (t) async {
    photos.isCancelled = true;
    await open(t);
    expect(find.text('Зняти'), findsOneWidget);
    expect(find.text('Обрати з галереї'), findsOneWidget);
    expect(find.text('Продовжити без фото'), findsOneWidget);
    await t.tap(find.byTooltip('Закрити'));
    await t.pumpAndSettle();
    expect(find.byType(QuickFaFaScreen), findsNothing);
  });

  run('вихід зі знімком питає', (t) async {
    await open(t);
    await t.binding.handlePopRoute();
    await settle(t);
    await t.tap(find.text('Залишитись'));
    await settle(t);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    await t.tap(find.byTooltip('Закрити'));
    await settle(t);
    await t.tap(find.text('Закрити'));
    await t.pumpAndSettle();
    expect(find.byType(QuickFaFaScreen), findsNothing);
    await settle(t);
    expect(photos.lastShot!.existsSync(), isFalse);
  });

  run('без доступу до камери: налаштування або без фото', (t) async {
    photos.cameraError = 'camera_access_denied';
    await open(t);
    expect(find.text('Немає доступу до камери'), findsOneWidget);
    expect(find.text('Відкрити налаштування'), findsOneWidget);
    await t.tap(find.text('Продовжити без фото'));
    await settle(t);
    await search(t, '1234');
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(utf8.decode(sent.single.bodyBytes), isNot(contains('filename')));
  });

  run('почали без фото: його можна додати до обраного авто', (t) async {
    photos.isCancelled = true;
    await open(t);
    await t.tap(find.text('Продовжити без фото'));
    await settle(t);
    await search(t, '1234');
    await t.enterText(find.byType(TextFormField), 'Привіт!');
    photos.isCancelled = false;
    await t.tap(find.text('Зняти фото'));
    await settle(t);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    expect(find.text('Олена'), findsOneWidget);
    expect(find.text('Привіт!'), findsOneWidget);
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(latin1.decode(sent.single.bodyBytes),
        contains('filename="shot_1.png"'));
  });

  run('без фото вміщується на 320 із клавіатурою', (t) async {
    photos.isCancelled = true;
    await open(t, size: const Size(320, 568));
    await t.tap(find.text('Продовжити без фото'));
    await settle(t);
    // Поле номера внизу, одразу над клавіатурою.
    t.view.viewInsets = const FakeViewPadding(bottom: 260);
    await settle(t);
    expect(t.getRect(numberField()).bottom, inInclusiveRange(220, 308));
    await search(t, '1234');
    t.view.viewInsets = FakeViewPadding.zero;
    await settle(t);
    onSend = (_) => throw const SocketException('offline');
    await t.tap(find.text('ФА-ФА'));
    await settle(t);

    // Найтісніше: помилка, клавіатура і поле тексту разом.
    await t.showKeyboard(find.byType(TextFormField));
    t.view.viewInsets = const FakeViewPadding(bottom: 260);
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.textContaining('Не вдалося надіслати'), findsOneWidget);
    // Сповіщення зникає саме, і поле тексту знову видно.
    await t.pump(const Duration(seconds: 4));
    await settle(t);
    expect(find.textContaining('Не вдалося надіслати'), findsNothing);
    expect(find.byType(TextFormField).hitTestable(), findsOneWidget);
    expect(find.text('ФА-ФА').hitTestable(), findsOneWidget);
    // Поле не перестворилось: клавіатура не закриється сама.
    expect(t.testTextInput.isVisible, isTrue);
  });

  run('фото з галереї: надсилається, але сам файл не видаляється', (t) async {
    photos.isCancelled = true;
    await open(t);
    // Галерею закрили без вибору.
    await t.tap(find.text('Обрати з галереї'));
    await settle(t);
    expect(find.text('Зняти'), findsOneWidget);

    final file = photos.addToGallery();
    await t.tap(find.text('Обрати з галереї'));
    await settle(t);
    expect(find.byType(ZoomablePhoto), findsOneWidget);
    await search(t, '1234');
    await t.tap(find.text('ФА-ФА'));
    await settle(t);
    expect(latin1.decode(sent.single.bodyBytes),
        contains('filename="gallery.png"'));
    await t.pumpAndSettle();
    await settle(t);
    expect(find.byType(QuickFaFaScreen), findsNothing);
    expect(file.existsSync(), isTrue);
  });

  for (final size in const [Size(320, 568), Size(360, 640)]) {
    run('вміщується на ${size.width.toInt()}, також із клавіатурою', (t) async {
      await open(t, size: size);
      expect(t.takeException(), isNull);
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      await settle(t);
      expect(t.getSize(find.byType(ZoomablePhoto)).height,
          greaterThanOrEqualTo(160));
      expect(find.byType(CircleButton).hitTestable(), findsOneWidget);
      await search(t, '1234');
      await t.showKeyboard(find.byType(TextFormField));
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.text('ФА-ФА').hitTestable(), findsOneWidget);
    });
  }
}
