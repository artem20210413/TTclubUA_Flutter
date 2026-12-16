import 'package:http/http.dart' as http;
import 'package:tt_club_ua/api/api_client.dart';
import 'package:tt_club_ua/api/routs.dart';

Future<http.Response> API_HOME_BANNERS(String? token) async {
  return await api.get(Uri.parse(URL_HOME_BANNERS), headers: HEADERS(token));
}
