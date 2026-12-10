import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  final AppState app;
  const LoginScreen({super.key, required this.app});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _server = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  bool _serverBusy = false;
  bool _obscure = true;
  bool _showServer = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _server.text = widget.app.baseUrl;
    if (widget.app.lastError != null) _error = widget.app.lastError;
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _server.dispose();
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
      setState(() => _error = 'تعذّر الاتصال بالمنصة — تحقق من الشبكة أو عنوان الخادم.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveServer() async {
    setState(() {
      _serverBusy = true;
      _error = null;
    });
    final ok = await widget.app.setServer(_server.text);
    if (!mounted) return;
    setState(() {
      _serverBusy = false;
      if (!ok) _error = widget.app.lastError;
      _server.text = widget.app.baseUrl;
    });
    if (ok) {
      _snack('تم الاتصال بالمنصة');
    }
  }

  Future<void> _stable() async {
    setState(() {
      _serverBusy = true;
      _error = null;
    });
    final ok = await widget.app.useStableLink();
    if (!mounted) return;
    setState(() {
      _serverBusy = false;
      if (!ok) _error = widget.app.lastError;
      _server.text = widget.app.baseUrl;
    });
    if (ok) _snack('تم ضبط الرابط الثابت');
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
                      const Center(child: HopeLogo()),
                      const SizedBox(height: 22),
                      const Text('رحلة أمل',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: kBlue, fontSize: 32, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      const Text('HOPE JOURNEY',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: kMuted2, fontSize: 11, letterSpacing: 4)),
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
                                prefixIcon: Icon(Icons.phone_iphone_rounded, color: kMuted2),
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
                                prefixIcon: const Icon(Icons.lock_outline_rounded, color: kMuted2),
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
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => setState(() => _showServer = !_showServer),
                              child: Text(
                                _showServer ? 'إخفاء إعداد الاتصال' : 'إعداد الاتصال بالمنصة',
                                style: const TextStyle(color: kBlue, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_showServer) ...[
                        const SizedBox(height: 12),
                        HopeCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('عنوان المنصة',
                                  style: mutedStyle(size: 12, color: kMuted)),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _server,
                                keyboardType: TextInputType.url,
                                textDirection: TextDirection.ltr,
                                decoration: const InputDecoration(
                                  hintText: 'https://your-server.example',
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: _serverBusy ? null : _stable,
                                      child: _serverBusy
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2, color: kBlue),
                                            )
                                          : const Text('الرابط الثابت'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: _serverBusy ? null : _saveServer,
                                      child: const Text('حفظ واختبار'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'الرابط الثابت يحوّل تلقائيًا إلى النشر العام الحالي. '
                                'على شبكة محلية استخدم عنوان الخادم مثل http://192.168.1.103:8090.',
                                style: mutedStyle(size: 11.5, color: kMuted2),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        'لإنشاء حساب جديد تواصل مع الإدارة المركزية بعد تجهيز حسابك.',
                        textAlign: TextAlign.center,
                        style: mutedStyle(size: 11.5, color: kMuted2),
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
