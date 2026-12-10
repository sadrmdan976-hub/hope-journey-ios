import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/owner_dialog.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.config,
    required this.onSaved,
    required this.onUnlink,
  });

  final AdminConfig config;
  final Future<void> Function(AdminConfig config) onSaved;
  final Future<void> Function() onUnlink;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _token = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  int _taps = 0;
  Timer? _tapTimer;

  @override
  void dispose() {
    _token.dispose();
    _tapTimer?.cancel();
    super.dispose();
  }

  void _tapLogo() {
    _tapTimer?.cancel();
    _taps++;
    _tapTimer = Timer(const Duration(seconds: 3), () => _taps = 0);
    if (_taps >= 7) {
      _taps = 0;
      _tapTimer?.cancel();
      _openOwnerDialog();
    }
  }

  Future<void> _openOwnerDialog() async {
    final updated = await showOwnerConfigDialog(
      context,
      initial: widget.config,
      requireToken: false,
      allowUnlink: true,
    );
    if (!mounted || updated == null) return;
    if (updated.entryToken.isEmpty) {
      await widget.onUnlink();
      return;
    }
    await widget.onSaved(updated);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSaved(widget.config.copyWith(entryToken: _token.text.trim()));
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر حفظ الإعداد على هذا الجهاز.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D2236), kAdminBg],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tapLogo,
                        child: const Center(child: AdminLogo()),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'إدارة رحلة أمل',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: kAdminAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'HOPE JOURNEY — OWNER CONSOLE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF6E8AA5),
                          fontSize: 10.5,
                          letterSpacing: 2.2,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0C1D2E).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF1C3A54)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'ربط جهاز المالك',
                              style: TextStyle(
                                color: kAdminText,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'أدخل رمز ربط الجهاز الخاص بالمنظومة. يُحفظ هذا الرمز '
                              'مشفّرًا على الجهاز فقط، ثم تُطلب منك بصمة دخول الإدارة.',
                              style: TextStyle(color: kAdminMuted, fontSize: 12.5, height: 1.6),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _token,
                              obscureText: _obscure,
                              enabled: !_busy,
                              textDirection: TextDirection.ltr,
                              autofillHints: const [AutofillHints.password],
                              decoration: InputDecoration(
                                labelText: 'رمز ربط جهاز المالك',
                                hintText: '••••••••',
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: kAdminMuted,
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  (value == null || value.trim().length < 8)
                                  ? 'أدخل رمز الربط كاملًا'
                                  : null,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                style: const TextStyle(color: kAdminDanger, fontSize: 12.5),
                              ),
                            ],
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('متابعة إلى الدخول'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'للمالك فقط · لا يظهر عنوان الخادم في الواجهة',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF5D7690), fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
