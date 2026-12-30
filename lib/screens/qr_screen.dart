import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({super.key, this.initialText = ''});

  final String initialText;

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty && mounted) {
      setState(() => _controller.text = text);
    }
  }

  Future<void> _copy() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已复制内容')));
  }

  Future<void> _open() async {
    final uri = Uri.tryParse(_controller.text.trim());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _share() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, title: '分享二维码内容'),
      );
    } catch (_) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('无法打开系统分享，请稍后再试')),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text.trim();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('二维码')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            controller: _controller,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: '要生成二维码的链接或文本',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: '从剪贴板粘贴',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: _paste,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          if (text.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.qr_code_2_rounded,
                        size: 56, color: theme.colorScheme.outline),
                    const SizedBox(height: 8),
                    Text('输入内容后这里会显示二维码',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.outline)),
                  ],
                ),
              ),
            )
          else
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: QrImageView(
                    data: text,
                    version: QrVersions.auto,
                    size: 240,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: text.isEmpty ? null : _copy,
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('复制文本'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: text.isEmpty ? null : _open,
                  icon: const Icon(Icons.open_in_browser_rounded),
                  label: const Text('打开链接'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: text.isEmpty ? null : _share,
            icon: const Icon(Icons.share_rounded),
            label: const Text('分享内容'),
          ),
        ],
      ),
    );
  }
}
