import 'package:flutter/foundation.dart';

import '../data/history_repository.dart';
import '../models/short_link.dart';
import '../models/shortener_service.dart';
import '../services/shortener_api.dart';

class AppState extends ChangeNotifier {
  AppState({ShortenerApi? api, HistoryRepository? repository})
      : _api = api ?? ShortenerApi(),
        _repository = repository ?? HistoryRepository();

  final ShortenerApi _api;
  final HistoryRepository _repository;

  final List<ShortLink> _links = <ShortLink>[];
  bool _loaded = false;
  ShortenerService _service = ShortenerService.vgd;
  DateTime? _cooldownUntil;

  List<ShortLink> get links => List.unmodifiable(_links);
  bool get loaded => _loaded;
  ShortenerService get service => _service;

  set service(ShortenerService value) {
    if (_service == value) return;
    _service = value;
    notifyListeners();
  }

  bool get coolingDown =>
      _cooldownUntil != null && DateTime.now().isBefore(_cooldownUntil!);

  Duration get cooldownRemaining {
    if (_cooldownUntil == null) return Duration.zero;
    final left = _cooldownUntil!.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> init() async {
    _links
      ..clear()
      ..addAll(await _repository.load());
    _loaded = true;
    notifyListeners();
  }

  /// 同一长链在同一服务下已缩短过就直接复用（官方建议：缓存结果，避免重复提交）。
  ShortLink? findCached(String url, String host) {
    final trimmed = url.trim();
    for (final link in _links) {
      if (link.originalUrl == trimmed &&
          link.host == host &&
          (link.customSuffix == null || link.customSuffix!.isEmpty)) {
        return link;
      }
    }
    return null;
  }

  Future<ShortLink> shorten({
    required String url,
    String? customSuffix,
    bool logStats = false,
  }) async {
    final urlError = ShortenerApi.validateUrl(url);
    if (urlError != null) {
      throw ShortenerApiException(code: 0, message: urlError);
    }
    final suffix = customSuffix?.trim() ?? '';
    final suffixError = ShortenerApi.validateSuffix(suffix);
    if (suffixError != null) {
      throw ShortenerApiException(code: 0, message: suffixError);
    }
    if (coolingDown) {
      throw ShortenerApiException(
        code: 3,
        message: '频率限制冷却中，请 ${cooldownRemaining.inSeconds} 秒后再试',
      );
    }

    final activeService = _service;
    try {
      final shortUrl = await _api.shorten(
        service: activeService,
        url: url,
        customSuffix: suffix.isEmpty ? null : suffix,
        logStats: logStats,
      );
      final link = ShortLink.create(
        shortUrl: shortUrl,
        originalUrl: url.trim(),
        host: activeService.host,
        customSuffix: suffix.isEmpty ? null : suffix,
        logStats: logStats,
      );
      _links.insert(0, link);
      await _repository.save(_links);
      notifyListeners();
      return link;
    } on ShortenerApiException catch (e) {
      if (e.isRateLimited) {
        _cooldownUntil = DateTime.now().add(const Duration(minutes: 1));
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<String> expand(ShortLink link) {
    return _api.expand(
      service: ShortenerService.fromHost(link.host),
      shortUrl: link.shortUrl,
    );
  }

  Future<void> remove(String id) async {
    _links.removeWhere((e) => e.id == id);
    await _repository.save(_links);
    notifyListeners();
  }

  Future<void> clear() async {
    _links.clear();
    await _repository.save(_links);
    notifyListeners();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }
}
