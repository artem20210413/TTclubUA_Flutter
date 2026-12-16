import 'package:tt_club_ua/api/routs.dart';
import 'package:tt_club_ua/api/api_client.dart';

Future API_SYSTEM_USER_STATS(String? token) async {
  final response =
      await api.get(Uri.parse(URL_SYSTEM_USER_STATS), headers: HEADERS(token));

  return response;
}
