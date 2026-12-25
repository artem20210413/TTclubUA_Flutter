import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/buttons/GlassFabFloatingButton.dart';
import 'package:tt_club_ua/pages/Nav/Mention/Profile.dart';
import 'package:tt_club_ua/pages/Nav/Mention/SendMention.dart';

Map<String, dynamic> _car(int id, String plate) => {
      'id': id,
      'license_plate': plate,
      'personalized_license_plate': null,
      'gene': {'id': 1, 'name': '8J'},
      'model': {'id': 1, 'name': 'TT Coupe quattro'},
      'color': {'id': 1, 'name': 'Чорний', 'hex': '#111111'},
      'imageUrls': [],
    };

Map<String, dynamic> _user(int id, {bool active = true, List? roles}) => {
      'id': id,
      'name': 'Олена',
      'active': active,
      'roles': roles ?? [],
      'cities': [
        {'id': 1, 'name': 'Київ'}
      ],
      'cars': [_car(11, 'AA 0011 TT'), _car(12, 'AA 0012 TT')],
    };

final _button = find.text('ФА-ФА');

void main() {
  late List<http.Request> sent;
  // Спільний клієнт застосунку живе з першого тесту, тож відповіді — тут,
  // а не в параметрах [run].
  late Map<String, dynamic> me;
  late Map<String, dynamic> other;

  Future<void> run(
    WidgetTester t, {
    required int id,
    required Future<void> Function() body,
    bool active = true,
    bool fromFaFa = true,
    List roles = const [],
    Size size = const Size(390, 844),
  }) async {
    sent = [];
    me = _user(7, roles: roles);
    other = _user(9, active: active);
    SharedPreferences.setMockInitialValues({});
    await UserStorage.saveToken('t');
    await UserStorage.saveUserInfo(me);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await http.runWithClient(() async {
      await t.pumpWidget(MaterialApp(home: Profile(id: id, fromFaFa: fromFaFa)));
      await _settle(t);
      await body();
    },
        () => MockClient((request) async {
              if (request.method == 'POST') {
                sent.add(request);
                return http.Response('{}', 200);
              }
              return http.Response(
                jsonEncode({
                  'data':
                      request.url.path.endsWith('/9') ? other : {'user': me},
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }));
  }

  testWidgets('кнопка другого авто: екран із ним, після відправлення профіль',
      (t) async {
    await run(t, id: 9, body: () async {
      await t.drag(find.text('AA 0011 TT'), const Offset(-330, 0));
      await _settle(t);
      await t.tap(_button.last);
      await _settle(t);

      final screen =
          t.widget<SendMentionScreen>(find.byType(SendMentionScreen));
      expect(screen.dto.id, '12');
      expect(screen.dto.licensePlate, 'AA 0012 TT');
      expect(screen.dto.user.id, 9);
      expect(screen.dto.user.name, 'Олена');
      expect(screen.dto.user.citiesText, 'Київ');

      final send = find.descendant(
          of: find.byType(SendMentionScreen), matching: _button);
      await t.ensureVisible(send);
      await t.pump();
      await t.tap(send);
      await _settle(t);
      expect(sent.single.url.path, endsWith('/12'));
      expect(find.byType(SendMentionScreen), findsNothing);
      expect(find.byType(Profile), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
    });
  });

  testWidgets('профіль відкрито не з пуша: кнопки немає', (t) async {
    await run(t, id: 9, fromFaFa: false, body: () async {
      expect(find.text('AA 0011 TT'), findsOneWidget);
      expect(_button, findsNothing);
    });
  });

  testWidgets('у своєму профілі кнопки немає', (t) async {
    await run(t, id: 7, body: () async {
      expect(find.text('AA 0011 TT'), findsOneWidget);
      expect(_button, findsNothing);
    });
  });

  testWidgets('тому, хто вийшов з клубу, кнопки немає', (t) async {
    await run(t, id: 9, active: false, body: () async {
      expect(find.text('AA 0011 TT'), findsOneWidget);
      expect(_button, findsNothing);
    });
  });

  testWidgets('гортання авто з кнопки не лишає її натиснутою', (t) async {
    await run(t, id: 9, body: () async {
      final gesture = await t.startGesture(t.getCenter(_button.first));
      await t.pump(const Duration(milliseconds: 200));
      expect(t.widget<Text>(_button.first).style!.color, Colors.black);
      await gesture.moveBy(const Offset(-40, 0));
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.up();
      await _settle(t);
      expect(find.byType(SendMentionScreen), findsNothing);
      expect(t.widget<Text>(_button.first).style!.color, isNot(Colors.black));
    });
  });

  testWidgets('картка авто вміщується зі шрифтом 150%', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await run(t, id: 9, body: () async {
      expect(_button, findsWidgets);
    });
  });

  for (final size in [const Size(320, 568), const Size(360, 640)]) {
    testWidgets(
        'адмін на ${size.width.toInt()}: кнопку видно і можна натиснути',
        (t) async {
      await run(t, id: 9, roles: ['admin'], size: size, body: () async {
        expect(find.byType(GlassFabFloatingButton), findsOneWidget);
        await t.drag(find.text('Олена'), const Offset(0, -600));
        await _settle(t);
        await t.tap(_button.first);
        await _settle(t);
        expect(find.byType(SendMentionScreen), findsOneWidget);
      });
    });
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 25; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}
