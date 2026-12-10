import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SignupScreen extends StatefulWidget {
  final AppState app;
  const SignupScreen({super.key, required this.app});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _code = TextEditingController();

  static const _roles = ['مريض', 'أحد أفراد الأسرة', 'مرافق'];
  String _role = 'مريض';
  bool _consent = false;
  bool _obscure = true;
  bool _busy = false;
  bool _sendingCode = false;
  bool _required = false;
  bool _mailChecked = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _checkMail();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _checkMail() async {
    try {
      final status = await widget.app.api.emailStatus();
      if (!mounted) return;
      setState(() {
        _required = status['required'] == true;
        _mailChecked = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _mailChecked = true;
        _required = false;
        _info = null;
      });
    }
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'أدخل بريدًا إلكترونيًا صالحًا أولًا.');
      return;
    }
    setState(() {
      _sendingCode = true;
      _error = null;
      _info = null;
    });
    try {
      final data = await widget.app.api.sendEmailCode(
        email: email,
        purpose: 'patient',
        name: _name.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _required = data['required'] != false;
        _info = (data['message'] ?? 'أرسلنا كود التحقق إلى بريدك.').toString();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر إرسال الكود — تحقق من الاتصال.');
    } finally {
      if (mounted) setState(() => _sendingCode = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consent) {
      setState(() => _error = 'يجب الموافقة على سياسة الخصوصية للمتابعة.');
      return;
    }
    if (_required && _code.text.trim().isEmpty) {
      setState(() => _error = 'أدخل كود التحقق المرسل إلى بريدك أو اطلب كودًا جديدًا.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.app.register(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        city: _city.text.trim(),
        email: _email.text.trim(),
        role: _role,
        password: _password.text,
        consent: _consent,
        emailCode: _code.text.trim(),
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر إنشاء الحساب — تحقق من الاتصال.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('إنشاء حساب جديد'),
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
                    'أنشئ حسابك لمتابعة طلباتك ومستنداتك مع فريق رحلة أمل.',
                    style: mutedStyle(size: 13),
                  ),
                  const SizedBox(height: 16),
                  HopeCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              labelText: 'الاسم الكامل', isDense: true),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'أدخل اسمًا لا يقل عن حرفين'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              labelText: 'رقم الهاتف', hintText: '09xxxxxxxx', isDense: true),
                          validator: (v) {
                            final s = (v ?? '').trim();
                            if (!RegExp(r'^[0-9+\-\s]{6,20}$').hasMatch(s)) {
                              return 'أدخل رقم هاتف صالحًا (6 أرقام على الأقل)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _city,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              labelText: 'المدينة', isDense: true),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          textDirection: TextDirection.ltr,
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
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _role,
                          decoration: const InputDecoration(
                              labelText: 'الصفة', isDense: true),
                          items: _roles
                              .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _role = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'كلمة المرور',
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
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                              labelText: 'تأكيد كلمة المرور', isDense: true),
                          validator: (v) => v != _password.text
                              ? 'كلمتا المرور غير متطابقتين'
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (_mailChecked && _required) ...[
                    const SizedBox(height: 12),
                    HopeCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('التحقق من البريد',
                              style: TextStyle(
                                  color: kText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                            'سنرسل كودًا مكوّنًا من 6 أرقام إلى بريدك لتأكيد الحساب.',
                            style: mutedStyle(size: 12, color: kMuted2),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _code,
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                  decoration: const InputDecoration(
                                      labelText: 'كود التحقق',
                                      counterText: '',
                                      isDense: true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _sendingCode ? null : _sendCode,
                                child: _sendingCode
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: kBlue))
                                    : const Text('إرسال الكود'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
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
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: _consent,
                    onChanged: (v) => setState(() => _consent = v == true),
                    contentPadding: EdgeInsets.zero,
                    activeColor: kBlue,
                    title: Text('أوافق على سياسة الخصوصية وشروط الاستخدام',
                        style: mutedStyle(size: 12.5, color: kText)),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('إنشاء الحساب'),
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
