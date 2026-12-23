import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/components/buttons/FaFaNavButton.dart';

void main() {
  testWidgets('напис в один рядок і не обрізаний, тап спрацьовує',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Center(child: FaFaNavButton(onTap: () => taps++)),
    ));

    // Один рядок: ширина тексту помітно більша за висоту.
    final text = tester.getSize(find.text('Фа-Фа'));
    expect(text.width, greaterThan(text.height * 1.5));
    expect(tester.getSize(find.byType(FittedBox)).width,
        lessThanOrEqualTo(FaFaNavButton.size - 8));

    await tester.tap(find.byType(FaFaNavButton));
    expect(taps, 1);
  });
}
