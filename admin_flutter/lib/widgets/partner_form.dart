import 'package:material_ui/material_ui.dart';

import '../controller/admin_controller.dart';
import '../theme.dart';

Future<bool> showCreatePartnerDialog(
  BuildContext context,
  AdminController controller,
) async {
  final name = TextEditingController();
  final org = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  final city = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  var role = 'association';
  var busy = false;
  String? error;

  final created = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: const Text('إضافة حساب جهة', style: TextStyle(fontSize: 16)),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'ينشئ هذا النموذج حسابًا نشطًا في بوابة الشركاء مباشرة. '
                  'يمكن للجهة بعدها تحديث ملفها وخدماتها.',
                  style: TextStyle(fontSize: 11.5, color: kAdminMuted, height: 1.6),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'الفئة', isDense: true),
                  dropdownColor: kAdminSurface,
                  items: const [
                    DropdownMenuItem(value: 'association', child: Text('جمعية')),
                    DropdownMenuItem(value: 'hospital', child: Text('مستشفى')),
                    DropdownMenuItem(value: 'donor', child: Text('متبرع')),
                  ],
                  onChanged: busy ? null : (v) => setDialogState(() => role = v ?? role),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'اسم المسؤول', isDense: true),
                ),
                if (role != 'donor') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: org,
                    decoration: const InputDecoration(labelText: 'اسم الجهة', isDense: true),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: username,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'اسم المستخدم',
                    hintText: 'latin letters only',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: password,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور (8+)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: city,
                  decoration: const InputDecoration(labelText: 'المدينة', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'الهاتف', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'البريد الإلكتروني', isDense: true),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!, style: const TextStyle(color: kAdminDanger, fontSize: 11.5)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setDialogState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      await controller.createPartnerAccount(
                        role: role,
                        name: name.text.trim(),
                        username: username.text.trim(),
                        password: password.text,
                        org: role == 'donor' ? '' : org.text.trim(),
                        city: city.text.trim(),
                        phone: phone.text.trim(),
                        email: email.text.trim(),
                      );
                      if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
                    } catch (e) {
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          busy = false;
                          error = '$e';
                        });
                      }
                    }
                  },
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('إنشاء'),
          ),
        ],
      ),
    ),
  );
  return created == true;
}
