import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../api/report_models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class IntelligenceScreen extends StatefulWidget {
  const IntelligenceScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<IntelligenceScreen> createState() => _IntelligenceScreenState();
}

class _IntelligenceScreenState extends State<IntelligenceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.refreshIntelligence();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hope Intelligence', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'تحليلات الطلب والاحتياج والتغطية',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'الفترة',
            color: kAdminSurface,
            onSelected: (months) => widget.controller.refreshIntelligence(months: months),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 3, child: Text('آخر 3 أشهر')),
              PopupMenuItem(value: 6, child: Text('آخر 6 أشهر')),
              PopupMenuItem(value: 12, child: Text('آخر 12 شهرًا')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Text('${widget.controller.intelligenceMonths} أشهر',
                      style: const TextStyle(fontSize: 11.5, color: kAdminAccent)),
                  const Icon(Icons.arrow_drop_down_rounded, color: kAdminAccent, size: 20),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'تحديث',
            onPressed: () => widget.controller.refreshIntelligence(),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final data = widget.controller.intelligence;
          if (data == null) {
            if (widget.controller.intelligenceLoading) return const LoadingList();
            return ErrorState(
              message: widget.controller.intelligenceError ?? 'لا توجد تحليلات.',
              onRetry: widget.controller.refreshIntelligence,
            );
          }
          return RefreshIndicator(
            color: kAdminAccent,
            backgroundColor: kAdminSurface,
            onRefresh: widget.controller.refreshIntelligence,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                if (data.insights.isNotEmpty) ...[
                  AdminCard(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.auto_awesome_rounded, color: Color(0xFFB9A7FF), size: 19),
                            SizedBox(width: 8),
                            Text('قراءة سريعة',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...data.insights.map(
                          (text) => Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ',
                                    style: TextStyle(color: Color(0xFFB9A7FF), fontSize: 13)),
                                Expanded(
                                  child: Text(text,
                                      style: const TextStyle(fontSize: 11.5, height: 1.6)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _totals(data.totals),
                const SizedBox(height: 12),
                _needs(data),
                if (data.unmet.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _unmet(data),
                ],
                if (data.regions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _regions(data),
                ],
                if (data.providers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _providers(data),
                ],
                if (data.cancerTypes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _cancer(data),
                ],
                if (data.trend.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _trend(data),
                ],
                const SizedBox(height: 10),
                Text(
                  'مولّد في ${formatDateTime(data.generatedAt)} · '
                  '${data.doneCount} طلب منجز بمتوسط ${data.avgHours} ساعة',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _totals(IntelTotals t) {
    final items = [
      ('المرضى', t.patients, kAdminAccent),
      ('الطلبات', t.requests, kAdminInfo),
      ('مفتوحة', t.open, kAdminWarn),
      ('منجزة', t.done, kAdminAccent),
      ('عاجلة مفتوحة', t.urgentOpen, kAdminDanger),
      ('جهات نشطة', t.partners, const Color(0xFFB9A7FF)),
    ];
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('المؤشرات العامة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items
                .map(
                  (item) => Container(
                    width: (MediaQuery.sizeOf(context).width - 64) / 3,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    decoration: BoxDecoration(
                      color: item.$3.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: item.$3.withValues(alpha: 0.22)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.$2}',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800, color: item.$3),
                        ),
                        Text(item.$1, style: const TextStyle(fontSize: 9, color: kAdminMuted)),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          Text(
            '${t.support} طلب دعم · ${t.appointments} حجز موعد · ${t.unmet} بلا جهة · '
            '${t.aidsPaid} مساعدة (${moneyLabel(t.aidsAmount)})',
            style: const TextStyle(fontSize: 10, color: kAdminMuted, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _needs(IntelligencePayload data) {
    if (data.needs.isEmpty) return const SizedBox.shrink();
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'أنواع الاحتياج', subtitle: 'توزيع طلبات الدعم'),
          ...data.needs.take(8).map(
                (n) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(n.type,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ),
                          Text('${n.count} · ${n.share}%',
                              style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (n.share / 100).clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: kAdminSurface2,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Color(0xFFB9A7FF)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _unmet(IntelligencePayload data) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: 'طلبات بلا جهة',
            subtitle: 'بحاجة إلى توجيه أو توسيع الشراكات',
            trailing: StatusChip(label: '${data.totals.unmet}', color: kAdminWarn),
          ),
          ...data.unmet.take(8).map(
                (u) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      const Icon(Icons.hourglass_empty_rounded, size: 14, color: kAdminWarn),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${u.type}${u.city.isEmpty ? '' : ' · ${u.city}'}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                      Text(
                        '${u.days} يوم',
                        style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _regions(IntelligencePayload data) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'التوزيع الجغرافي', subtitle: 'الطلبات والمرضى والجهات'),
          ...data.regions.take(10).map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(r.city,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('${r.requests} طلب',
                            style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('${r.patients} مريض',
                            style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          r.providers == 0 ? 'بلا جهة' : '${r.providers} جهة',
                          style: TextStyle(
                            fontSize: 10,
                            color: r.providers == 0 ? kAdminWarn : kAdminAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _providers(IntelligencePayload data) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'أداء الجهات', subtitle: 'الإحالات والإغلاق'),
          ...data.providers.take(10).map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      Avatar(name: p.name, size: 32, color: kAdminInfo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: const TextStyle(
                                    fontSize: 11.5, fontWeight: FontWeight.w700)),
                            Text(
                              '${p.city.isEmpty ? 'دون مدينة' : p.city} · '
                              '${p.referrals} إحالة · ${p.done} منجزة · ${p.active} نشطة',
                              style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        p.avgHours == 0 ? '—' : '${p.avgHours}س',
                        style: const TextStyle(fontSize: 9.5, color: kAdminInfo),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _cancer(IntelligencePayload data) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: 'أنواع الحالات',
            subtitle: '${data.casesTracked} ملف حالة مسجل',
          ),
          ...data.cancerTypes.take(6).map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(c.label, style: const TextStyle(fontSize: 11.5)),
                      ),
                      Text('${c.count} · ${c.share}%',
                          style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _trend(IntelligencePayload data) {
    final maxValue = data.trend.fold<int>(
      1,
      (max, t) => (t.created > t.done ? t.created : t.done) > max
          ? (t.created > t.done ? t.created : t.done)
          : max,
    );
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'الاتجاه الشهري', subtitle: 'الطلبات المنشأة والمنجزة'),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.trend.map((t) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 70 * (t.created / maxValue),
                              decoration: const BoxDecoration(
                                color: Color(0xFFB9A7FF),
                                borderRadius:
                                    BorderRadius.vertical(top: Radius.circular(3)),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Container(
                              width: 8,
                              height: 70 * (t.done / maxValue),
                              decoration: const BoxDecoration(
                                color: kAdminAccent,
                                borderRadius:
                                    BorderRadius.vertical(top: Radius.circular(3)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(t.label,
                            style: const TextStyle(fontSize: 8, color: kAdminMuted)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
