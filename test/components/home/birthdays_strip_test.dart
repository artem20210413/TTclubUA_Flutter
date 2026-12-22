import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/api/routs/Dto/User/BirthdayItemDto.dart';
import 'package:tt_club_ua/components/home/BirthdaysBottomSheet.dart';
import 'package:tt_club_ua/components/home/BirthdaysStrip.dart';

const _defaultAvatar =
    'https://ttclub.com.ua/storage/default/profile_picture.webp';

BirthdayItemDto _item(int id, {int daysUntil = 3}) => BirthdayItemDto(
      id: id,
      name: 'Учасник $id',
      profileImage: _defaultAvatar,
      birthday: '2${daysUntil}.12',
      daysUntil: daysUntil,
      isToday: daysUntil == 0,
    );

Future<void> _pumpStrip(
  WidgetTester tester, {
  required List<BirthdayItemDto> items,
  required int total,
  bool enabled = true,
}) async {
  tester.view.physicalSize = const Size(360 * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Center(
        child: BirthdaysStrip(items: items, total: total, enabled: enabled),
      ),
    ),
  ));
}

void main() {
  group('HomeBirthdaysDto.fromJson', () {
    test('parses the contract and keeps backend order', () {
      final dto = HomeBirthdaysDto.fromJson({
        'days': 7,
        'total': 2,
        'items': [
          {
            'id': 12,
            'name': 'Соня',
            'profile_image': 'https://ttclub.com.ua/storage/u/12.webp',
            'birthday': '30.12',
            'days_until': 2,
            'is_today': false,
          },
          {
            'id': 31,
            'name': 'Олег',
            'profile_image': _defaultAvatar,
            'birthday': '02.01',
            'days_until': 5,
            'is_today': false,
          },
        ],
      });

      expect(dto.total, 2);
      expect(dto.items.map((i) => i.birthday), ['30.12', '02.01']);
      expect(dto.items.first.hasDefaultAvatar, isFalse);
      expect(dto.items.last.hasDefaultAvatar, isTrue);
    });

    test('survives missing fields and a too-small total', () {
      final dto = HomeBirthdaysDto.fromJson({
        'total': 0,
        'items': [<String, dynamic>{}],
      });

      expect(dto.total, 1);
      expect(dto.items.single.name, '');
      expect(dto.items.single.isToday, isFalse);
    });
  });

  testWidgets('shows everyone without "+K" when they fit', (tester) async {
    await _pumpStrip(tester, items: [_item(1), _item(2), _item(3)], total: 3);

    expect(find.byType(BirthdayAvatar), findsNWidgets(3));
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('shows N - 1 avatars and "+K" counted from total',
      (tester) async {
    final items = List.generate(50, (i) => _item(i + 1));
    await _pumpStrip(tester, items: items, total: 60);

    final shown = find.byType(BirthdayAvatar).evaluate().length;
    expect(shown, greaterThan(0));
    expect(shown, lessThan(50));
    expect(find.text('+${60 - shown}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap opens the full list', (tester) async {
    await _pumpStrip(tester,
        items: [_item(1, daysUntil: 0), _item(2)], total: 2);

    await tester.tap(find.byType(BirthdaysStrip));
    await tester.pumpAndSettle();

    expect(find.text('Дні народження на тиждень'), findsOneWidget);
    expect(find.text('Сьогодні'), findsOneWidget);
    expect(find.text('через 3 дн.'), findsOneWidget);
  });

  testWidgets('inactive block does not open the list', (tester) async {
    await _pumpStrip(tester, items: [_item(1)], total: 1, enabled: false);

    await tester.tap(find.byType(BirthdaysStrip));
    await tester.pumpAndSettle();

    expect(find.text('Дні народження на тиждень'), findsNothing);
  });
}
