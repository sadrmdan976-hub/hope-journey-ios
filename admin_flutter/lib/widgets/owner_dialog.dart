import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../theme.dart';

Future<AdminConfig?> showOwnerConfigDialog(
  BuildContext context, {
  required AdminConfig initial,
  required bool requireToken,
  bool allowUnlink = false,
}) async {
  final url = TextEditingController(text: initial.baseUrl);
  final token = TextEditingController(text: initial.entryToken);
  var obscure = true;
  String? error;

  final result = await showDialog<AdminConfig>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: const Row(
          children: [
            Icon(Icons.key_rounded, color: kAdminAccent, size: 22),
            SizedBox(width: 8),
            Text('إعداد المالك', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'هذه الشاشة للمالك فقط. يُحفظ العنوان والرمز مشفّرين على الجهاز '
                'ولا يظهران في واجهة الاستخدام.',
                style: TextStyle(color: kAdminMuted, fontSize: 12, height: 1.6),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: url,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'Backend URL',
                  hintText: 'https://example.trycloudflare.com',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: token,
                obscureText: obscure,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: 'Admin entry token',
                  isDense: true,
                  suffixIcon: IconButton(
                    onPressed: () => setDialogState(() => obscure = !obscure),
                    icon: Icon(
                      obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: kAdminMuted,
                    ),
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!, style: const TextStyle(color: kAdminDanger, fontSize: 12)),
              ],
              if (allowUnlink) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => Navigator.of(dialogContext)
                      .pop(initial.copyWith(entryToken: '')),
                  icon: const Icon(Icons.link_off_rounded, size: 18, color: kAdminDanger),
                  label: const Text(
                    'إلغاء ربط هذا الجهاز',
                    style: TextStyle(color: kAdminDanger),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final normalized = normalizeBaseUrl(url.text);
              final entered = token.text.trim();
              if (normalized == null) {
                setDialogState(
                  () => error = 'أدخل عنوان HTTPS صالحًا بدون مسار.',
                );
                return;
              }
              if (requireToken && entered.length < 8) {
                setDialogState(() => error = 'رمز دخول الإدارة غير صالح.');
                return;
              }
              Navigator.of(dialogContext).pop(
                AdminConfig(baseUrl: normalized, entryToken: entered),
              );
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    ),
  );

  url.dispose();
  token.dispose();
  return result;
}
