import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('سجل العمليات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'آخر 80 حدثًا إداريًا على المنصة',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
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
          final entries = overview.audit.where((a) {
            if (query.isEmpty) return true;
            return [a.actor, a.role, a.action, a.entity, a.details, a.ip]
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
                    hintText: 'ابحث بالفاعل أو العملية أو التفاصيل…',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: kAdminAccent,
                  backgroundColor: kAdminSurface,
                  onRefresh: () => widget.controller.refreshOverview(silent: true),
                  child: entries.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            EmptyState(
                              icon: Icons.history_rounded,
                              title: 'لا توجد عمليات مطابقة',
                              description: 'جرّب بحثًا آخر أو حدّث السجل.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: entries.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) => _AuditTile(entry: entries[index]),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.entry});

  final AuditEntry entry;

  static const _labels = {
    'login_ok': 'دخول ناجح',
    'login_fail': 'محاولة دخول فاشلة',
    'logout': 'خروج',
    'status_change': 'تغيير حالة طلب',
    'user_create': 'إنشاء مستخدم',
    'user_status': 'تغيير حالة مستخدم',
    'partner_approve': 'اعتماد شريك',
    'partner_reject': 'رفض شريك',
    'donation_create': 'تسجيل تبرع',
    'donation_cancel': 'إلغاء تبرع',
    'doc_review': 'مراجعة مستند',
    'password_change': 'تغيير كلمة مرور',
    'report_export': 'تصدير تقرير',
    'profile_update': 'تحديث ملف',
    'service_create': 'إضافة خدمة',
    'service_update': 'تعديل خدمة',
    'service_delete': 'حذف خدمة',
  };

  Color get _tone {
    if (entry.action.contains('fail') || entry.action.contains('reject')) return kAdminDanger;
    if (entry.action.contains('create') || entry.action.contains('approve')) return kAdminAccent;
    if (entry.action.contains('cancel') || entry.action.contains('void')) return kAdminWarn;
    return kAdminInfo;
  }

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: _tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _labels[entry.action] ?? entry.action,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                formatTimeAgo(entry.time),
                style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.details.isEmpty ? '—' : entry.details,
            style: const TextStyle(fontSize: 11.5, color: kAdminText, height: 1.6),
          ),
          const SizedBox(height: 6),
          Text(
            '${entry.actor.isEmpty ? 'غير معروف' : entry.actor}'
            '${entry.role.isEmpty ? '' : ' · ${entry.role}'}'
            '${entry.entity.isEmpty ? '' : ' · ${entry.entity} ${entry.entityId}'}',
            style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
          ),
        ],
      ),
    );
  }
}
