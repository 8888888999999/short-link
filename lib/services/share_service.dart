import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/short_link.dart';

/// 调起系统分享面板，分享短链给其他应用。
Future<void> shareShortLink(BuildContext context, ShortLink link) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: link.shortUrl,
        title: '分享短链',
        subject: '小短链',
      ),
    );
  } catch (_) {
    messenger?.showSnackBar(
      const SnackBar(content: Text('无法打开系统分享，请稍后再试')),
    );
  }
}
