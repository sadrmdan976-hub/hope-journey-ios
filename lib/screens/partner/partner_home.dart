import 'package:material_ui/material_ui.dart';

import '../../models/partner.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'partner_shell.dart';

class PartnerHomeTab extends StatefulWidget {
  final AppState app;
  final VoidCallback onOpenWork;
  const PartnerHomeTab({super.key, required this.app, required this.onOpenWork});

  @override
  State<PartnerHomeTab> createState() => _PartnerHomeTabState();
}

class _PartnerHomeTabState extends State<PartnerHomeTab> {
  Future<void> _refresh() async {
    try {
      await widget.app.loadPartnerOverview();
    } on ApiException catch (e) {
      if (mounted) showPartnerSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showPartnerSnack(context, 'تعذّر تحديث البيانات — تحقق من الاتصال.',
            error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final user = app.partnerUser;
    final profile = app.partnerProfile;
    final donor = user?.isDonor == true;
    final stats = app.partnerStats;
    final needs = app.partnerNeeds;
    final payment = app.partnerMeta['payment'];
    final paymentMessage = payment is Map ? '${payment['message'] ?? ''}' : '';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        color: kBlue,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PageHeader(
              title: 'مرحبًا، ${user?.name ?? ''}',
              subtitle:
                  '${user?.kindLabel ?? ''}${(profile?.organization.isNotEmpty ?? false) ? ' · ${profile!.organization}' : ''}${(user?.city.isNotEmpty ?? false) ? ' · ${user!.city}' : ''}',
              trailing: StatusPill(
                label: 'شريك',
                color: kGold,
              ),
            ),
            if ((profile?.percent ?? 0) < 100)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: HopeCard(
                  border: kGold.withValues(alpha: 0.4),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: kGold, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'ملفك مكتمل بنسبة ${profile?.percent ?? 0}% — أكمل البيانات من تبويب «الملف» ليظهر نشاطك بشكل أفضل.',
                          style: mutedStyle(size: 12, color: kText),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: donor ? _donorStats(stats) : _providerStats(stats, app),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('احتياجات منشورة',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: kText)),
                  ),
                  TextButton(
                    onPressed: widget.onOpenWork,
                    child: Text(donor ? 'تبرعاتي' : 'الإحالات',
                        style: const TextStyle(color: kBlue, fontSize: 12)),
                  ),
                ],
              ),
            ),
            if (needs.isEmpty)
              const EmptyState(
                icon: Icons.volunteer_activism_outlined,
                title: 'لا توجد احتياجات منشورة حاليًا',
                message: 'تعرض الإدارة الاحتياجات المعتمدة هنا عند نشرها.',
              )
            else
              for (final need in needs)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: _NeedCard(need: need),
                ),
            if (donor && paymentMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: HopeCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.payments_outlined, color: kMuted2, size: 19),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(paymentMessage,
                            style: mutedStyle(size: 12, color: kMuted)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _providerStats(Map<String, dynamic> stats, AppState app) {
    final newRefs = partnerInt(stats['new']);
    final accepted = partnerInt(stats['accepted']);
    final done = partnerInt(stats['done']);
    final services = partnerInt(stats['services'], app.partnerServices.length);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: PartnerStatCard(
                label: 'إحالات جديدة',
                value: '$newRefs',
                icon: Icons.mark_email_unread_outlined,
                color: newRefs > 0 ? kGold : kMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PartnerStatCard(
                label: 'قيد التنفيذ',
                value: '$accepted',
                icon: Icons.pending_actions_rounded,
                color: kBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PartnerStatCard(
                label: 'منجزة',
                value: '$done',
                icon: Icons.task_alt_rounded,
                color: const Color(0xFF69D39A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        PartnerStatCard(
          label: 'خدماتك المعروضة',
          value: '$services',
          icon: Icons.medical_services_outlined,
        ),
      ],
    );
  }

  Widget _donorStats(Map<String, dynamic> stats) {
    final total = '${stats['total'] ?? '—'}';
    final count = partnerInt(stats['donationCount']);
    final needs = partnerInt(stats['needCount']);
    final receipts = partnerInt(stats['receiptCount']);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: PartnerStatCard(
                label: 'إجمالي التبرعات',
                value: total,
                icon: Icons.volunteer_activism_rounded,
                color: const Color(0xFF69D39A),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PartnerStatCard(
                label: 'عدد التبرعات',
                value: '$count',
                icon: Icons.receipt_long_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PartnerStatCard(
                label: 'احتياجات دعمتها',
                value: '$needs',
                icon: Icons.favorite_border_rounded,
                color: kGold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PartnerStatCard(
                label: 'إيصالات صادرة',
                value: '$receipts',
                icon: Icons.confirmation_number_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NeedCard extends StatelessWidget {
  const _NeedCard({required this.need});

  final PartnerNeed need;

  @override
  Widget build(BuildContext context) {
    final percent = need.percent.clamp(0, 100);
    return HopeCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  need.title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: kText),
                ),
              ),
              if (need.priority.isNotEmpty)
                StatusPill(
                  label: need.priority,
                  color: need.priority == 'عاجل' ? kDanger : kGold,
                ),
            ],
          ),
          if (need.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              need.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: mutedStyle(size: 12, color: kMuted),
            ),
          ],
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 6,
              backgroundColor: kBgSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF69D39A)),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('${need.raised} / ${need.target}',
                  style: mutedStyle(size: 11, color: kMuted2)),
              const Spacer(),
              Text('$percent%',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF69D39A))),
              if (need.donorCount > 0) ...[
                const SizedBox(width: 10),
                Text('${need.donorCount} متبرع',
                    style: mutedStyle(size: 11, color: kMuted2)),
              ],
            ],
          ),
          if (need.category.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                StatusPill(label: need.category, color: kBlue),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
