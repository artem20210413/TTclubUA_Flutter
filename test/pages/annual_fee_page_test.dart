import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/pages/Nav/Admin/User/FinanceScreen.dart';
import 'package:tt_club_ua/pages/Nav/Home/AnnualFeePage.dart';

/// Відповідь статистики; null — помилка сервера.
Object? _lastYear;

Future<void> _open(WidgetTester tester, Object? lastYear) async {
  _lastYear = lastYear;
  SharedPreferences.setMockInitialValues({});
  await UserStorage.saveUserInfo({'id': 7, 'name': 'Тест', 'roles': []});
  await http.runWithClient(
    () async {
      await tester.pumpWidget(const MaterialApp(home: AnnualFeePage()));
      await tester.pump();
      await tester.pump();
    },
    () => MockClient((request) async {
      if (_lastYear == null) return http.Response('', 500);
      return http.Response(
        jsonEncode({
          'data': request.url.path.endsWith('/user/7/statistics')
              ? {'last_year': _lastYear, 'largest_payment': 500}
              : [],
        }),
        200,
      );
    }),
  );
}

void main() {
  for (final total in [1250, '1250.00']) {
    testWidgets('сума за сезон у рядку ($total)', (tester) async {
      await _open(tester, total);

      expect(find.text('Цього сезону'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^1\s250 ₴$')), findsOneWidget);
    });
  }

  for (final total in [0, null]) {
    testWidgets('без внесків або з помилкою суми немає ($total)',
        (tester) async {
      await _open(tester, total);

      expect(find.text('Історія внесків'), findsOneWidget);
      expect(find.textContaining('₴'), findsNothing);
    });
  }

  testWidgets('відкриває свої відрахування, «Підтримати клуб» повертає назад',
      (tester) async {
    await _open(tester, 1250);

    final row = find.text('Мої відрахування');
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<FinanceScreen>(find.byType(FinanceScreen)).userId, 7);

    await tester.tap(find.text('Підтримати клуб'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FinanceScreen), findsNothing);
    expect(find.byType(AnnualFeePage, skipOffstage: false), findsOneWidget);
  });
}
