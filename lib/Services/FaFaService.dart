import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../Storage/Search/CarSearchDto.dart';
import '../Storage/UserStorage.dart';
import '../api/api_client.dart';
import '../api/routs.dart';
import '../api/routs/car/car.dart';

/// Пошук авто за номером і відправлення «Фа-Фа».
class FaFaService {
  /// Стільки авто сервер віддає на сторінку: якщо прийшло стільки ж, є ще.
  static const pageSize = 15;

  static const _searchTimeout = Duration(seconds: 15);
  static const sendTimeout = Duration(seconds: 60);

  /// Росте після кожної надісланої «Фа-Фа»: рейтинг у гаражі оновлює цифри.
  static final sentCount = ValueNotifier<int>(0);

  /// Перша сторінка пошуку. Кидає виняток, якщо відповіді немає.
  static Future<List<CarSearchDto>> searchCars(String query) async {
    final token = await UserStorage.getToken();
    final res = await SEARCH_CAR(token, query).timeout(_searchTimeout);
    if (res.statusCode != 200) {
      throw HttpException('car search: ${res.statusCode}');
    }
    return (jsonDecode(res.body)['data'] as List)
        .map((json) => CarSearchDto.fromJson(json))
        .toList();
  }

  /// null — надіслано, інакше текст помилки для учасника.
  /// Сам не повторює: сервер не відрізнить повтор від нової «Фа-Фа».
  static Future<String?> send({
    required String carId,
    required String text,
    XFile? photo,
  }) async {
    try {
      final token = await UserStorage.getToken();
      final res = await SEND_MENTION(token, photo, text, carId)
          .timeout(sendTimeout);
      switch (res.statusCode) {
        case 200 || 201 || 204:
          sentCount.value++;
          return null;
        case 401:
          // SEND_MENTION іде повз спільний клієнт, який сам ловить 401.
          await handleUnauthorized(Uri.parse(URL_MENTION_CAR + carId));
          return 'Сесія завершилась. Увійдіть знову.';
        case 403:
          return 'У вас немає прав для цієї дії';
        case 413:
          return 'Знімок завеликий для сервера';
        default:
          return 'Не вдалося надіслати (помилка ${res.statusCode})';
      }
    } on TimeoutException {
      return 'Сервер не відповів. Можливо, «Фа-Фа» вже надіслана';
    } catch (e) {
      print('FaFaService.send: $e');
      return 'Не вдалося надіслати. Перевірте зв’язок і спробуйте ще раз';
    }
  }
}
