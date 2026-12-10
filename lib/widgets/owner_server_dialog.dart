import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../theme.dart';

/// Hidden owner-only dialog. It is never linked from normal patient UI; it is
/// opened by tapping the app title/logo seven times.
Future<void> showOwnerServerDialog(BuildContext context, AppState app) async {
  final controller = TextEditingController(text: app.baseUrl);
  var busy = false;
  String? error;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('إعداد المالك'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'عنوان المنصة محفوظ بشكل مشفّر على هذا الجهاز. '
              'غيّره فقط عند تغيير النطاق المؤقت.',
              style: mutedStyle(size: 12, color: kMuted2),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'Backend URL',
                hintText: 'https://example.trycloudflare.com',
                isDense: true,
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: const TextStyle(color: kDanger, fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() {
                      busy = true;
                      error = null;
                    });
                    final ok = await app.setServer(controller.text);
                    if (!ctx.mounted) return;
                    if (ok) {
                      Navigator.pop(ctx);
                    } else {
                      setState(() {
                        busy = false;
                        error = app.lastError ?? 'تعذّر الاتصال بالعنوان.';
                      });
                    }
                  },
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('حفظ واختبار'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
}
