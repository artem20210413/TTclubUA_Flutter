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
}
