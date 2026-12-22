import 'package:flutter_test/flutter_test.dart';
import 'package:tt_club_ua/api/routs/Dto/User/UserUpdateDto.dart';

void main() {
  UserUpdateDto parse(Map<String, dynamic> extra) =>
      UserUpdateDto.fromJson({'id': 7, 'name': 'Тест', ...extra});

  test('has_app_login true/false читається як є', () {
    expect(parse({'has_app_login': true}).hasAppLogin, isTrue);
    expect(parse({'has_app_login': false}).hasAppLogin, isFalse);
  });

  test('старий бекенд без поля дає null, а не false', () {
    expect(parse({}).hasAppLogin, isNull);
    expect(parse({'has_app_login': null}).hasAppLogin, isNull);
  });

  test('1/0 від бекенду теж розуміємо', () {
    expect(parse({'has_app_login': 1}).hasAppLogin, isTrue);
    expect(parse({'has_app_login': 0}).hasAppLogin, isFalse);
  });

  test('поле не відправляється при збереженні', () {
    expect(parse({'has_app_login': true}).toJson().containsKey('has_app_login'),
        isFalse);
  });
}
