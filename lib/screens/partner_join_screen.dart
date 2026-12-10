import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Public application form for associations, hospitals and donors.
class PartnerJoinScreen extends StatefulWidget {
  final AppState app;
  const PartnerJoinScreen({super.key, required this.app});

  @override
  State<PartnerJoinScreen> createState() => _PartnerJoinScreenState();
}

class _PartnerJoinScreenState extends State<PartnerJoinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _org = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _email = TextEditingController();
  final _note = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  String _kind = 'association';
  bool _consent = false;
  bool _busy = false;
  bool _codeBusy = false;
  bool _codeSent = false;
  bool _emailRequired = false;
  String? _error;

  Map<String, dynamic>? _result;
  String _applicationToken = '';
  List<Map<String, dynamic>> _requiredDocs = const [];
  Set<String> _missing = <String>{};
  int _docsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadEmailStatus();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _org,
      _phone,
      _city,
      _email,
      _note,
      _username,
      _password,
      _code,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadEmailStatus() async {
    try {
      final data = await widget.app.api.emailStatus();
      if (!mounted) return;
      setState(() {
        _emailRequired = data['required'] == true;
      });
    } catch (_) {
      // Verification is optional when the server cannot be reached here.
    }
  }

  bool get _needsOrg => _kind != 'donor';

  String get _kindLabel => switch (_kind) {
        'hospital' => 'مستشفى',
        'donor' => 'متبرع',
        _ => 'جمعية',
      };

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'أدخل بريدًا إلكترونيًا صالحًا أولًا.');
      return;
    }
    setState(() {
      _codeBusy = true;
      _error = null;
    });
    try {
      final data = await widget.app.api.sendEmailCode(
        email: email,
        purpose: 'partner',
        name: _name.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _codeSent = data['required'] != false;
        if (data['required'] == false) _emailRequired = false;
      });
      _snack((data['message'] ?? 'تم إرسال كود التحقق.').toString());
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذّر إرسال الكود — تحقق من الاتصال.');
    } finally {
      if (mounted) setState(() => _codeBusy = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consent) {
      setState(() => _error = 'يجب الإقرار بصحة البيانات قبل الإرسال.');
      return;
    }
    if (_emailRequired && _code.text.trim().isEmpty) {
      setState(() => _error = 'أدخل كود التحقق المرسل إلى بريدك.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await widget.app.requestPartnerJoin({
        'kind': _kind,
        'name': _name.text.trim(),
        'org': _needsOrg ? _org.text.trim() : '',
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'email': _email.text.trim().toLowerCase(),
        'note': _note.text.trim(),
        'username': _username.text.trim().toLowerCase(),
        'password': _password.text,
        if (_code.text.trim().isNotEmpty) 'emailCode': _code.text.trim(),
      });
      if (!mounted) return;
      final docs = (data['requiredDocs'] as List? ?? const [])
          .whereType<Map>()
          .map((m) => m.cast<String, dynamic>())
          .toList();
      setState(() {
        _result = data;
        _applicationToken = (data['applicationToken'] ?? '').toString();
        _requiredDocs = docs;
        _missing = docs.map((d) => '${d['label'] ?? ''}').toSet();
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذّر إرسال الطلب — تحقق من الاتصال وحاول مجددًا.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadDoc(String kind, String label) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 2200,
    );
    if (picked == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await picked.readAsBytes();
      final data = await widget.app.api.uploadPartnerDocument(
        token: _applicationToken,
        kind: kind,
        fileName: picked.name.isEmpty ? '$kind.jpg' : picked.name,
        bytes: Uint8List.fromList(bytes),
      );
      if (!mounted) return;
      setState(() {
        _missing = (data['missingDocs'] as List? ?? const [])
            .map((m) => '$m')
            .toSet();
        _docsCount = (data['docsCount'] as num?)?.toInt() ?? _docsCount + 1;
      });
      _snack(data['complete'] == true
          ? 'اكتملت المستندات المطلوبة — سيُراجع طلبك من الإدارة.'
          : 'تم رفع «$label».');
    } on ApiException catch (e) {
      _snack(e.message, error: true);
    } catch (_) {
      _snack('تعذّر رفع المستند — حاول مجددًا.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? const Color(0xFF3A1418) : null,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلب انضمام شريك'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: _result == null ? _buildForm() : _buildSuccess(),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        children: [
          Text(
            'سجّل جهتك للحصول على حساب في بوابة الشركاء. تُراجع الإدارة الطلب والمستندات قبل التفعيل.',
            style: mutedStyle(size: 13, color: kMuted),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _kind,
            decoration: const InputDecoration(
              labelText: 'نوع الحساب',
              prefixIcon: Icon(Icons.apartment_rounded, color: kMuted2),
            ),
            items: const [
              DropdownMenuItem(value: 'association', child: Text('جمعية')),
              DropdownMenuItem(value: 'hospital', child: Text('مستشفى')),
              DropdownMenuItem(value: 'donor', child: Text('متبرع')),
            ],
            onChanged: _busy
                ? null
                : (v) => setState(() => _kind = v ?? 'association'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            decoration: InputDecoration(
              labelText: _kind == 'donor' ? 'الاسم الكامل' : 'اسم المسؤول',
              prefixIcon: const Icon(Icons.person_outline_rounded, color: kMuted2),
            ),
            validator: (v) =>
                (v == null || v.trim().length < 2) ? 'أدخل الاسم' : null,
          ),
          if (_needsOrg) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _org,
              decoration: InputDecoration(
                labelText: _kind == 'hospital' ? 'اسم المستشفى' : 'اسم الجمعية',
                prefixIcon: const Icon(Icons.business_rounded, color: kMuted2),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'اسم المؤسسة مطلوب' : null,
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'رقم الهاتف',
              hintText: '09xxxxxxxx',
              prefixIcon: Icon(Icons.phone_iphone_rounded, color: kMuted2),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'أدخل رقم الهاتف' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _city,
            decoration: const InputDecoration(
              labelText: 'المدينة',
              prefixIcon: Icon(Icons.location_city_rounded, color: kMuted2),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني',
              prefixIcon: Icon(Icons.alternate_email_rounded, color: kMuted2),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              return value.contains('@') && value.contains('.')
                  ? null
                  : 'أدخل بريدًا إلكترونيًا صالحًا';
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _username,
            keyboardType: TextInputType.text,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'اسم المستخدم (بالإنجليزية)',
              prefixIcon: Icon(Icons.account_circle_outlined, color: kMuted2),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.length < 3) return 'اسم المستخدم 3 أحرف على الأقل';
              if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(value)) {
                return 'حروف إنجليزية أو أرقام فقط بدون مسافات';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور',
              prefixIcon: Icon(Icons.lock_outline_rounded, color: kMuted2),
            ),
            validator: (v) =>
                (v == null || v.length < 8) ? 'كلمة المرور 8 أحرف على الأقل' : null,
          ),
          if (_emailRequired) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'كود التحقق',
                      prefixIcon:
                          Icon(Icons.verified_outlined, color: kMuted2),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _codeBusy ? null : _sendCode,
                    child: Text(_codeSent ? 'إعادة الإرسال' : 'أرسل الكود'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'ملاحظات (اختياري)',
              alignLabelWithHint: true,
            ),
          ),
          CheckboxListTile(
            value: _consent,
            onChanged: _busy
                ? null
                : (v) => setState(() => _consent = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'أقر بأن البيانات صحيحة وأتحمل مسؤولية صحتها.',
              style: mutedStyle(size: 12.5),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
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
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('إرسال طلب الانضمام'),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    final complete = _missing.isEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
      children: [
        HopeCard(
          child: Column(
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFF69D39A), size: 54),
              const SizedBox(height: 10),
              Text(
                'تم استلام طلب انضمامك — $_kindLabel',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: kText),
              ),
              const SizedBox(height: 8),
              Text(
                (_result?['message'] ??
                        'ستُراجع الإدارة طلبك ومستنداتك قبل تفعيل الحساب.')
                    .toString(),
                textAlign: TextAlign.center,
                style: mutedStyle(size: 13),
              ),
              const SizedBox(height: 6),
              Text('رقم الطلب: ${_result?['requestId'] ?? '—'}',
                  style: mutedStyle(size: 11.5, color: kMuted2)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        HopeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.upload_file_rounded, color: kBlue, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('المستندات المطلوبة',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700, color: kText)),
                  ),
                  StatusPill(
                    label: complete ? 'مكتملة' : 'ناقصة (${_missing.length})',
                    color: complete ? const Color(0xFF69D39A) : kGold,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'ارفع صورًا واضحة للمستندات (JPG أو PNG). يمكنك اختيار صورة واحدة لكل نوع.',
                style: mutedStyle(size: 11.5, color: kMuted2),
              ),
              const SizedBox(height: 10),
              if (_requiredDocs.isEmpty)
                Text('لا توجد مستندات مطلوبة لهذه الفئة.',
                    style: mutedStyle(size: 12.5)),
              for (final doc in _requiredDocs) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: kBgSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kLine),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _missing.contains('${doc['label']}')
                            ? Icons.circle_outlined
                            : Icons.check_circle_rounded,
                        size: 19,
                        color: _missing.contains('${doc['label']}')
                            ? kGold
                            : const Color(0xFF69D39A),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${doc['label'] ?? ''}',
                            style: const TextStyle(fontSize: 12.5, color: kText)),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _uploadDoc(
                                '${doc['key']}', '${doc['label']}'),
                        child: Text(
                          _missing.contains('${doc['label']}') ? 'رفع' : 'استبدال',
                          style: const TextStyle(color: kBlue, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text('تم رفع $_docsCount مستند.',
                  style: mutedStyle(size: 11.5, color: kMuted2)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('العودة لتسجيل الدخول'),
        ),
      ],
    );
  }
}
