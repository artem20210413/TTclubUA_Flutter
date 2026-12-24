import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/components/buttons/FaFaNavButton.dart';
import 'package:tt_club_ua/components/generalModule.dart';

void main() {
  testWidgets('повідомлення стає над кнопкою «Фа-Фа» й не зсуває її',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Theme(
          data: floatingMessagesTheme(Theme.of(context)),
          child: Scaffold(
            extendBody: true,
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => MessageModule(
                    context, 'Скопійовано', MessageType.information),
                child: const Text('показати'),
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            floatingActionButton: FaFaNavButton(onTap: () {}),
            bottomNavigationBar: const SizedBox(height: 80),
          ),
        ),
      ),
    ));
    final before = tester.getRect(find.byType(FaFaNavButton));

    await tester.tap(find.text('показати'));
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(FaFaNavButton)), before);
    expect(tester.getRect(find.text('Скопійовано')).bottom,
        lessThan(before.top));
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
