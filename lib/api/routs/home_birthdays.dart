import 'package:http/http.dart' as http;
import 'package:tt_club_ua/api/api_client.dart';
import 'package:tt_club_ua/api/routs.dart';

/// Іменинники найближчих 7 днів для блоку на головному екрані.
Future<http.Response> API_HOME_BIRTHDAYS(String? token) async {
  return await api.get(Uri.parse(URL_HOME_BIRTHDAYS), headers: HEADERS(token));
}
