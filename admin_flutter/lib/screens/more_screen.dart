import 'package:material_ui/material_ui.dart';

import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'appointments_screen.dart';
import 'audit_screen.dart';
import 'cases_screen.dart';
import 'donations_screen.dart';
import 'finance_screen.dart';
import 'intelligence_screen.dart';
import 'organizations_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final overview = controller.overview;
        final pendingPartners =
            overview?.partnerRequests.where((r) => r.pending).length ?? 0;
        final items = <_HubItem>[
          _HubItem(
            title: 'المواعيد',
            subtitle: 'حجوزات المرضى ومتابعة تأكيدها',
            icon: Icons.event_available_rounded,
            color: kAdminInfo,
            count: overview?.requests.where((r) => r.isAppointment && r.isOpen).length ?? 0,
            builder: () => AppointmentsScreen(controller: controller),
          ),
          _HubItem(
            title: 'الجهات',
            subtitle: 'الجمعيات والمستشفيات وطلبات الانضمام',
            icon: Icons.account_balance_rounded,
            color: kAdminAccent,
            count: pendingPartners,
            builder: () => OrganizationsScreen(controller: controller),
          ),
          _HubItem(
            title: 'المتبرعون والتبرعات',
            subtitle: 'سجل التبرعات النقدية والإيصالات',
            icon: Icons.volunteer_activism_rounded,
            color: const Color(0xFF8ED1FF),
            count: overview?.donations.where((d) => d.confirmed).length ?? 0,
            builder: () => DonationsScreen(controller: controller),
          ),
          _HubItem(
            title: 'المالية والمحاسبة',
            subtitle: 'الصندوق والحسابات وقيود اليومية',
            icon: Icons.account_balance_wallet_rounded,
            color: const Color(0xFF9BDFC8),
            builder: () => FinanceScreen(controller: controller),
          ),
          _HubItem(
            title: 'Hope Intelligence',
            subtitle: 'تحليلات الطلب والاحتياج والتوزيع',
            icon: Icons.insights_rounded,
            color: const Color(0xFFB9A7FF),
            builder: () => IntelligenceScreen(controller: controller),
          ),
          _HubItem(
            title: 'التقارير',
            subtitle: 'تقرير الطلبات بالفلترة والتجميع',
            icon: Icons.summarize_rounded,
            color: kAdminWarn,
            builder: () => ReportsScreen(controller: controller),
          ),
          _HubItem(
            title: 'المستخدمون',
            subtitle: 'حسابات البوابة والأدوار والصلاحيات',
            icon: Icons.manage_accounts_rounded,
            color: kAdminInfo,
            count: overview?.users.length ?? 0,
            builder: () => UsersScreen(controller: controller),
          ),
          _HubItem(
            title: 'سجل العمليات',
            subtitle: 'آخر الأحداث الإدارية على المنصة',
            icon: Icons.history_rounded,
            color: kAdminMuted,
            builder: () => AuditScreen(controller: controller),
          ),
          _HubItem(
            title: 'ملفات الحالات والمستندات',
            subtitle: 'مراجعة المستندات وتوثيق ملفات المرضى',
            icon: Icons.folder_copy_rounded,
            color: kAdminAccent,
            builder: () => Scaffold(
              appBar: AppBar(title: const Text('المستندات وملفات الحالات')),
              body: CasesScreen(controller: controller),
            ),
          ),
        ];

        return RefreshIndicator(
          color: kAdminAccent,
          backgroundColor: kAdminSurface,
          onRefresh: controller.loadAll,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF143A3C), Color(0xFF10263C)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kAdminLine),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.dashboard_customize_rounded, color: kAdminAccent, size: 30),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الأقسام الإدارية',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'كل ما تديره الإدارة المركزية في مكان واحد — بنفس صلاحيات لوحة الويب.',
                            style: TextStyle(fontSize: 11.5, color: kAdminMuted, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...items.map(
                (item) => AdminCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => item.builder()),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: item.color.withValues(alpha: 0.3)),
                        ),
                        child: Icon(item.icon, color: item.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                            ),
                          ],
                        ),
                      ),
                      if (item.count > 0)
                        StatusChip(label: '${item.count}', color: item.color),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_left_rounded, color: kAdminMuted, size: 22),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                overview == null
                    ? 'تعذّر تحميل ملخص الأقسام.'
                    : 'آخر تحديث من الخادم: ${formatDateTime(overview.serverTime)}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HubItem {
  const _HubItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.builder,
    this.count = 0,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget Function() builder;
  final int count;
}
