import 'package:flutter/cupertino.dart';

import '../Car/CarDto.dart';
import '../City/CityDto.dart';

class UserUpdateDto {
  Map<String, dynamic> json;
  int id = 0;

  // Контроллеры для полей, которые могут редактироваться
  TextEditingController nameController = TextEditingController();
  TextEditingController telegramNicknameController = TextEditingController();
  TextEditingController instagramNicknameController = TextEditingController();
  TextEditingController birthDateController = TextEditingController();
  TextEditingController whyTTController = TextEditingController();
  TextEditingController occupationDescriptionController =
      TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController();

  bool active = false;
  bool isBirthdayToday = false;
  String profileImage = '';
  List<CityDto> cities = [];
  String? citiesText;
  List<CarDto> cars = [];
  List<String> roles = [];

  /// Чи заходила людина хоч раз у застосунок. Лише для читання, у [toJson]
  /// не йде. null — старий бекенд без поля `has_app_login`.
  bool? hasAppLogin;

  UserUpdateDto.fromJson(this.json)
      : active = json['active'] ?? false,
        hasAppLogin = _toNullableBool(json['has_app_login']),
        id = json['id'] ?? '',
        profileImage = json['profile_image'] ?? '',
        roles = (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        cities = (json['cities'] as List<dynamic>?)
                ?.map((city) => CityDto.fromJson(city))
                .toList() ??
            [],
        cars = (json['cars'] as List<dynamic>?)
                ?.map((car) => CarDto.fromJson(car))
                .toList() ??
            [] {
    nameController.text = json['name'] ?? '';
    telegramNicknameController.text = json['telegram_nickname'] ?? '';
    instagramNicknameController.text = json['instagram_nickname'] ?? '';
    birthDateController.text = json['birth_date'] ?? '';
    occupationDescriptionController.text = json['occupation_description'] ?? '';
    emailController.text = json['email'] ?? '';
    phoneController.text = json['phone'] ?? '';
    ;
    whyTTController.text = json['why_tt'] ?? '';
    citiesText = (json["cities"] != null && json["cities"].isNotEmpty)
        ? json["cities"].map((c) => c["name"]).join(", ")
        : "Міста не вказані";
    isBirthdayToday = (json['is_birthday_today'] ?? null) == true;
  }

  static bool? _toNullableBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return null;
  }

  // Метод для получения JSON обратно
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': nameController.text,
      'telegram_nickname': telegramNicknameController.text,
      'instagram_nickname': instagramNicknameController.text,
      'birth_date': birthDateController.text,
      'occupation_description': occupationDescriptionController.text,
      'email': emailController.text,
      'phone': phoneController.text,
      // 'active': active,
      // 'profile_image': profileImage,
      'roles': roles,
      'cities': cities.map((city) => city.id).toList(),
      // 'cars': cars.map((car) => car.toJson()).toList(),
    };
  }
}
