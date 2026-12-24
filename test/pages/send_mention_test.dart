import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/Search/CarSearchDto.dart';
import 'package:tt_club_ua/pages/Nav/Mention/SendMention.dart';

import '../helpers/fake_photos.dart';

void main() {
  late FakePhotos photos;
  late Directory dir;
  late FutureOr<http.Response> Function() onSend;
  late List<http.Request> sent;

  setUp(() {
    SharedPreferences.setMockInitialValues({'token': 't'});
    dir = Directory.systemTemp.createTempSync('send_mention');
    photos = FakePhotos(dir);
    sent = [];
    onSend = () => http.Response('{}', 200);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  void run(String name, Future<void> Function(WidgetTester t) body) =>
      testWidgets(
          name,
          (t) => http.runWithClient(
              () => body(t),
              () => MockClient((request) async {
                    sent.add(request);
                    return onSend();
                  })));

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 15)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pump();
    await t.tap(finder);
    await settle(t);
  }

  Future<void> open(WidgetTester t, {Size size = const Size(390, 844)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dto = CarSearchDto.fromJson({
      'id': 7,
      'license_plate': 'AA 1234 TT',
      'gene': {'name': '8J'},
      'model': {'name': 'TT'},
      'imageUrls': [],
      'user': {'id': 7, 'name': 'Олена', 'active': true},
    });
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => SendMentionScreen(dto: dto))),
            child: const Text('відкрити'),
          ),
        ),
      ),
    ));
    await tap(t, find.text('відкрити'));
  }

  run('фото з камери надсилається, а тимчасовий файл зникає', (t) async {
    await open(t);
    await tap(t, find.text('Зняти фото'));
    expect(find.byTooltip('Зняти інше'), findsOneWidget);
    final first = photos.lastShot!;

    await tap(t, find.byTooltip('Зняти інше'));
    expect(first.existsSync(), isFalse);

    await tap(t, find.text('ФА-ФА'));
    expect(latin1.decode(sent.single.bodyBytes),
        contains('filename="shot_2.png"'));
    await t.pumpAndSettle();
    await settle(t);
    expect(find.byType(SendMentionScreen), findsNothing);
    expect(photos.lastShot!.existsSync(), isFalse);
  });

  run('камеру закрили без знімка: форма без змін', (t) async {
    photos.isCancelled = true;
    await open(t);
    await tap(t, find.text('Зняти фото'));
    expect(find.text('Зняти фото'), findsOneWidget);
  });

  run('без доступу до камери: повідомлення, галерея працює', (t) async {
    photos.cameraError = 'camera_access_denied';
    final file = photos.addToGallery();
    await open(t);
    await tap(t, find.text('Зняти фото'));
    expect(find.text('Немає доступу до камери'), findsOneWidget);
    await tap(t, find.text('З галереї'));
    await tap(t, find.text('ФА-ФА'));
    expect(latin1.decode(sent.single.bodyBytes),
        contains('filename="gallery.png"'));
    await t.pumpAndSettle();
    await settle(t);
    expect(file.existsSync(), isTrue);
  });

  run('немає мережі: знімок лишається, можна надіслати ще раз', (t) async {
    onSend = () => throw const SocketException('offline');
    await open(t);
    await tap(t, find.text('Зняти фото'));
    await tap(t, find.text('ФА-ФА'));
    expect(find.textContaining('Не вдалося надіслати'), findsOneWidget);
    expect(find.byTooltip('Зняти інше'), findsOneWidget);

    onSend = () => http.Response('{}', 200);
    await t.pump(const Duration(seconds: 4));
    await settle(t);
    await tap(t, find.text('ФА-ФА'));
    expect(sent, hasLength(2));
    await t.pumpAndSettle();
    expect(find.byType(SendMentionScreen), findsNothing);
  });

  run('блок фото вміщується на вузькому екрані', (t) async {
    await open(t, size: const Size(320, 568));
    await t.ensureVisible(find.text('З галереї'));
    await t.pump();
    expect(t.getRect(find.text('З галереї')).right, lessThanOrEqualTo(320));
  });
}
