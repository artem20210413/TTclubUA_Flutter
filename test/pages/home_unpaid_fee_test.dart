import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';
import 'package:tt_club_ua/pages/Nav/Home/AnnualFeePage.dart';

final _notice = find.text('Річний внесок не внесено');

Future<void> _open(WidgetTester tester, Map<String, dynamic> user) async {
  SharedPreferences.setMockInitialValues({});
  await UserStorage.saveUserInfo({'id': 7, 'name': 'Тест', 'roles': [], ...user});
  await tester.pumpWidget(
    MaterialApp(home: Scaffold(body: Home(onProfileTap: () {}))),
  );
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  testWidgets('внесок не сплачено: плашка є й відкриває донат',
      (tester) async {
    await _open(tester, {'is_entry_paid': false});
    expect(_notice, findsOneWidget);

    await tester.tap(_notice);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AnnualFeePage), findsOneWidget);
  });

  testWidgets('сплачено або сервер не надіслав ознаку: плашки немає',
      (tester) async {
    await _open(tester, {'is_entry_paid': true});
    expect(_notice, findsNothing);

    await tester.pumpWidget(const SizedBox());
    await _open(tester, {});
    expect(_notice, findsNothing);
  });
}
