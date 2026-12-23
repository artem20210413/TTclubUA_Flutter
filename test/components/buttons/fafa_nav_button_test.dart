import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tt_club_ua/Storage/Cache/AccentColorCache.dart';
import 'package:tt_club_ua/components/buttons/FaFaNavButton.dart';

void main() {
  testWidgets('напис в один рядок, в акцентному кольорі, тап спрацьовує',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AccentColorCache.setColor(Colors.yellow);
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Center(child: FaFaNavButton(onTap: () => taps++)),
    ));

    final label = find.text('Фа-Фа');
    expect(tester.widget<Text>(label).style!.color!.value, Colors.yellow.value);
    // Не перенісся на дефісі й уміщається в коло.
    final text = tester.getSize(label);
    expect(text.width, greaterThan(text.height * 1.5));
    expect(tester.getSize(find.byType(FittedBox)).width,
        lessThanOrEqualTo(FaFaNavButton.size - 8));

    await tester.tap(find.byType(FaFaNavButton));
    expect(taps, 1);
  });
}
