import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/short_link.dart';
import '../services/share_service.dart';
import '../state/app_state.dart';
import 'qr_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空历史记录？'),
        content: const Text('所有已保存的短链记录都会被删除，无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AppState>().clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final links = state.links;

    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        actions: [
          if (links.isNotEmpty)
            IconButton(
              tooltip: '清空全部',
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: () => _confirmClear(context),
            ),
        ],
      ),
      body: !state.loaded
          ? const Center(child: CircularProgressIndicator())
          : links.isEmpty
              ? Center(
                  child: Text(
                    '还没有短链记录\n回到「短链」页生成第一条吧',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                      height: 1.6,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: links.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final link = links[index];
                    return _HistoryTile(link: link);
                  },
                ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.link});

  final ShortLink link;

  String _formatTime(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}';
  }

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已复制短链')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        title: Text(
          link.shortUrl,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              link.originalUrl,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${link.host} · ${_formatTime(link.createdAt)}'
              '${link.customSuffix != null ? ' · 自定义后缀' : ''}'
              '${link.logStats ? ' · 统计' : ''}',
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          tooltip: '更多操作',
          onSelected: (action) async {
            switch (action) {
              case 'copy':
                await _copy(context, link.shortUrl);
                break;
              case 'share':
                if (!context.mounted) return;
                await shareShortLink(context, link);
                break;
              case 'qr':
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QrScreen(initialText: link.shortUrl),
                  ),
                );
                break;
              case 'delete':
                await context.read<AppState>().remove(link.id);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'copy', child: Text('复制短链')),
            PopupMenuItem(value: 'share', child: Text('分享短链')),
            PopupMenuItem(value: 'qr', child: Text('生成二维码')),
            PopupMenuItem(value: 'delete', child: Text('删除')),
          ],
        ),
        onTap: () => _copy(context, link.shortUrl),
      ),
    );
  }
}
