import 'package:tt_club_ua/api/routs.dart';
import 'package:http/http.dart' as http;
import 'package:tt_club_ua/api/api_client.dart';
import 'package:tt_club_ua/api/routs/Dto/Finance/FinanceDto.dart';
import 'package:tt_club_ua/api/routs/Dto/Goods/GoodsDto.dart';
import 'dart:convert';

import 'package:tt_club_ua/api/routs/Dto/User/UserUpdateDto.dart';

import '../../Storage/Search/ImageUrlDto.dart';

Future<http.Response> GOODS_UPLOAD(String? token, GoodsDto dto) async {
  final response = await api.put(
    Uri.parse(URL_GOODS_UPDATE.replaceAll('{goods}', dto.id.toString())),
    headers: HEADERS(token),
    body: jsonEncode(dto.toJson()),
  );

  return response;
}

Future<http.Response> GOODS_CREATE(String? token, GoodsDto dto) async {
  final response = await api.post(
    Uri.parse(URL_GOODS_CREATE),
    headers: HEADERS(token),
    body: jsonEncode(dto.toJson()),
  );

  return response;
}

Future<http.Response> GOODS_LIST(String? token, String? title,
    {int page = 1, bool? onlyActive = null}) async {
  final uri = Uri.parse(URL_GOODS_LIST).replace(queryParameters: {
    'title': title,
    'page': page.toString(),
    if (onlyActive != null) 'active': onlyActive ? '1' : '0'
  });
  final response = await api.get(uri, headers: HEADERS(token));

  // print('Response status: ${response.statusCode}');
  // print('Response body: ${jsonDecode(response.body)}');

  return response;
}

// Future<http.Response> FINANCE_LINK_JAK(int userID) async {
//   final uri = Uri.parse(URL_JAK.replaceAll('{userId}', userID.toString()));
//
//   final response = await http.get(uri, headers: HEADERS());
//
//   return response;
// }
//
// Future<http.Response> FINANCE_STATISTICS(String? token, int userID) async {
//   final response = await http.get(
//       Uri.parse(
//           URL_FINANCE_STATISTICS.replaceAll('{userId}', userID.toString())),
//       headers: HEADERS(token));
//
//   return response;
// }
//
// Future<http.Response> FINANCE_CLOSE(String? token, int userID) async {
//   final response = await http.get(
//       Uri.parse(
//           URL_FINANCE_STATISTICS.replaceAll('{userId}', userID.toString())),
//       headers: HEADERS(token));
//
//   return response;
// }
//
Future<http.Response> GOODS_IMAGE_DELETE(
    String? token, int itemId, ImageUrlDto dto) async {
  final url = URL_GOODS_IMAGE_DELETE
      .replaceAll('{goods}', itemId.toString())
      .replaceAll('{mediaId}', dto.id.toString());

  final response = await api.delete(
    Uri.parse(url),
    headers: HEADERS(token),
  );

  return response;
} //

Future<http.Response> GOODS_PURCHASE_REQUEST(
    String? token, int goodsId, String? description) async {
  final trimmedDescription = description?.trim();
  final response = await api.post(
    Uri.parse(URL_GOODS_PURCHASE_REQUEST),
    headers: HEADERS(token),
    body: jsonEncode({
      'goods_id': goodsId,
      if (trimmedDescription != null && trimmedDescription.isNotEmpty)
        'description': trimmedDescription,
    }),
  );

  return response;
}

Future<http.Response> GOODS_IMAGE_ADD(
    String? token, int itemId, String path) async {
  var request = http.MultipartRequest(
    'POST',
    Uri.parse(URL_GOODS_IMAGE_CREATE.replaceAll('{goods}', itemId.toString())),
  );

  request.files.add(await http.MultipartFile.fromPath('file', path));
  request.headers['Authorization'] = 'Bearer $token';

  var streamedResponse = await request.send();
  var response = await http.Response.fromStream(streamedResponse);

  return response;
}
