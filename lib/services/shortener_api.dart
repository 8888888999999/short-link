import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/shortener_service.dart';

/// 官方 API 的错误码：1=原始链接问题 2=短链/自定义后缀问题 3=触发频率限制 4=其他错误。
/// code=0 表示本地校验失败或网络/解析异常。
class ShortenerApiException implements Exception {
  const ShortenerApiException({
    required this.code,
    required this.message,
    this.httpStatus,
    this.serverMessage,
  });

  final int code;
  final String message;
  final int? httpStatus;
  final String? serverMessage;

  bool get isRateLimited => code == 3;

  @override
  String toString() => message;
}

class ShortenerApi {
  ShortenerApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 20);

  static final RegExp _suffixPattern = RegExp(r'^[A-Za-z0-9_]{5,30}$');

  static String? validateUrl(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return '请输入要缩短的链接';
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return '请输入以 http:// 或 https:// 开头的完整链接';
    }
    return null;
  }

  static String? validateSuffix(String? suffix) {
    final s = suffix?.trim() ?? '';
    if (s.isEmpty) return null;
    if (!_suffixPattern.hasMatch(s)) {
      return '自定义后缀需为 5-30 位字母、数字或下划线';
    }
    return null;
  }

  /// 调用 GET https://{host}/create.php?format=json&url=...&shorturl=...&logstats=1
  Future<String> shorten({
    required ShortenerService service,
    required String url,
    String? customSuffix,
    bool logStats = false,
  }) async {
    final query = <String, String>{
      'format': 'json',
      'url': url.trim(),
    };
    final suffix = customSuffix?.trim() ?? '';
    if (suffix.isNotEmpty) query['shorturl'] = suffix;
    if (logStats) query['logstats'] = '1';

    final uri = Uri.https(service.host, '/create.php', query);
    final data = await _getJson(uri);

    final shortUrl = data['shorturl'];
    if (shortUrl is String && shortUrl.isNotEmpty) return shortUrl;
    throw _fromPayload(data, null);
  }

  /// 调用 GET https://{host}/forward.php?format=json&shorturl=...
  Future<String> expand({
    required ShortenerService service,
    required String shortUrl,
  }) async {
    final uri = Uri.https(service.host, '/forward.php', {
      'format': 'json',
      'shorturl': shortUrl.trim(),
    });
    final data = await _getJson(uri);

    final url = data['url'];
    if (url is String && url.isNotEmpty) return url;
    throw _fromPayload(data, null, lookup: true);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    http.Response resp;
    try {
      resp = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw const ShortenerApiException(code: 0, message: '请求超时，请检查网络后重试');
    } catch (e) {
      throw ShortenerApiException(code: 0, message: '网络请求失败：$e');
    }

    final body = utf8.decode(resp.bodyBytes, allowMalformed: true);
    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      // 交给下面统一报错
    }

    if (resp.statusCode == 200 && data != null) return data;
    if (data != null && data['errorcode'] != null) {
      throw _fromPayload(data, resp.statusCode);
    }

    // Cloudflare 人机验证（is.gd 上常见）：返回的是 HTML 挑战页而不是 JSON。
    final challenged = resp.headers['cf-mitigated'] == 'challenge' ||
        body.contains('Just a moment') ||
        body.contains('cf-chl');
    if (challenged) {
      final other = uri.host == 'is.gd' ? 'v.gd' : 'is.gd';
      throw ShortenerApiException(
        code: 4,
        message: '${uri.host} 被 Cloudflare 人机验证拦截（HTTP ${resp.statusCode}），'
            '不是链接的问题，请切换到 $other 或稍后再试',
        httpStatus: resp.statusCode,
      );
    }

    throw ShortenerApiException(
      code: 4,
      message: '服务返回异常（HTTP ${resp.statusCode}）',
      httpStatus: resp.statusCode,
    );
  }

  ShortenerApiException _fromPayload(
    Map<String, dynamic> data,
    int? httpStatus, {
    bool lookup = false,
  }) {
    final code = (data['errorcode'] as num?)?.toInt() ?? 4;
    final serverMessage = data['errormessage']?.toString();
    final detail = serverMessage?.trim();

    final message = switch (code) {
      1 => lookup
          ? '短链无效或不存在：${detail ?? '请检查后重试'}'
          : '原始链接有问题：${detail ?? '请检查后重试'}',
      2 => lookup
          ? '短链已被停用：${detail ?? '请联系服务方'}'
          : '自定义后缀不可用：${detail ?? '换一个试试'}',
      3 => '触发频率限制，请等待约 1 分钟后再试',
      _ => '服务暂时不可用：${detail ?? '请稍后再试'}',
    };

    return ShortenerApiException(
      code: code,
      message: message,
      httpStatus: httpStatus,
      serverMessage: serverMessage,
    );
  }

  void close() => _client.close();
}
