import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/short_link.dart';

/// 用 SharedPreferences 持久化短链历史（JSON 字符串）。
class HistoryRepository {
  static const _key = 'short_links_v1';

  Future<List<ShortLink>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ShortLink.fromJson)
          .where((e) => e.shortUrl.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<ShortLink> links) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = links.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(payload));
  }
}
