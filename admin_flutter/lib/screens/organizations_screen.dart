import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/partner_form.dart';

class OrganizationsScreen extends StatefulWidget {
  const OrganizationsScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<OrganizationsScreen> createState() => _OrganizationsScreenState();
}

class _OrganizationsScreenState extends State<OrganizationsScreen> {
  int _tab = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الجهات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'الجمعيات والمستشفيات والمتبرعون المسجلون',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'إضافة جهة',
            onPressed: () async {
              final ok = await showCreatePartnerDialog(context, widget.controller);
              if (ok && mounted) _snack('تم إنشاء الحساب بنجاح.');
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
          final institutions = overview.institutions.where((i) {
            if (query.isEmpty) return true;
            return [i.name, i.account, i.username, i.city, i.phone, i.contact]
                .join(' ')
                .toLowerCase()
                .contains(query);
          }).toList();
          final joins = overview.partnerRequests.where((r) {
            if (query.isEmpty) return true;
            return [r.name, r.org, r.phone, r.email, r.city, r.username]
                .join(' ')
                .toLowerCase()
                .contains(query);
          }).toList();
          final pending = overview.partnerRequests.where((r) => r.pending).length;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث باسم الجهة أو الحساب…',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _TabButton(
                        label: 'الجهات المسجلة',
                        count: institutions.length,
                        selected: _tab == 0,
                        onTap: () => setState(() => _tab = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TabButton(
                        label: 'طلبات الانضمام',
                        count: pending,
                        selected: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  color: kAdminAccent,
                  backgroundColor: kAdminSurface,
                  onRefresh: () => widget.controller.refreshOverview(silent: true),
                  child: _tab == 0
                      ? _institutionList(institutions)
                      : _joinList(joins),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _institutionList(List<Institution> items) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.account_balance_rounded,
            title: 'لا توجد جهات مطابقة',
            description: 'أضف جهة جديدة أو عدّل البحث.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (context, index) => _InstitutionTile(
        institution: items[index],
        onTap: () => _openInstitution(items[index]),
      ),
    );
  }

  Widget _joinList(List<PartnerRequest> items) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.how_to_reg_rounded,
            title: 'لا توجد طلبات انضمام',
            description: 'طلبات الجهات الجديدة ستظهر هنا للمراجعة والاعتماد.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (context, index) => _JoinTile(
        request: items[index],
        onTap: () => _openJoin(items[index]),
      ),
    );
  }

  void _openInstitution(Institution institution) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kAdminSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Avatar(name: institution.name, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          institution.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${institution.roleName} · ${institution.account}',
                          style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: institution.active ? 'نشط' : institution.status,
                    color: institution.active ? kAdminAccent : kAdminWarn,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _row('اسم المستخدم', institution.username),
              _row('المدينة', institution.city),
              _row('المسؤول', institution.contact),
              _row('الهاتف', institution.phone),
              _row('العنوان', institution.address),
              _row('الخدمات', '${institution.services}'),
              _row('إحالات نشطة', '${institution.activeRefs}'),
              _row('آخر دخول', institution.lastLoginAt.isEmpty ? 'لم يدخل بعد' : formatDateTime(institution.lastLoginAt)),
            ],
          ),
        ),
      ),
    );
  }

  void _openJoin(PartnerRequest request) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kAdminSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _JoinSheet(
        request: request,
        controller: widget.controller,
        onDone: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Widget _row(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: kAdminMuted)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12.5, height: 1.5)),
          ),
        ],
      ),
    );
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kAdminAccent.withValues(alpha: 0.14) : kAdminSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? kAdminAccent.withValues(alpha: 0.5) : kAdminLine),
        ),
        child: Text(
          '$label  $count',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? kAdminAccent : kAdminMuted,
          ),
        ),
      ),
    );
  }
}

class _InstitutionTile extends StatelessWidget {
  const _InstitutionTile({required this.institution, required this.onTap});

