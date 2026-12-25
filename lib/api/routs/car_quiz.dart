import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tt_club_ua/api/api_client.dart';
import 'package:tt_club_ua/api/routs.dart';

const _timeout = Duration(seconds: 15);

/// Загадка дня «Чия це TT?» і свій рахунок.
Future<http.Response> API_CAR_QUIZ(String? token) {
  return api
      .get(Uri.parse(URL_CAR_QUIZ), headers: HEADERS(token))
      .timeout(_timeout);
}

/// Відповідь на загадку. Повтор безпечний: сервер поверне перший збережений
/// результат.
Future<http.Response> API_CAR_QUIZ_ANSWER(
  String? token, {
  required int quizId,
  required int userId,
}) {
  return api
      .post(
        Uri.parse(URL_CAR_QUIZ_ANSWER.replaceFirst('{id}', '$quizId')),
        headers: HEADERS(token),
        body: jsonEncode({'user_id': userId}),
      )
      .timeout(_timeout);
}

Future<http.Response> API_CAR_QUIZ_STATS(String? token) {
  return api
      .get(Uri.parse(URL_CAR_QUIZ_STATS), headers: HEADERS(token))
      .timeout(_timeout);
}
