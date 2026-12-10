import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final AppState app;
  const ForgotPasswordScreen({super.key, required this.app});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _codeSent = false;
  bool _done = false;
  bool _obscure = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      final data = await widget.app.api.forgotPassword(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _info = (data['message'] ?? 'إذا كان البريد مسجّلًا فسيصلك كود إعادة التعيين.')
            .toString();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر إرسال الطلب — تحقق من الاتصال.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      final data = await widget.app.api.resetPassword(
        email: _email.text.trim(),
        code: _code.text.trim(),
        newPassword: _password.text,
      );
      if (!mounted) return;
      setState(() {
        _done = true;
        _info = (data['message'] ?? 'تم تعيين كلمة المرور الجديدة.').toString();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر إعادة التعيين — تحقق من الاتصال.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('نسيت كلمة المرور'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'أدخل بريدك المسجّل، ثم استخدم الكود المرسل لتعيين كلمة مرور جديدة.',
                    style: mutedStyle(size: 13),
                  ),
                  const SizedBox(height: 16),
                  HopeCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textDirection: TextDirection.ltr,
                          enabled: !_done,
                          decoration: const InputDecoration(
                              labelText: 'البريد الإلكتروني',
                              hintText: 'name@example.com',
                              isDense: true),
                          validator: (v) {
                            final s = (v ?? '').trim();
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
                              return 'أدخل بريدًا إلكترونيًا صالحًا';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: (_busy || _done) ? null : _sendCode,
                          child: _busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: kBlue))
                              : Text(_codeSent ? 'إعادة إرسال الكود' : 'إرسال كود إعادة التعيين'),
                        ),
                        if (_codeSent && !_done) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _code,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: const InputDecoration(
                                labelText: 'الكود المكوّن من 6 أرقام',
                                counterText: '',
                                isDense: true),
                            validator: (v) => (v == null || !RegExp(r'^\d{6}$').hasMatch(v.trim()))
                                ? 'أدخل الكود المكوّن من 6 أرقام'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور الجديدة',
                              helperText: '8 أحرف على الأقل',
                              isDense: true,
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
                            validator: (v) => (v == null || v.length < 8)
                                ? 'كلمة المرور يجب أن تكون 8 أحرف على الأقل'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirm,
                            obscureText: _obscure,
                            decoration: const InputDecoration(
                                labelText: 'تأكيد كلمة المرور', isDense: true),
                            validator: (v) =>
                                v != _password.text ? 'كلمتا المرور غير متطابقتين' : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_info != null) ...[
                    const SizedBox(height: 12),
                    Text(_info!,
                        style: const TextStyle(color: Color(0xFF69D39A), fontSize: 12.5)),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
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
                  const SizedBox(height: 16),
                  if (_done)
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('العودة لتسجيل الدخول'),
                    )
                  else if (_codeSent)
                    FilledButton(
                      onPressed: _busy ? null : _reset,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('تعيين كلمة المرور'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
