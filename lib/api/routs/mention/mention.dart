import 'package:tt_club_ua/api/routs.dart';
import 'package:http/http.dart' as http;
import 'package:tt_club_ua/api/api_client.dart';

const _kRequestTimeout = Duration(seconds: 15);

Future<http.Response> GET_MENTION_LOCATIONS(String? token) async {
  final response = await api
      .get(Uri.parse(URL_MENTION_LOCATIONS), headers: HEADERS(token))
      .timeout(_kRequestTimeout);

  return response;
}

/// Свої цифри й перші місця рейтингу. [period]: `month` або `all`.
Future<http.Response> API_MENTION_STATS(String? token, String period) =>
    _getStats(URL_MENTION_STATS, token, {'period': period});

/// Повний список мисливців, сторінками.
Future<http.Response> API_MENTION_STATS_HUNTERS(
        String? token, String period, int page) =>
    _getStats(
        URL_MENTION_STATS_HUNTERS, token, {'period': period, 'page': '$page'});

/// Повний список авто, сторінками.
Future<http.Response> API_MENTION_STATS_CARS(
        String? token, String period, int page) =>
    _getStats(
        URL_MENTION_STATS_CARS, token, {'period': period, 'page': '$page'});

Future<http.Response> _getStats(
        String url, String? token, Map<String, String> query) =>
    api
        .get(Uri.parse(url).replace(queryParameters: query),
            headers: HEADERS(token))
        .timeout(_kRequestTimeout);
