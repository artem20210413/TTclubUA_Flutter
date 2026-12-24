import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/components/buttons/FaFaNavButton.dart';

void main() {
  testWidgets('логотип завантажується, тап і назва для озвучення працюють',
      (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Center(child: FaFaNavButton(onTap: () => taps++)),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SvgPicture)),
        const Size.square(FaFaNavButton.size));
    expect(find.bySemanticsLabel('Фа-Фа'), findsOneWidget);

    await tester.tap(find.byType(FaFaNavButton));
    expect(taps, 1);
    semantics.dispose();
  });

  group('сигнал після запуску', () {
    Future<void> open(WidgetTester tester, {bool reduceMotion = false}) =>
        tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: Center(child: FaFaNavButton(onTap: () {})),
          ),
        ));

    double width(WidgetTester tester) =>
        tester.getRect(find.byType(SvgPicture)).width;

    setUp(FaFaNavButton.resetHonk);

    testWidgets('грає один раз і повертає кнопку на місце', (tester) async {
      await open(tester);
      await tester.pump(const Duration(milliseconds: 990));
      expect(width(tester), greaterThan(FaFaNavButton.size + 4));
      await tester.pumpAndSettle();
      expect(width(tester), closeTo(FaFaNavButton.size, 0.01));

      // Кнопку створено знову, наприклад після закриття клавіатури.
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('натискання зупиняє', (tester) async {
      await open(tester);
      await tester.pump(const Duration(milliseconds: 990));
      await tester.tap(find.byType(FaFaNavButton));
      await tester.pump();
      expect(width(tester), closeTo(FaFaNavButton.size, 0.01));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('не грає, коли рух зменшено в системі', (tester) async {
      await open(tester, reduceMotion: true);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
