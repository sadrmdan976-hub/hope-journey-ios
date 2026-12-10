import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/partner_form.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  int _filter = 0; // 0 all, 1 active, 2 pending, 3 disabled
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المستخدمون', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'حسابات البوابة والأدوار والصلاحيات',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'إضافة حساب',
            onPressed: () async {
              final ok = await showCreatePartnerDialog(context, widget.controller);
              if (ok && context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('تم إنشاء الحساب.')));
              }
            },
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 21),
          ),
          IconButton(
            tooltip: 'تحديث',
            onPressed: () => widget.controller.refreshOverview(silent: true),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final overview = widget.controller.overview;
          if (overview == null) {
            if (widget.controller.overviewLoading) return const LoadingList();
            return ErrorState(
              message: widget.controller.overviewError ?? 'لا توجد بيانات.',
              onRetry: widget.controller.refreshOverview,
            );
          }
          final query = _query.trim().toLowerCase();
          final users = overview.users.where((u) {
            if (_filter == 1 && u.status != 'active') return false;
            if (_filter == 2 && u.status != 'pending') return false;
            if (_filter == 3 && u.status == 'active') return false;
            if (query.isEmpty) return true;
            return [u.name, u.username, u.roleName, u.org, u.city, u.phone, u.email]
                .join(' ')
                .toLowerCase()
                .contains(query);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث بالاسم أو اسم المستخدم…',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _chip('الكل', 0, overview.users.length),
                    _chip('نشط', 1, overview.users.where((u) => u.status == 'active').length),
                    _chip('معلّق', 2, overview.users.where((u) => u.status == 'pending').length),
                    _chip('موقوف', 3, overview.users.where((u) => u.status != 'active' && u.status != 'pending').length),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  color: kAdminAccent,
                  backgroundColor: kAdminSurface,
                  onRefresh: () => widget.controller.refreshOverview(silent: true),
                  child: users.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            EmptyState(
                              icon: Icons.manage_accounts_rounded,
                              title: 'لا توجد حسابات مطابقة',
                              description: 'عدّل الفلتر أو البحث.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: users.length,
                          itemBuilder: (context, index) => _UserTile(
                            user: users[index],
                            controller: widget.controller,
                            roles: overview.roles,
                            onChanged: () {
                              if (mounted) setState(() {});
                            },
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, int value, int count) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text('$label  $count'),
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.controller,
    required this.roles,
    required this.onChanged,
  });

  final AdminUser user;
  final AdminController controller;
  final List<AdminRole> roles;
  final VoidCallback onChanged;

  Color get _tone {
    switch (user.status) {
      case 'active':
        return kAdminAccent;
      case 'pending':
        return kAdminWarn;
      default:
        return kAdminDanger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      onTap: () => _open(context),
      child: Row(
        children: [
          Avatar(name: user.name, size: 40, color: _tone),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusChip(label: _statusLabel(user.status), color: _tone),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${user.roleName} · ${user.username}'
                  '${user.city.isEmpty ? '' : ' · ${user.city}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: kAdminMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_left_rounded, color: kAdminMuted, size: 20),
        ],
      ),
    );
  }

  static String _statusLabel(String status) => switch (status) {
        'active' => 'نشط',
        'pending' => 'معلّق',
        'disabled' => 'موقوف',
        _ => status,
      };

  void _open(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kAdminSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Avatar(name: user.name, size: 48, color: _tone),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('${user.roleName} · ${user.username}',
                            style: const TextStyle(fontSize: 10.5, color: kAdminMuted)),
                      ],
                    ),
                  ),
                  StatusChip(label: _statusLabel(user.status), color: _tone),
                ],
              ),
              const SizedBox(height: 16),
              _row('المؤسسة', user.org),
              _row('المدينة', user.city),
              _row('الهاتف', user.phone),
              _row('البريد', user.email),
              _row('تاريخ الإنشاء', formatDateTime(user.createdAt)),
              _row('آخر دخول', user.lastLoginAt.isEmpty ? 'لم يدخل بعد' : formatDateTime(user.lastLoginAt)),
              if (user.status != 'pending') ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _resetPassword(context),
                        icon: const Icon(Icons.key_rounded, size: 17),
                        label: const Text('كلمة مرور جديدة', style: TextStyle(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _toggleStatus(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: user.active ? kAdminDanger : kAdminAccent,
                          side: BorderSide(
                            color: (user.active ? kAdminDanger : kAdminAccent)
                                .withValues(alpha: 0.5),
                          ),
                        ),
                        icon: Icon(
                          user.active ? Icons.block_rounded : Icons.play_circle_outline_rounded,
                          size: 17,
                        ),
                        label: Text(
                          user.active ? 'إيقاف الحساب' : 'تفعيل الحساب',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (roles.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('الأدوار المتاحة في البوابة',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ...roles.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${r.name}: ${r.modules.isEmpty ? 'بلا وحدات' : r.modules.join('، ')}',
                      style: const TextStyle(fontSize: 10.5, color: kAdminMuted, height: 1.5),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleStatus(BuildContext context) async {
    final activate = !user.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: Text(activate ? 'تفعيل الحساب' : 'إيقاف الحساب', style: const TextStyle(fontSize: 16)),
        content: Text(
          activate
              ? 'سيتمكن المستخدم من الدخول إلى البوابة من جديد.'
              : 'سيتم إنهاء جلسات المستخدم الحالية ومنعه من الدخول حتى إعادة تفعيله.',
          style: const TextStyle(fontSize: 12.5, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(activate ? 'تفعيل' : 'إيقاف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await controller.setUserStatus(user.id, activate ? 'active' : 'disabled');
      if (context.mounted) Navigator.of(context).pop();
      onChanged();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _resetPassword(BuildContext context) async {
    final password = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: const Text('كلمة مرور جديدة', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'ستُنهى جلسات الحساب الحالية بعد التغيير.',
              style: TextStyle(fontSize: 12, color: kAdminMuted, height: 1.6),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: true,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'كلمة المرور (8 أحرف على الأقل)',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await controller.setUserPassword(user.id, password.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('تم تحديث كلمة المرور.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Widget _row(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: kAdminMuted)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12.5, height: 1.5))),
        ],
      ),
    );
  }
}
