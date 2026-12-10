import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/owner_server_dialog.dart';
import 'case_screen.dart';
import 'notifications_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppState app;
  const ProfileScreen({super.key, required this.app});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _city;
  late String _roleValue;
  static const _roles = ['مريض', 'أحد أفراد الأسرة', 'مرافق'];
  bool _saving = false;
  bool _notifOn = false;
  String? _error;
  int _versionTaps = 0;
  DateTime? _firstVersionTap;

  @override
  void initState() {
    super.initState();
    final p = widget.app.patient;
    _name = TextEditingController(text: p?.name ?? '');
    _city = TextEditingController(text: p?.city ?? '');
    _roleValue = _roles.contains(p?.role) ? p!.role : 'مريض';
    widget.app.notifications.areEnabled().then((v) {
      if (mounted) setState(() => _notifOn = v);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.app.saveProfile(
        name: _name.text.trim(),
        city: _city.text.trim(),
        role: _roleValue,
      );
      if (!mounted) return;
      _snack('تم حفظ بياناتك');
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر الحفظ — تحقق من الاتصال.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value) {
      final ok = await widget.app.notifications.requestPermissions();
      final enabled = await widget.app.notifications.areEnabled();
      if (!mounted) return;
      setState(() => _notifOn = enabled);
      if (!ok && !enabled) {
        _snack('الإشعارات ممنوعة من إعدادات النظام — فعّلها من إعدادات التطبيق.');
      }
    } else {
      final enabled = await widget.app.notifications.areEnabled();
      if (!mounted) return;
      setState(() => _notifOn = enabled);
      _snack('لإيقاف الإشعارات استخدم إعدادات النظام — لا يمكن إيقافها من داخل التطبيق.');
    }
  }

  void _tapVersion() {
    final now = DateTime.now();
    final first = _firstVersionTap;
    if (first == null || now.difference(first) > const Duration(seconds: 4)) {
      _firstVersionTap = now;
      _versionTaps = 0;
    }
    _versionTaps++;
    if (_versionTaps >= 7) {
      _versionTaps = 0;
      _firstVersionTap = null;
      showOwnerServerDialog(context, widget.app);
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => NotificationsScreen(app: widget.app)),
    );
    if (mounted) widget.app.refreshUnread();
  }

  Future<void> _openCase() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CaseScreen(app: widget.app)),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد الخروج من حسابك على هذا الجهاز؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (confirmed == true) await widget.app.logout();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.app.patient;
    final initial = (p?.name.trim().isNotEmpty ?? false)
        ? p!.name.trim().substring(0, 1)
        : '؟';
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          const PageHeader(title: 'حسابي', subtitle: 'بياناتك الشخصية وإعدادات التطبيق'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HopeCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: kBlueStrong,
                    child: Text(initial,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p?.name ?? '—',
                            style: const TextStyle(
                                color: kText, fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(p?.phone ?? '', style: mutedStyle(size: 12.5),
                            textDirection: TextDirection.ltr),
                      ],
                    ),
                  ),
                  StatusPill(label: p?.role ?? 'مريض', color: kBlue),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HopeCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_shared_outlined, color: kBlue),
                    title: const Text('الملف الطبي',
                        style: TextStyle(color: kText, fontSize: 13.5)),
                    subtitle: Text('البيانات الصحية والمستشفيات والطوارئ',
                        style: mutedStyle(size: 11, color: kMuted2)),
                    trailing: const Icon(Icons.chevron_left_rounded, color: kMuted2),
                    onTap: _openCase,
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Badge(
                      isLabelVisible: widget.app.unreadNotifications > 0,
                      label: Text('${widget.app.unreadNotifications}'),
                      backgroundColor: kGold,
                      textColor: const Color(0xFF1A1204),
                      child: const Icon(Icons.notifications_none_rounded, color: kBlue),
                    ),
                    title: const Text('الإشعارات',
                        style: TextStyle(color: kText, fontSize: 13.5)),
                    subtitle: Text('عرض كل التنبيهات وتحديد المقروء',
                        style: mutedStyle(size: 11, color: kMuted2)),
                    trailing: const Icon(Icons.chevron_left_rounded, color: kMuted2),
                    onTap: _openNotifications,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HopeCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('البيانات الشخصية',
                        style: TextStyle(
                            color: kText, fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'الاسم الكامل',
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 2) ? 'أدخل اسمك' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _city,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'المدينة',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _roleValue,
                      decoration: const InputDecoration(
                        labelText: 'الصفة',
                        isDense: true,
                      ),
                      items: _roles
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _roleValue = v);
                      },
                    ),
                    if (p?.email.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Text('البريد: ${p!.email}',
                          style: mutedStyle(size: 12), textDirection: TextDirection.ltr),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!, style: const TextStyle(color: kDanger, fontSize: 12)),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('حفظ التغييرات'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HopeCard(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: kBlue,
                value: _notifOn,
                onChanged: _toggleNotifications,
                title: const Text('الإشعارات',
                    style: TextStyle(color: kText, fontSize: 14)),
                subtitle: Text(
                  'تنبيهات الرسائل وتحديثات الطلبات أثناء فتح التطبيق',
                  style: mutedStyle(size: 11.5, color: kMuted2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded, color: kDanger, size: 19),
              label: const Text('تسجيل الخروج', style: TextStyle(color: kDanger)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: kLine)),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _tapVersion,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('رحلة أمل · الإصدار 1.6',
                    style: mutedStyle(size: 11, color: kMuted2)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
