import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/short_link.dart';
import '../models/shortener_service.dart';
import '../services/shortener_api.dart';
import '../state/app_state.dart';
import '../widgets/short_link_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _urlController = TextEditingController();
  final _suffixController = TextEditingController();
  bool _logStats = false;
  bool _loading = false;
  ShortLink? _result;
  String? _error;
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    _urlController.dispose();
    _suffixController.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      if (!state.coolingDown) {
        _ticker?.cancel();
      }
      setState(() {});
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty && mounted) {
      setState(() => _urlController.text = text);
    }
  }

  Future<void> _shorten() async {
    FocusScope.of(context).unfocus();
    final state = context.read<AppState>();
    final rawUrl = _urlController.text.trim();
    final suffix = _suffixController.text.trim();

    setState(() {
      _error = null;
      _result = null;
      _loading = true;
    });

    try {
      // 官方建议：同一长链不要重复提交，命中历史缓存就直接复用。
      ShortLink? cached;
      if (suffix.isEmpty) {
        cached = state.findCached(rawUrl, state.service.host);
      }
      final link = cached ??
          await state.shorten(
            url: rawUrl,
            customSuffix: suffix,
            logStats: _logStats,
          );
      if (!mounted) return;
      setState(() => _result = link);
      if (cached != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已复用历史记录中的短链（未重复请求 API）')),
        );
      }
    } on ShortenerApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      if (e.isRateLimited) _startTicker();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '出错了：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final cooling = state.coolingDown;
    final cooldownSeconds = state.cooldownRemaining.inSeconds;

    return Scaffold(
      appBar: AppBar(title: const Text('小短链')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<ShortenerService>(
            segments: [
              for (final s in ShortenerService.all)
                ButtonSegment(value: s, label: Text(s.label)),
            ],
            selected: {state.service},
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                state.service = selection.first;
                setState(() {
                  _error = null;
                  _result = null;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            enabled: !_loading,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: '长链接',
              hintText: 'https://example.com/very/long/link',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: '从剪贴板粘贴',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: _loading ? null : _paste,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _suffixController,
            enabled: !_loading,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: '自定义后缀（可选）',
              hintText: '例如 mylink',
              helperText: '5-30 位字母、数字或下划线；留空则随机生成',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: const Text('记录点击统计 (logstats=1)'),
            subtitle: const Text('访问统计会消耗双倍频率额度'),
            value: _logStats,
            onChanged: _loading
                ? null
                : (value) => setState(() => _logStats = value),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _loading || cooling ? null : _shorten,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.link_rounded),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                cooling ? '冷却中 $cooldownSeconds 秒' : '缩短链接',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          if (cooling) ...[
            const SizedBox(height: 8),
            Text(
              '触发了服务的频率限制，请等待倒计时结束后再试。',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          if (_error != null)
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded,
                        color: theme.colorScheme.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_result != null) ...[
            const SizedBox(height: 8),
            ShortLinkCard(link: _result!),
          ],
        ],
      ),
    );
  }
}
