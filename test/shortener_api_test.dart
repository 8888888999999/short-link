import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:my_tiny_url/models/shortener_service.dart';
import 'package:my_tiny_url/services/shortener_api.dart';


http.Response _jsonResponse(Map<String, dynamic> body, int status) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('输入校验', () {
    test('URL 必须以 http/https 开头', () {
      expect(ShortenerApi.validateUrl(''), isNotNull);
      expect(ShortenerApi.validateUrl('example.com'), isNotNull);
      expect(ShortenerApi.validateUrl('ftp://example.com'), isNotNull);
      expect(ShortenerApi.validateUrl('https://example.com'), isNull);
    });

    test('自定义后缀 5-30 位字母数字下划线', () {
      expect(ShortenerApi.validateSuffix(''), isNull);
      expect(ShortenerApi.validateSuffix('abc'), isNotNull);
      expect(ShortenerApi.validateSuffix('abcde'), isNull);
      expect(ShortenerApi.validateSuffix('bad-suffix'), isNotNull);
      expect(ShortenerApi.validateSuffix('a' * 31), isNotNull);
    });
  });

  group('ShortenerApi', () {
    test('shorten 拼接 create.php 参数并正确编码', () async {
      late Uri captured;
      final client = MockClient((request) async {
        captured = request.url;
        return _jsonResponse({'shorturl': 'https://v.gd/R709K6'}, 200);
      });
      final api = ShortenerApi(client: client);

      final short = await api.shorten(
        service: ShortenerService.vgd,
        url: 'https://example.com/a?b=1&c=2#hash',
        customSuffix: 'mylink',
        logStats: true,
      );

      expect(short, 'https://v.gd/R709K6');
      expect(captured.host, 'v.gd');
      expect(captured.path, '/create.php');
      expect(captured.queryParameters['format'], 'json');
      expect(captured.queryParameters['url'],
          'https://example.com/a?b=1&c=2#hash');
      expect(captured.queryParameters['shorturl'], 'mylink');
      expect(captured.queryParameters['logstats'], '1');
    });

    test('错误码映射（3 = 频率限制）', () async {
      final client = MockClient(
          (request) async => _jsonResponse({'errorcode': 2, 'errormessage': '已存在'}, 406));
      final api = ShortenerApi(client: client);
      await expectLater(
        api.shorten(
          service: ShortenerService.isgd,
          url: 'https://example.com',
          customSuffix: 'takenname',
        ),
        throwsA(isA<ShortenerApiException>()
            .having((e) => e.code, 'code', 2)
            .having((e) => e.message, 'message', contains('自定义后缀'))),
      );
    });

    test('expand 调用 forward.php 并取回原始链接', () async {
      late Uri captured;
      final client = MockClient((request) async {
        captured = request.url;
        return _jsonResponse({'url': 'https://www.example.com/blah'}, 200);
      });
      final api = ShortenerApi(client: client);
      final url = await api.expand(
        service: ShortenerService.vgd,
        shortUrl: 'https://v.gd/example',
      );
      expect(url, 'https://www.example.com/blah');
      expect(captured.path, '/forward.php');
      expect(captured.queryParameters['shorturl'], 'https://v.gd/example');
    });

    test('Cloudflare 人机验证 403 给出可读提示', () async {
      final client = MockClient((request) async => http.Response(
            '<!DOCTYPE html><html><head><title>Just a moment...</title></head></html>',
            403,
            headers: {
              'cf-mitigated': 'challenge',
              'content-type': 'text/html; charset=utf-8',
            },
          ));
      final api = ShortenerApi(client: client);
      await expectLater(
        api.shorten(service: ShortenerService.isgd, url: 'https://example.com'),
        throwsA(isA<ShortenerApiException>()
            .having((e) => e.httpStatus, 'httpStatus', 403)
            .having((e) => e.message, 'message', contains('Cloudflare'))
            .having((e) => e.message, 'message', contains('v.gd'))),
      );
    });

    test('频率限制错误码 3', () async {
      final client = MockClient(
          (request) async => _jsonResponse({'errorcode': 3, 'errormessage': 'rate limited'}, 502));
      final api = ShortenerApi(client: client);
      await expectLater(
        api.shorten(service: ShortenerService.vgd, url: 'https://example.com'),
        throwsA(isA<ShortenerApiException>()
            .having((e) => e.isRateLimited, 'isRateLimited', isTrue)),
      );
    });
  });
}
