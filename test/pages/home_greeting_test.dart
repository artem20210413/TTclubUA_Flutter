import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';

Future<void> _open(WidgetTester tester, String? name) async {
  SharedPreferences.setMockInitialValues({});
  await UserStorage.saveUserInfo({'id': 7, 'name': name, 'roles': []});
  await tester.pumpWidget(
    MaterialApp(home: Scaffold(body: Home(onProfileTap: () {}))),
  );
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  testWidgets('у привітанні лише перше слово імені', (tester) async {
    await _open(tester, ' Анастасія  Довгопрізвищенко');
    expect(find.text('Привіт, Анастасія!'), findsOneWidget);
  });

  testWidgets('імені немає або воно порожнє: просто «Привіт!»',
      (tester) async {
    await _open(tester, null);
    expect(find.text('Привіт!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _open(tester, '  ');
    expect(find.text('Привіт!'), findsOneWidget);
  });
}
