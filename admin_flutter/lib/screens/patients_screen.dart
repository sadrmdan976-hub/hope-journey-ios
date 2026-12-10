import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({
    super.key,
    required this.controller,
    required this.onOpenChat,
  });

  final AdminController controller;
  final ValueChanged<AdminPatient> onOpenChat;

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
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
        final patients = overview.patients.where((p) {
          if (query.isEmpty) return true;
          return [p.name, p.phone, p.city].join(' ').toLowerCase().contains(query);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم المريض أو الهاتف أو المدينة…',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        '${patients.length}',
                        style: const TextStyle(fontSize: 11, color: kAdminMuted),
                      ),
                    ),
                  ),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: kAdminAccent,
                backgroundColor: kAdminSurface,
                onRefresh: () => widget.controller.refreshOverview(silent: true),
                child: patients.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          EmptyState(
                            icon: Icons.people_outline_rounded,
                            title: 'لا يوجد مرضى مطابقون',
                            description: 'ستظهر هنا حسابات المرضى المسجلين في المنظومة.',
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: patients.length,
                        itemBuilder: (context, index) => _PatientTile(
                          patient: patients[index],
                          onTap: () => _openDetail(patients[index]),
                          onChat: () => widget.onOpenChat(patients[index]),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openDetail(AdminPatient patient) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kAdminSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _PatientDetailSheet(
        patient: patient,
        onChat: () {
          Navigator.of(sheetContext).pop();
          widget.onOpenChat(patient);
        },
      ),
    );
  }
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({
    required this.patient,
    required this.onTap,
    required this.onChat,
  });

  final AdminPatient patient;
  final VoidCallback onTap;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          Avatar(name: patient.name, size: 44),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  '${patient.phone}${patient.city.isEmpty ? "" : " · ${patient.city}"}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: kAdminMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${patient.total} طلب',
                style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: onChat,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: kAdminAccent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: kAdminAccent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PatientDetailSheet extends StatelessWidget {
  const _PatientDetailSheet({required this.patient, required this.onChat});

  final AdminPatient patient;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: kAdminLine, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Avatar(name: patient.name, size: 54),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        patient.city.isEmpty ? 'المدينة غير مسجلة' : patient.city,
                        style: const TextStyle(fontSize: 11.5, color: kAdminMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _Fact(label: 'الهاتف', value: patient.phone, ltr: true),
                ),
                Expanded(
                  child: _Fact(label: 'طلباته', value: '${patient.total}'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Fact(
                    label: 'حساب التطبيق',
                    value: patient.hasPassword ? 'مفعّل' : 'غير مكتمل',
                    tone: patient.hasPassword ? kAdminAccent : kAdminWarn,
                  ),
                ),
                Expanded(
                  child: _Fact(label: 'آخر نشاط', value: formatTimeAgo(patient.lastAt)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Fact(label: 'الفئة', value: patient.role.isEmpty ? 'مريض' : patient.role),
                ),
                Expanded(
                  child: _Fact(label: 'تاريخ التسجيل', value: formatDateTime(patient.createdAt)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onChat,
              icon: const Icon(Icons.forum_rounded, size: 18),
              label: const Text('فتح المحادثة'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: patient.phone));
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('تم نسخ رقم الهاتف.')));
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('نسخ رقم الهاتف'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    this.tone = kAdminText,
    this.ltr = false,
  });

  final String label;
  final String value;
  final Color tone;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kAdminSurface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kAdminLine.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: kAdminMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: ltr ? TextDirection.ltr : null,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: tone),
          ),
        ],
      ),
    );
  }
}
