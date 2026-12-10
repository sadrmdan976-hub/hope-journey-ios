import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.controller,
    required this.onOpenTab,
    required this.onOpenNotifications,
  });

  final AdminController controller;
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final overview = controller.overview;
        if (overview == null) {
          if (controller.overviewLoading) return const LoadingList();
          return ErrorState(
            message: controller.overviewError ?? 'لا توجد بيانات بعد.',
            onRetry: controller.refreshOverview,
          );
        }
        final requests = overview.requests;
        final open = requests.where((r) => r.isOpen).toList();
        final recent = open.take(5).toList();
        return RefreshIndicator(
          color: kAdminAccent,
          backgroundColor: kAdminSurface,
          onRefresh: () => controller.refreshOverview(silent: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _HeroCard(
                stats: overview.stats,
                unreadNotifications: controller.unreadNotifications,
                onNotifications: onOpenNotifications,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'طلبات قيد المراجعة',
                      value: '${overview.stats.pending}',
                      icon: Icons.pending_actions_rounded,
                      color: kAdminWarn,
                      onTap: () => onOpenTab(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'حالات عاجلة',
                      value: '${overview.stats.urgent}',
                      icon: Icons.priority_high_rounded,
                      color: kAdminDanger,
                      onTap: () => onOpenTab(1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'مواعيد اليوم',
                      value: '${overview.stats.today}',
                      icon: Icons.event_available_rounded,
                      color: kAdminInfo,
                      onTap: () => onOpenTab(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'رسائل غير مقروءة',
                      value: '${controller.unreadChats}',
                      icon: Icons.mark_chat_unread_rounded,
                      color: kAdminAccent,
                      onTap: () => onOpenTab(3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SectionTitle(
                title: 'أحدث الطلبات المفتوحة',
                subtitle: open.isEmpty ? 'لا توجد طلبات مفتوحة حاليًا' : '${open.length} طلبًا يحتاج متابعة',
                trailing: TextButton(
                  onPressed: () => onOpenTab(1),
                  child: const Text('الكل'),
                ),
              ),
              if (recent.isEmpty)
                const AdminCard(
                  child: EmptyState(
                    icon: Icons.task_alt_rounded,
                    title: 'كل الطلبات مغلقة',
                    description: 'ستظهر الطلبات الجديدة هنا فور وصولها.',
                  ),
                )
              else
                ...recent.map(
                  (request) => _RecentRequestTile(
                    request: request,
                    onTap: () => onOpenTab(1),
                  ),
                ),
              const SizedBox(height: 16),
              SectionTitle(title: 'اختصارات', subtitle: 'الوصول السريع لأقسام المنظومة'),
              Row(
                children: [
                  _Shortcut(
                    icon: Icons.people_alt_rounded,
                    label: 'المرضى',
                    onTap: () => onOpenTab(2),
                  ),
                  _Shortcut(
                    icon: Icons.folder_copy_rounded,
                    label: 'المستندات',
                    onTap: () => onOpenTab(4),
                  ),
                  _Shortcut(
                    icon: Icons.forum_rounded,
                    label: 'الدردشة',
                    onTap: () => onOpenTab(3),
                  ),
                  _Shortcut(
                    icon: Icons.notifications_rounded,
                    label: 'الإشعارات',
                    onTap: onOpenNotifications,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.stats,
    required this.unreadNotifications,
    required this.onNotifications,
  });

  final AdminStats stats;
  final int unreadNotifications;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF123A46), Color(0xFF0D2337)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF22505A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AdminLogo(size: 40),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الإدارة المركزية',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kAdminText),
                    ),
                    Text(
                      'رحلة أمل — ملخص اليوم',
                      style: TextStyle(fontSize: 11, color: kAdminMuted),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    onPressed: onNotifications,
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  if (unreadNotifications > 0)
                    Positioned(
                      top: 7,
                      left: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: kAdminDanger,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          unreadNotifications > 99 ? '99+' : '$unreadNotifications',
                          style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroValue(label: 'المرضى', value: '${stats.patients}'),
              _divider(),
              _HeroValue(label: 'اليوم', value: '${stats.today}'),
              _divider(),
              _HeroValue(label: 'بانتظار إجراء', value: '${stats.pending}', tone: kAdminWarn),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 34,
    margin: const EdgeInsets.symmetric(horizontal: 14),
    color: const Color(0xFF2A4B5C),
  );
}

class _HeroValue extends StatelessWidget {
  const _HeroValue({required this.label, required this.value, this.tone = kAdminAccent});

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: tone),
          ),
          Text(label, style: const TextStyle(fontSize: 10.5, color: kAdminMuted)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: kAdminMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentRequestTile extends StatelessWidget {
  const _RecentRequestTile({required this.request, required this.onTap});

  final AdminRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = requestStatusColor(request.status);
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Avatar(name: request.patient, size: 40),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        request.patient,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    StatusChip(label: request.statusLabel, color: color),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  request.isAppointment
                      ? '${request.service} · ${request.date}'
                      : '${request.type} · ${request.priority.isEmpty ? "عادي" : request.priority}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: kAdminMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: kAdminSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kAdminLine.withValues(alpha: 0.7)),
            ),
            child: Column(
              children: [
                Icon(icon, color: kAdminAccent, size: 21),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: kAdminMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
