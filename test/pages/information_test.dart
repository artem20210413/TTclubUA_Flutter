import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/config/HardConfig.dart';
import 'package:tt_club_ua/pages/Nav/Information.dart';

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  HardConfig.version = '1.4.4+40';
  await tester.pumpWidget(
    const MaterialApp(home: Scaffold(body: Information())),
  );
}

void main() {
  testWidgets('чотири рядки й версія на ширині 320', (tester) async {
    await _pump(tester, const Size(320, 700));

    expect(tester.takeException(), isNull);
    for (final title in [
      'Скарбничка',
      'Telegram',
      'Instagram',
      'Подати пропозицію',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('Інформація'), findsNothing);
    // Екрани застосунку й зовнішні посилання мають різні іконки.
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(2));
    expect(find.byIcon(Icons.open_in_new), findsNWidgets(2));
    // Версія внизу, але вище кнопки «Фа-Фа» (80 панель + 36 виступ).
    final version = tester.getRect(find.text('Версія 1.4.4+40'));
    expect(version.bottom, lessThanOrEqualTo(700 - 116));
    expect(version.bottom, greaterThan(700 - 150));
  });

  testWidgets('на низькому екрані версія прокручується під рядками',
      (tester) async {
    await _pump(tester, const Size(320, 400));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final version = tester.getRect(find.text('Версія 1.4.4+40'));
    expect(version.bottom, lessThanOrEqualTo(400 - 116));
    expect(version.top,
        greaterThan(tester.getRect(find.text('Подати пропозицію')).bottom));
  });

  testWidgets('тап по версії копіює інформацію про збірку', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _pump(tester, const Size(360, 800));

    await tester.tap(find.text('Версія 1.4.4+40'));
    await tester.pump();

    expect(copied, startsWith('TT Club UA 1.4.4+40 · '));
    expect(find.text('Інформацію про збірку скопійовано'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
