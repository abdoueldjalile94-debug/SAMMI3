// Tells the person when a newer release is out. Silent when offline.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Change this to the tag of the release being built.
const appRelease = 'v2.0';

const _latest =
    'https://github.com/abdoueldjalile94-debug/SAMMI3/releases/latest';
const _page = 'https://abdoueldjalile94-debug.github.io/SAMMI3/';

/// 'v1.10' is newer than 'v1.9'.
int _rank(String tag) {
  final m = RegExp(r'^v(\d+)\.(\d+)$').firstMatch(tag);
  return m == null ? 0 : int.parse(m[1]!) * 1000 + int.parse(m[2]!);
}

Future<void> checkForUpdate(BuildContext context) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  try {
    // GitHub redirects "latest" to .../releases/tag/<tag>
    final request = await client.getUrl(Uri.parse(_latest));
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 6));
    final to = response.headers.value(HttpHeaders.locationHeader) ?? '';
    if (_rank(to.split('/').last) <= _rank(appRelease)) return;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('تحديث جديد', textDirection: TextDirection.rtl),
        content: const Text(
          'صدرت نسخة جديدة من «سمع». حمّلها وثبّتها فوق الحالية دون حذفها.',
          textDirection: TextDirection.rtl,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('لاحقا'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialog);
              launchUrl(Uri.parse(_page), mode: LaunchMode.externalApplication);
            },
            child: const Text('تحديث'),
          ),
        ],
      ),
    );
  } catch (_) {
    // no connection: the app works offline, say nothing
  } finally {
    client.close();
  }
}
