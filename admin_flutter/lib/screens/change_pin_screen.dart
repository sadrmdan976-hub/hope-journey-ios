import 'package:material_ui/material_ui.dart';

import '../api/admin_api.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({
    super.key,
    required this.api,
    required this.currentPin,
    required this.onChanged,
    required this.onLogout,
  });

  final AdminApiClient api;
  final String currentPin;
  final Future<void> Function() onChanged;
  final Future<void> Function() onLogout;

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.changePin(widget.currentPin, _new.text, _confirm.text);
      if (!mounted) return;
      await widget.onChanged();
    } on AdminApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر تغيير البصمة. حاول مجددًا.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تغيير بصمة الإدارة'),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: _busy ? null : widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminLogo(size: 64),
                    const SizedBox(height: 18),
                    const Text(
                      'يجب تغيير بصمة الدخول قبل استخدام المنظومة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kAdminMuted, height: 1.6, fontSize: 13),
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _new,
                      obscureText: true,
                      enabled: !_busy,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(labelText: 'البصمة الجديدة'),
                      validator: (value) =>
                          (value == null || value.length < 8) ? '8 أحرف على الأقل' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      enabled: !_busy,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(labelText: 'تأكيد البصمة'),
                      validator: (value) =>
                          value != _new.text ? 'التأكيد غير مطابق' : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: kAdminDanger, fontSize: 12.5)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('حفظ البصمة'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