  final Institution institution;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Row(
        children: [
          Avatar(
            name: institution.name,
            size: 42,
            color: institution.role == 'hospital' ? kAdminInfo : kAdminAccent,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        institution.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusChip(
                      label: institution.active ? 'نشط' : institution.status,
                      color: institution.active ? kAdminAccent : kAdminWarn,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${institution.roleName}'
                  '${institution.city.isEmpty ? '' : ' · ${institution.city}'}'
                  ' · ${institution.services} خدمة',
                  style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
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
}

class _JoinTile extends StatelessWidget {
  const _JoinTile({required this.request, required this.onTap});

  final PartnerRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (request.status) {
      'new' => kAdminWarn,
      'approved' => kAdminAccent,
      'rejected' => kAdminDanger,
      _ => kAdminMuted,
    };
    final label = switch (request.status) {
      'new' => 'بانتظار المراجعة',
      'approved' => 'معتمد',
      'rejected' => 'مرفوض',
      _ => request.status,
    };
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Row(
        children: [
          Avatar(name: request.org.isEmpty ? request.name : request.org, size: 42),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        request.org.isEmpty ? request.name : request.org,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusChip(label: label, color: color),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${request.kindLabel} · ${request.city.isEmpty ? 'دون مدينة' : request.city}'
                  ' · ${request.docs.length} مستند',
                  style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: kAdminMuted, size: 20),
        ],
      ),
    );
  }
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet({required this.request, required this.controller, required this.onDone});

  final PartnerRequest request;
  final AdminController controller;
  final VoidCallback onDone;

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final missing = request.missingDocs;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: kAdminLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Avatar(name: request.org.isEmpty ? request.name : request.org, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.org.isEmpty ? request.name : request.org,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${request.kindLabel} · ${request.name}',
                        style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _row('الهاتف', request.phone),
            _row('البريد', request.email),
            _row('المدينة', request.city),
            _row('اسم المستخدم', request.username),
            _row('التحقق من البريد', request.emailVerified ? 'تم' : 'لم يتم'),
            if (request.note.isNotEmpty) _row('ملاحظة الطلب', request.note),
            const SizedBox(height: 6),
            const Text(
              'المستندات',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (request.docs.isEmpty)
              const Text(
                'لم يرفع أي مستند بعد.',
                style: TextStyle(fontSize: 11.5, color: kAdminMuted),
              )
            else
              ...request.docs.map(
                (doc) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined, size: 17, color: kAdminInfo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${doc.label}: ${doc.name}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                      Text(
                        '${(doc.size / 1024).round()} KB',
                        style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                      ),
                    ],
                  ),
                ),
              ),
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'مستندات ناقصة: ${missing.join('، ')}',
                style: const TextStyle(fontSize: 10.5, color: kAdminWarn, height: 1.6),
              ),
            ],
            if (request.pending) ...[
              const SizedBox(height: 18),
              if (missing.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text(
                    'لا يمكن الاعتماد قبل اكتمال المستندات المطلوبة. يمكن الرفض مع سبب.',
                    style: TextStyle(fontSize: 11, color: kAdminWarn, height: 1.6),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _act('reject'),
                      icon: const Icon(Icons.close_rounded, size: 18, color: kAdminDanger),
                      label: const Text('رفض', style: TextStyle(color: kAdminDanger)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: (_busy || missing.isNotEmpty) ? null : () => _act('approve'),
                      icon: const Icon(Icons.verified_rounded, size: 18),
                      label: const Text('اعتماد'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _act('handled'),
                icon: const Icon(Icons.mark_email_read_outlined, size: 17, color: kAdminInfo),
                label: const Text(
                  'تحديد كمُعالج دون اعتماد',
                  style: TextStyle(color: kAdminInfo, fontSize: 11.5),
                ),
              ),
            ] else if (request.reviewNote.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'ملاحظة المراجعة: ${request.reviewNote}',
                style: const TextStyle(fontSize: 11.5, color: kAdminMuted, height: 1.6),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _act(String action) async {
    final note = TextEditingController();
    final label = action == 'approve' ? 'اعتماد الجهة' : (action == 'reject' ? 'رفض الطلب' : 'تحديد كمُعالج');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: Text(label, style: const TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'سيُبلَّغ مقدّم الطلب بنتيجة المراجعة.',
              style: TextStyle(fontSize: 12, color: kAdminMuted, height: 1.6),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظة المراجعة (اختيارية للاعتماد)',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.controller.partnerAction(widget.request.id, action, note: note.text.trim());
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      widget.onDone();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم حفظ نتيجة المراجعة.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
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
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12.5, height: 1.5)),
          ),
        ],
      ),
    );
  }
}
