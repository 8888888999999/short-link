import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/short_link.dart';
import '../screens/qr_screen.dart';
import '../services/share_service.dart';

/// 短链结果卡片：短链、原始链接、复制 / 打开 / 二维码。
class ShortLinkCard extends StatelessWidget {
  const ShortLinkCard({super.key, required this.link, this.highlight = true});

  final ShortLink link;
  final bool highlight;

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已复制到剪贴板')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = highlight
        ? theme.colorScheme.secondaryContainer
        : theme.colorScheme.surfaceContainerLow;

    return Card(
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.link_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: SelectableText(
                    link.shortUrl,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '复制短链',
                  icon: Icon(Icons.copy_rounded,
                      color: theme.colorScheme.onSecondaryContainer),
                  onPressed: () => _copy(context, link.shortUrl),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                link.originalUrl,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer
                      .withValues(alpha: 0.75),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(link.shortUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                  label: const Text('打开'),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => QrScreen(initialText: link.shortUrl),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: const Text('二维码'),
                ),
                TextButton.icon(
                  onPressed: () => shareShortLink(context, link),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('分享'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
