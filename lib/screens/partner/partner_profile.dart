import 'package:material_ui/material_ui.dart';

import '../../models/partner.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'partner_shell.dart';

const _donorTypes = ['فرد', 'مؤسسة'];
const _contactPrefs = ['هاتف', 'واتساب', 'بريد'];
const _donorInterests = [
  'عام',
  'دعم مالي',
  'أدوية',
  'مواصلات',
  'سكن',
  'دعم نفسي',
  'أجهزة ومستلزمات',
];

class PartnerProfileTab extends StatefulWidget {
  final AppState app;
  const PartnerProfileTab({super.key, required this.app});

  @override
  State<PartnerProfileTab> createState() => _PartnerProfileTabState();
}

class _PartnerProfileTabState extends State<PartnerProfileTab> {
  bool _busy = false;

  Future<void> _edit() async {
    final app = widget.app;
    final profile = app.partnerProfile;
    final user = app.partnerUser;
    if (profile == null || user == null) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProfileDialog(profile: profile, role: user.role),
    );
    if (result == null) return;
    setState(() => _busy = true);
    try {
      await app.savePartnerProfile(result);
      if (!mounted) return;
      showPartnerSnack(context, 'تم حفظ الملف بنجاح.');
    } on ApiException catch (e) {
      if (mounted) showPartnerSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) showPartnerSnack(context, 'تعذّر حفظ الملف — حاول مجددًا.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد الخروج من بوابة الشركاء؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (ok == true) await widget.app.logout();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final user = app.partnerUser;
        final p = app.partnerProfile;
        final donor = user?.isDonor == true;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              PageHeader(
                title: 'ملف الشريك',
                subtitle: 'بيانات جهتك كما تظهر للإدارة.',
                trailing: IconButton(
                  onPressed: _busy ? null : _edit,
                  icon: const Icon(Icons.edit_outlined, color: kBlue),
                  tooltip: 'تعديل',
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: HopeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: kGold.withValues(alpha: 0.14),
                              border: Border.all(
                                  color: kGold.withValues(alpha: 0.4)),
                            ),
                            child: const Icon(Icons.apartment_rounded,
                                color: kGold, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p?.name.isNotEmpty == true
                                      ? p!.name
                                      : (user?.name ?? ''),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: kText),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${user?.kindLabel ?? ''} · ${user?.username ?? ''}',
                                  style: mutedStyle(size: 11.5, color: kMuted2),
                                ),
                              ],
                            ),
                          ),
                          StatusPill(
                            label: user?.status == 'active' ? 'نشط' : 'قيد المراجعة',
                            color: user?.status == 'active'
                                ? const Color(0xFF69D39A)
                                : kGold,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (p?.percent ?? 0).clamp(0, 100) / 100,
                          minHeight: 6,
                          backgroundColor: kBgSoft,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(kBlue),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('اكتمال الملف: ${p?.percent ?? 0}%',
                          style: mutedStyle(size: 11, color: kMuted2)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: HopeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('البيانات',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: kText)),
                      const SizedBox(height: 10),
                      if (donor) ...[
                        _info('نوع المتبرع', p?.donorType ?? ''),
                        if ((p?.organization ?? '').isNotEmpty)
                          _info('المؤسسة', p?.organization ?? ''),
                        _info('مجال الاهتمام', p?.interest ?? ''),
                        _info('طريقة التواصل', p?.contactPref ?? ''),
                      ] else ...[
                        _info('رقم الترخيص', p?.license ?? ''),
                        _info('نوع المؤسسة', p?.subtype ?? ''),
                        _info('العنوان', p?.address ?? ''),
                        _info('مسؤول التواصل', p?.contact ?? ''),
                        _info(
                            user?.isHospital == true ? 'الأقسام' : 'الموقع',
                            p?.extra ?? ''),
                      ],
                      _info('المدينة', p?.city ?? ''),
                      _info('الهاتف', p?.phone ?? ''),
                      _info('البريد', p?.email ?? ''),
                      _info('ملاحظات', p?.notes ?? ''),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: FilledButton.icon(
                  onPressed: _busy ? null : _edit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('تعديل البيانات'),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _logout,
                  icon: const Icon(Icons.logout_rounded, size: 18, color: kDanger),
                  label: const Text('تسجيل الخروج',
                      style: TextStyle(color: kDanger)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: kDanger.withValues(alpha: 0.4)),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text('رحلة أمل · بوابة الشركاء',
                    style: mutedStyle(size: 11, color: kMuted2)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: mutedStyle(size: 12, color: kMuted2)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontSize: 12.5, color: kText, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.profile, required this.role});

  final PartnerProfile profile;
  final String role;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _email;
  late final TextEditingController _notes;
  late final TextEditingController _license;
  late final TextEditingController _address;
  late final TextEditingController _contact;
  late final TextEditingController _extra;
  late final TextEditingController _organization;

  late String _donorType;
  late String _contactPref;
  late String _interest;

  bool get _donor => widget.role == 'donor';

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _name = TextEditingController(text: p.name);
    _phone = TextEditingController(text: p.phone);
    _city = TextEditingController(text: p.city);
    _email = TextEditingController(text: p.email);
    _notes = TextEditingController(text: p.notes);
    _license = TextEditingController(text: p.license);
    _address = TextEditingController(text: p.address);
    _contact = TextEditingController(text: p.contact);
    _extra = TextEditingController(text: p.extra);
    _organization = TextEditingController(text: p.organization);
    _donorType = _donorTypes.contains(p.donorType) ? p.donorType : _donorTypes[0];
    _contactPref =
        _contactPrefs.contains(p.contactPref) ? p.contactPref : _contactPrefs[0];
    _interest = _donorInterests.contains(p.interest) ? p.interest : _donorInterests[0];
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _city,
      _email,
      _notes,
      _license,
      _address,
      _contact,
      _extra,
      _organization,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.length < 2) return;
    final body = <String, dynamic>{
      'name': name,
      'city': _city.text.trim(),
      'phone': _phone.text.trim(),
      'email': _email.text.trim(),
      'notes': _notes.text.trim(),
    };
    if (_donor) {
      body['donorType'] = _donorType;
      body['contactPref'] = _contactPref;
      body['interest'] = _interest;
      body['organization'] =
          _donorType == 'مؤسسة' ? _organization.text.trim() : '';
    } else {
      body['license'] = _license.text.trim();
      body['address'] = _address.text.trim();
      body['contact'] = _contact.text.trim();
      body['extra'] = _extra.text.trim();
    }
    Navigator.pop(context, body);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعديل بيانات الملف'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(
                  labelText: _donor ? 'الاسم الكامل' : 'اسم المؤسسة'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'الهاتف'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _city,
              decoration: const InputDecoration(labelText: 'المدينة'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'البريد الإلكتروني'),
            ),
            if (_donor) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _donorType,
                decoration: const InputDecoration(labelText: 'نوع المتبرع'),
                items: _donorTypes
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => setState(() => _donorType = v ?? _donorTypes[0]),
              ),
              if (_donorType == 'مؤسسة') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _organization,
                  decoration:
                      const InputDecoration(labelText: 'اسم المؤسسة المتبرعة'),
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _contactPref,
                decoration: const InputDecoration(labelText: 'طريقة التواصل'),
                items: _contactPrefs
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _contactPref = v ?? _contactPrefs[0]),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _interest,
                decoration: const InputDecoration(labelText: 'مجال الاهتمام'),
                items: _donorInterests
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _interest = v ?? _donorInterests[0]),
              ),
            ] else ...[
              const SizedBox(height: 10),
              TextField(
                controller: _license,
                decoration: const InputDecoration(labelText: 'رقم الترخيص'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'العنوان'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _contact,
                decoration:
                    const InputDecoration(labelText: 'مسؤول التواصل'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _extra,
                decoration: InputDecoration(
                  labelText: widget.role == 'hospital' ? 'الأقسام' : 'الموقع',
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظات',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
          onPressed: _save,
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
