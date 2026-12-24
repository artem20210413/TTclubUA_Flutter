import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/components/card/PromoCard.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';
import 'package:tt_club_ua/pages/Nav/Home/AnnualFeePage.dart';

void main() {
  testWidgets('без ключа від сервера «Скарбничка» остання і відкриває донат',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: Home(onProfileTap: () {}))),
    );
    // Перший запуск без відповіді сервера.
    await tester.pump(const Duration(seconds: 2));

    final donation = find.text('Скарбничка');
    expect(tester.getRect(donation).top,
        greaterThan(tester.getRect(find.text('Базар')).bottom));

    await tester.ensureVisible(donation);
    await tester.pump();
    await tester.tap(
        find.ancestor(of: donation, matching: find.byType(PromoCard)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(AnnualFeePage), findsOneWidget);
  });
}
