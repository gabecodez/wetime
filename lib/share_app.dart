import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'theme.dart';

// Share the permanent landing page, even from a beta or account-specific URL.
const _appUrl = 'https://gabecodez.github.io/wetime/';
const _invitation =
    'Let’s try WeTime so we can see when we’re both free '
    'to hang out!\n$_appUrl';

class ShareAppButton extends StatelessWidget {
  const ShareAppButton({super.key});

  Future<void> _share(BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Share WeTime',
          text: _invitation,
          mailToFallbackEnabled: false,
        ),
      );
    } catch (_) {
      // Some browsers have neither a share sheet nor clipboard permission.
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => const _CopyAppLinkDialog(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Share WeTime',
    child: TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: violet,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      onPressed: () => _share(context),
      icon: const Icon(Icons.share_outlined, size: 19),
      label: const Text('Share'),
    ),
  );
}

class _CopyAppLinkDialog extends StatefulWidget {
  const _CopyAppLinkDialog();

  @override
  State<_CopyAppLinkDialog> createState() => _CopyAppLinkDialogState();
}

class _CopyAppLinkDialogState extends State<_CopyAppLinkDialog> {
  bool _copyFailed = false;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(const ClipboardData(text: _appUrl));
    } catch (_) {
      if (mounted) setState(() => _copyFailed = true);
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('WeTime link copied.')));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Share WeTime'),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _copyFailed
              ? 'Select the link below and copy it manually.'
              : 'Send this link to a friend to try WeTime together.',
        ),
        const SizedBox(height: 12),
        const SelectableText(_appUrl, style: TextStyle(color: violet)),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
      FilledButton.icon(
        onPressed: _copy,
        icon: const Icon(Icons.copy_rounded, size: 18),
        label: const Text('Copy link'),
      ),
    ],
  );
}
