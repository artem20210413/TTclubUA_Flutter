import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Остання відповідь `GET /api/home-banners`, порядок ключів збережено.
/// Головна малюється з неї одразу, тож блоки не переставляються на очах.
class HomeBannersCache {
  static const _key = 'home_banner_statuses';
  static Map<String, String>? _statuses;

  /// null — сервер ще жодного разу не відповідав.
  static Map<String, String>? get statuses => _statuses;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_key);
      _statuses = raw == null
          ? null
          : (jsonDecode(raw) as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      // Пошкоджений запис: поводимось, як на першому запуску.
      _statuses = null;
    }
  }

  static Future<void> save(Map<String, String> statuses) async {
    _statuses = statuses;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(statuses));
  }
}
