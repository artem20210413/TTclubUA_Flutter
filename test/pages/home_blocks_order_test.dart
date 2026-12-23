import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/pages/Nav/Home/home_blocks_order.dart';

void main() {
  const defaultOrder = [
    'birthdays',
    'merch',
    'partners',
    'costs',
    'world_map',
    'draws',
    'bazaar',
  ];

  test('без відповіді сервера — порядок за замовчуванням', () {
    expect(orderHomeBlocks([], defaultOrder), defaultOrder);
  });

  test('ключі сервера першими, решта — у старому порядку', () {
    expect(orderHomeBlocks(['bazaar', 'merch'], defaultOrder), [
      'bazaar',
      'merch',
      'birthdays',
      'partners',
      'costs',
      'world_map',
      'draws',
    ]);
  });

  test('невідомий ключ пропускається', () {
    expect(
      orderHomeBlocks(['new_block', ...defaultOrder], defaultOrder),
      defaultOrder,
    );
  });

  test('повний список у новому порядку повертається як є', () {
    final reversed = defaultOrder.reversed.toList();
    expect(orderHomeBlocks(reversed, defaultOrder), reversed);
  });

  test('дублікати прибираються', () {
    expect(
      orderHomeBlocks(['bazaar', 'bazaar'], defaultOrder),
      hasLength(defaultOrder.length),
    );
  });
}
