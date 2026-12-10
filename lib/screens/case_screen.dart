import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'documents_screen.dart';

class CaseScreen extends StatefulWidget {
  final AppState app;
  const CaseScreen({super.key, required this.app});

  @override
  State<CaseScreen> createState() => _CaseScreenState();
}

class _CaseScreenState extends State<CaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _gender = '';
  String _marital = '';
  String _cancerType = '';
  String _bloodType = '';
  bool _consent = false;
  String _reviewStatus = 'pending';
  String _reviewReason = '';
  Map<String, dynamic>? _case;
  List<Map<String, dynamic>> _documents = [];

  static const _fields = [
    'birthDate',
    'nationalId',
    'address',
    'occupation',
    'familyCount',
    'diagnosis',
    'diagnosisDate',
    'stage',
    'treatingCenter',
    'physician',
    'allergies',
    'chronicConditions',
    'medications',
    'treatmentNotes',
    'emergencyName',
    'emergencyPhone',
  ];

  static const _genders = ['', 'ذكر', 'أنثى'];
  static const _maritals = ['', 'أعزب', 'متزوج', 'مطلق', 'أرمل'];
  static const _bloodTypes = ['', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'غير معروف'];
  static const _cancerTypes = <String, String>{
    '': 'غير محدد',
    'breast': 'سرطان الثدي',
    'colorectal': 'القولون والمستقيم',
    'prostate': 'البروستاتا',
    'lung': 'الرئة',
    'blood': 'الدم',
    'other': 'أخرى',
  };

  @override
  void initState() {
    super.initState();
    for (final key in _fields) {
      _controllers[key] = TextEditingController();
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _c(String key) => _controllers[key]!;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.app.loadCase();
      final rawCase = data['case'];
      final rawDocs = data['documents'];
      if (!mounted) return;
      if (rawCase is! Map) throw const FormatException('case');
      final c = Map<String, dynamic>.from(rawCase);
      for (final key in _fields) {
        final value = c[key];
        _c(key).text = key == 'familyCount' && (value == null || value == 0)
            ? ''
            : (value ?? '').toString();
      }
      setState(() {
        _case = c;
        _documents = rawDocs is List
            ? rawDocs
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
        _gender = _genders.contains(c['gender']) ? c['gender'] as String : '';
        _marital = _maritals.contains(c['maritalStatus'])
            ? c['maritalStatus'] as String
            : '';
        _cancerType = _cancerTypes.containsKey(c['cancerType'])
            ? c['cancerType'] as String
            : '';
        _bloodType = _bloodTypes.contains(c['bloodType'])
            ? c['bloodType'] as String
            : '';
        _consent = c['sharingConsent'] == true;
        _reviewStatus = (c['reviewStatus'] ?? 'pending').toString();
        _reviewReason = (c['reviewReason'] ?? '').toString();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تحميل الملف الطبي — تحقق من الاتصال.';
        });
      }
    }
  }

  String? _dateValidator(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    final parsed = DateTime.tryParse(v);
    if (parsed == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) {
      return 'استخدم الصيغة YYYY-MM-DD';
    }
    final today = DateTime.now();
    final cmp = DateTime(parsed.year, parsed.month, parsed.day)
        .compareTo(DateTime(today.year, today.month, today.day));
    if (cmp > 0) {
      return 'التاريخ لا يمكن أن يكون في المستقبل';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = <String, dynamic>{
        'birthDate': _c('birthDate').text.trim(),
        'gender': _gender,
        'nationalId': _c('nationalId').text.trim(),
        'address': _c('address').text.trim(),
        'occupation': _c('occupation').text.trim(),
        'maritalStatus': _marital,
        'familyCount': int.tryParse(_c('familyCount').text.trim()) ?? 0,
        'diagnosis': _c('diagnosis').text.trim(),
        'diagnosisDate': _c('diagnosisDate').text.trim(),
        'cancerType': _cancerType,
        'stage': _c('stage').text.trim(),
        'treatingCenter': _c('treatingCenter').text.trim(),
        'physician': _c('physician').text.trim(),
        'bloodType': _bloodType,
        'allergies': _c('allergies').text.trim(),
        'chronicConditions': _c('chronicConditions').text.trim(),
        'medications': _c('medications').text.trim(),
        'treatmentNotes': _c('treatmentNotes').text.trim(),
        'emergencyName': _c('emergencyName').text.trim(),
        'emergencyPhone': _c('emergencyPhone').text.trim(),
        'sharingConsent': _consent,
      };
      final data = await widget.app.saveCase(payload);
      if (!mounted) return;
      final rawCase = data['case'];
      final rawDocs = data['documents'];
      setState(() {
        if (rawCase is Map) {
          _case = Map<String, dynamic>.from(rawCase);
          _reviewStatus = (_case!['reviewStatus'] ?? 'pending').toString();
          _reviewReason = (_case!['reviewReason'] ?? '').toString();
        }
        if (rawDocs is List) {
          _documents = rawDocs
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الملف الطبي وإرساله للمراجعة')),
      );
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) {
        setState(() => _error = e.message);
        _snack(e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'تعذّر الحفظ — تحقق من الاتصال.');
        _snack('تعذّر الحفظ — تحقق من الاتصال.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openDocuments() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DocumentsScreen(app: widget.app)),
    );
    if (mounted) _load();
  }

  Widget _field(
    String key,
    String label, {
    TextInputType? keyboard,
    int maxLines = 1,
    int? maxLength,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _c(key),
        keyboardType: keyboard,
        maxLines: maxLines,
        maxLength: maxLength,
        textInputAction: maxLines == 1 ? TextInputAction.next : TextInputAction.newline,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          isDense: true,
          counterText: '',
        ),
        validator: validator,
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label, isDense: true),
        items: items
            .map((v) => DropdownMenuItem(
                  value: v,
                  child: Text(v.isEmpty ? 'غير محدد' : v),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HopeCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: const TextStyle(
                    color: kText, fontSize: 14.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 13),
            ...children,
          ],
        ),
      ),
    );
  }

  (String, Color) _reviewInfo() {
    switch (_reviewStatus) {
      case 'verified':
        return ('الملف معتمد من الإدارة', const Color(0xFF67D6A3));
      case 'needs_update':
        return ('الإدارة تطلب تحديثًا', kGold);
      default:
        return ('الملف بانتظار المراجعة', kBlue);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: const Text('الملف الطبي'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kBlue))
          : _error != null && _case == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ErrorCard(message: _error!, onRetry: _load),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                    children: [
                      Builder(builder: (_) {
                        final info = _reviewInfo();
                        return HopeCard(
                          color: info.$2.withValues(alpha: 0.08),
                          border: info.$2.withValues(alpha: 0.25),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.verified_user_outlined,
                                      color: info.$2, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(info.$1,
                                        style: TextStyle(
                                            color: info.$2,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                  if ((_case?['caseNumber'] ?? '').toString().isNotEmpty)
                                    Text(
                                      (_case!['caseNumber'] ?? '').toString(),
                                      style: mutedStyle(size: 10.5, color: kMuted2),
                                      textDirection: TextDirection.ltr,
                                    ),
                                ],
                              ),
                              if (_reviewStatus == 'needs_update' &&
                                  _reviewReason.isNotEmpty) ...[
                                const SizedBox(height: 7),
                                Text(_reviewReason,
                                    style: mutedStyle(size: 11.5, color: kText)),
                              ],
                              const SizedBox(height: 5),
                              Text(
                                'أي تعديل يعيد الملف للمراجعة. المستندات تُرفع من تبويب "الملفات".',
                                style: mutedStyle(size: 10.5, color: kMuted2),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      _section('البيانات الأساسية', [
                        _field('birthDate', 'تاريخ الميلاد',
                            keyboard: TextInputType.datetime,
                            hint: 'YYYY-MM-DD',
                            validator: _dateValidator),
                        _dropdown(
                          label: 'الجنس',
                          value: _gender,
                          items: _genders,
                          onChanged: (v) => setState(() => _gender = v ?? ''),
                        ),
                        _field('nationalId', 'الرقم الوطني',
                            keyboard: TextInputType.number, maxLength: 30),
                        _field('address', 'العنوان', maxLength: 160),
                        _field('occupation', 'المهنة', maxLength: 80),
                        _dropdown(
                          label: 'الحالة الاجتماعية',
                          value: _marital,
                          items: _maritals,
                          onChanged: (v) => setState(() => _marital = v ?? ''),
                        ),
                        _field(
                          'familyCount',
                          'عدد أفراد الأسرة',
                          keyboard: TextInputType.number,
                          maxLength: 2,
                          validator: (v) {
                            final raw = (v ?? '').trim();
                            if (raw.isEmpty) return null;
                            final n = int.tryParse(raw);
                            if (n == null || n < 0 || n > 50) {
                              return 'أدخل رقمًا بين 0 و50';
                            }
                            return null;
                          },
                        ),
                      ]),
                      _section('المعلومات الطبية', [
                        _field('diagnosis', 'التشخيص', maxLength: 160),
                        _field('diagnosisDate', 'تاريخ التشخيص',
                            keyboard: TextInputType.datetime,
                            hint: 'YYYY-MM-DD',
                            validator: _dateValidator),
                        _dropdown(
                          label: 'نوع السرطان',
                          value: _cancerType,
                          items: _cancerTypes.keys.toList(),
                          onChanged: (v) => setState(() => _cancerType = v ?? ''),
                        ),
                        _field('stage', 'المرحلة', maxLength: 40),
                        _field('treatingCenter', 'مركز العلاج', maxLength: 120),
                        _field('physician', 'الطبيب المعالج', maxLength: 80),
                        _dropdown(
                          label: 'فصيلة الدم',
                          value: _bloodType,
                          items: _bloodTypes,
                          onChanged: (v) => setState(() => _bloodType = v ?? ''),
                        ),
                        _field('allergies', 'الحساسية', maxLines: 2, maxLength: 300),
                        _field('chronicConditions', 'الأمراض المزمنة',
                            maxLines: 2, maxLength: 300),
                        _field('medications', 'الأدوية الحالية',
                            maxLines: 2, maxLength: 500),
                        _field('treatmentNotes', 'ملاحظات العلاج',
                            maxLines: 3, maxLength: 1000),
                      ]),
                      _section('جهة اتصال الطوارئ', [
                        _field('emergencyName', 'الاسم', maxLength: 80),
                        _field('emergencyPhone', 'رقم الهاتف',
                            keyboard: TextInputType.phone,
                            maxLength: 20,
                            validator: (v) {
                              final raw = (v ?? '').trim();
                              if (raw.isEmpty) return null;
                              if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(raw)) {
                                return 'رقم غير صالح — أرقام فقط مع + اختياري';
                              }
                              return null;
                            }),
                      ]),
                      HopeCard(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: kBlue,
                          value: _consent,
                          onChanged: (v) => setState(() => _consent = v),
                          title: const Text('الموافقة على مشاركة الملف',
                              style: TextStyle(color: kText, fontSize: 13.5)),
                          subtitle: Text(
                            'تسمح للإدارة والجهات الشريكة المصرّح لها بالاطلاع على الملف والمستندات.',
                            style: mutedStyle(size: 11, color: kMuted2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      HopeCard(
                        child: Row(
                          children: [
                            const Icon(Icons.folder_copy_outlined, color: kBlue, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _documents.isEmpty
                                    ? 'لا مستندات مرتبطة بعد'
                                    : '${_documents.length} مستند مرتبط بالملف',
                                style: const TextStyle(color: kText, fontSize: 13),
                              ),
                            ),
                            TextButton(
                              onPressed: _openDocuments,
                              child: const Text('إدارة المستندات',
                                  style: TextStyle(color: kBlue, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!,
                            style: const TextStyle(color: kDanger, fontSize: 12)),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('حفظ الملف الطبي'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
