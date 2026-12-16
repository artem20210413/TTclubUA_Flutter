import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

import '../Storage/UserStorage.dart';
import '../components/generalModule.dart';
import '../navigation.dart';

/// Shared client for every request in lib/api/routs. On 401 (expired token
/// or deactivated member) it drops the local session and opens /login once.
class AuthAwareClient extends http.BaseClient {
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    if (response.statusCode == 401) await handleUnauthorized(request.url);
    return response;
  }
}

final api = AuthAwareClient();

/// The one Dio instance (car.dart) — same 401 handling as [api].
final dio = Dio()
  ..interceptors.add(InterceptorsWrapper(
    onError: (DioException e, ErrorInterceptorHandler handler) async {
      if (e.response?.statusCode == 401) {
        await handleUnauthorized(e.requestOptions.uri);
      }
      handler.next(e);
    },
  ));

/// Where 401 is an ordinary answer, not a dead session: wrong login or code,
/// logout with a dead token (would loop), and registration approve /
/// change-active, which the backend answers with 401 "user already created".
final _ignored401 = RegExp(
    r'^/api/(login|logout)(/|$)|^/api/registration/\d+/(approve|change-active)$');

bool _isHandling401 = false;

Future<void> handleUnauthorized(Uri url) async {
  if (_ignored401.hasMatch(url.path) || _isHandling401) return;
  _isHandling401 = true;
  try {
    // No token: already cleared by a parallel 401, or never logged in.
    if (await UserStorage.getToken() == null) return;
    await UserStorage.clearLocalSession();

    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
    final context = navigatorKey.currentContext;
    if (context != null) {
      MessageModule(
          context, 'Сесія завершилась. Увійдіть знову.', MessageType.error);
    }
  } finally {
    _isHandling401 = false;
  }
}
