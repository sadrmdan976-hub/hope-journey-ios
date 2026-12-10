import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api/admin_api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/owner_dialog.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.config,
    required this.onLogin,
    required this.onLoggedIn,
    required this.onOwnerConfig,
    required this.onUnlink,
    this.initialError,
  });

  final AdminConfig config;
  final Future<AdminLoginResult> Function(String pin) onLogin;
  final Future<void> Function(AdminLoginResult result) onLoggedIn;
  final Future<void> Function(AdminConfig config) onOwnerConfig;
  final Future<void> Function() onUnlink;
  final String? initialError;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _pin = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  int _taps = 0;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _error = widget.initialError;
  }

  @override
  void dispose() {
    _pin.dispose();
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
      _owner();
    }
  }

  Future<void> _owner() async {
    final updated = await showOwnerConfigDialog(
      context,
      initial: widget.config,
      requireToken: true,
      allowUnlink: true,
    );
    if (!mounted || updated == null) return;
    if (updated.entryToken.isEmpty) {
      await widget.onUnlink();
      return;
    }
    await widget.onOwnerConfig(updated);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onLogin(_pin.text);
      if (!mounted) return;
      await widget.onLoggedIn(result);
    } on AdminApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'تعذّر تسجيل الدخول. تحقّق من الاتصال وحاول مجددًا.');
      }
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
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tapLogo,
                        child: const Center(child: AdminLogo(size: 84)),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'لوحة إدارة رحلة أمل',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: kAdminText,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'أدخل بصمة دخول الإدارة للمتابعة',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: kAdminMuted, fontSize: 12.5),
                      ),
                      const SizedBox(height: 26),
                      TextFormField(
                        controller: _pin,
                        obscureText: _obscure,
                        enabled: !_busy,
                        autofocus: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'بصمة الدخول',
                          hintText: '••••••••',
                          prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: kAdminMuted,
                            ),
                          ),
                        ),
                        validator: (value) =>
                            (value == null || value.length < 8)
                            ? 'بصمة الدخول 8 أحرف على الأقل'
                            : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kAdminDanger.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: kAdminDanger.withValues(alpha: 0.25)),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: kAdminDanger, fontSize: 12.5, height: 1.5),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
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
                            : const Text('دخول المنظومة'),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'جلسة المالك محفوظة على هذا الجهاز حتى تسجيل الخروج.',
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
