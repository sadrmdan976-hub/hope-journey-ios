import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/owner_server_dialog.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final AppState app;
  const LoginScreen({super.key, required this.app});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  int _ownerTaps = 0;
  Timer? _ownerTimer;

  @override
  void initState() {
    super.initState();
    if (widget.app.lastError != null) _error = widget.app.lastError;
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _ownerTimer?.cancel();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.login(_phone.text, _password.text);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذّر الاتصال بالمنصة — تحقق من الإنترنت وحاول مجددًا.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _tapOwner() {
    _ownerTimer?.cancel();
    _ownerTaps++;
    _ownerTimer = Timer(const Duration(seconds: 2), () => _ownerTaps = 0);
    if (_ownerTaps >= 7) {
      _ownerTaps = 0;
      _ownerTimer?.cancel();
      showOwnerServerDialog(context, widget.app);
    }
  }

  void _openSignup() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SignupScreen(app: widget.app)),
    );
  }

  void _openForgot() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ForgotPasswordScreen(app: widget.app)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B1A2C), kBg, kBg],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tapOwner,
                        child: const Center(child: HopeLogo()),
                      ),
                      const SizedBox(height: 22),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tapOwner,
                        child: const Text('رحلة أمل',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: kBlue,
                                fontSize: 32,
                                fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 4),
                      const Text('HOPE JOURNEY',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: kMuted2, fontSize: 11, letterSpacing: 4)),
                      const SizedBox(height: 20),
                      Text('أهلًا بعودتك',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: kText.withValues(alpha: 0.95),
                              fontSize: 20,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('سجّل الدخول لمتابعة طلباتك ومستنداتك ودردشتك مع الإدارة.',
                          textAlign: TextAlign.center, style: mutedStyle(size: 13)),
                      const SizedBox(height: 24),
                      HopeCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.username],
                              decoration: const InputDecoration(
                                labelText: 'رقم الهاتف',
                                hintText: '09xxxxxxxx',
                                prefixIcon:
                                    Icon(Icons.phone_iphone_rounded, color: kMuted2),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'أدخل رقم الهاتف' : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _login(),
                              decoration: InputDecoration(
                                labelText: 'كلمة المرور',
                                prefixIcon:
                                    const Icon(Icons.lock_outline_rounded, color: kMuted2),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: kMuted2,
                                  ),
                                ),
                              ),
                              validator: (v) =>
                                  (v == null || v.isEmpty) ? 'أدخل كلمة المرور' : null,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: kDanger.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: kDanger.withValues(alpha: 0.3)),
                                ),
                                child: Text(_error!,
                                    style: const TextStyle(color: kDanger, fontSize: 12.5)),
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _busy ? null : _login,
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('تسجيل الدخول'),
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: _busy ? null : _openForgot,
                                child: const Text('نسيت كلمة المرور؟',
                                    style: TextStyle(color: kBlue, fontSize: 12.5)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _openSignup,
                        icon: const Icon(Icons.person_add_alt_1_rounded,
                            color: kBlue, size: 19),
                        label: const Text('إنشاء حساب جديد',
                            style: TextStyle(color: kBlue)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: kLine),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text('رحلة أمل · الإصدار 1.6',
                          textAlign: TextAlign.center,
                          style: mutedStyle(size: 11, color: kMuted2)),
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
