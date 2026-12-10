import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DonationsScreen extends StatefulWidget {
  const DonationsScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<DonationsScreen> createState() => _DonationsScreenState();
}

class _DonationsScreenState extends State<DonationsScreen> {
  int _tab = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المتبرعون والتبرعات',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'التبرعات النقدية والإيصالات واحتياجات الدعم',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تسجيل تبرع',
            onPressed: () => _addDonation(context),
            icon: const Icon(Icons.add_card_rounded, size: 21),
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
          final donors = overview.donors.where((d) {
            if (query.isEmpty) return true;
            return [d.name, d.organization, d.phone, d.email, d.city, d.interest]
                .join(' ')
                .toLowerCase()
                .contains(query);
          }).toList();
          final donations = overview.donations.where((d) {
            if (query.isEmpty) return true;
            return [d.donorName, d.reference, d.needTitle, d.notes]
                .join(' ')
                .toLowerCase()
                .contains(query);
          }).toList();
          final needs = overview.needs.where((n) {
            if (query.isEmpty) return true;
            return '${n.title} ${n.description} ${n.category}'
                .toLowerCase()
                .contains(query);
          }).toList();
          final stats = overview.donationStats;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'إجمالي التبرعات',
                        value: stats.total.isEmpty ? moneyLabel(stats.totalMinor) : stats.total,
                        tone: kAdminAccent,
                        icon: Icons.savings_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'عدد التبرعات',
                        value: '${stats.donationCount}',
                        tone: kAdminInfo,
                        icon: Icons.receipt_long_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'الإيصالات',
                        value: '${stats.receiptCount}',
                        tone: kAdminWarn,
                        icon: Icons.verified_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث بالمتبرع أو المرجع أو الاحتياج…',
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
                    _tabChip('التبرعات', 0, donations.length),
                    _tabChip('المتبرعون', 1, donors.length),
                    _tabChip('احتياجات الدعم', 2, needs.length),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  color: kAdminAccent,
                  backgroundColor: kAdminSurface,
                  onRefresh: () => widget.controller.refreshOverview(silent: true),
                  child: switch (_tab) {
                    0 => _donationList(donations),
                    1 => _donorList(donors),
                    _ => _needList(needs),
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tabChip(String label, int value, int count) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        selected: _tab == value,
        label: Text('$label  $count'),
        onSelected: (_) => setState(() => _tab = value),
      ),
    );
  }

  Widget _donationList(List<Donation> items) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.volunteer_activism_rounded,
            title: 'لا توجد تبرعات بعد',
            description: 'سجّل تبرعًا نقديًا بعد استلامه مع مرجع المستند.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (context, index) =>
          _DonationTile(donation: items[index], controller: widget.controller),
    );
  }

  Widget _donorList(List<DonorProfile> items) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.person_outline_rounded,
            title: 'لا يوجد متبرعون مسجلون',
            description: 'تُسجَّل حسابات المتبرعين من قسم المستخدمين أو طلبات الانضمام.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final donor = items[index];
        return AdminCard(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Avatar(name: donor.name, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      donor.name,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${donor.type}'
                      '${donor.organization.isEmpty ? '' : ' · ${donor.organization}'}'
                      '${donor.city.isEmpty ? '' : ' · ${donor.city}'}',
                      style: const TextStyle(fontSize: 10, color: kAdminMuted),
                    ),
                    Text(
                      '${donor.donationCount} تبرع · ${donor.total.isEmpty ? moneyLabel(donor.totalMinor) : donor.total}'
                      ' · اهتمام: ${donor.interest}',
                      style: const TextStyle(fontSize: 10, color: kAdminMuted),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: donor.status == 'active' ? 'نشط' : donor.status,
                color: donor.status == 'active' ? kAdminAccent : kAdminWarn,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _needList(List<PublicNeed> items) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.campaign_outlined,
            title: 'لا توجد احتياجات منشورة',
            description: 'انشر احتياجًا من طلب دعم ليظهر للمتبرعين في البوابة.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final need = items[index];
        return AdminCard(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(13),
          onTap: () => _editNeed(context, need),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      need.title.isEmpty ? 'دون عنوان' : need.title,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                  StatusChip(
                    label: need.published ? 'منشور' : 'غير منشور',
                    color: need.published ? kAdminAccent : kAdminWarn,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${need.category}'
                '${need.priority.isEmpty ? '' : ' · ${need.priority}'}'
                ' · ${need.donorCount} متبرع',
                style: const TextStyle(fontSize: 10, color: kAdminMuted),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (need.percent / 100).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: kAdminSurface2,
                  valueColor: const AlwaysStoppedAnimation(kAdminAccent),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${moneyLabel(need.raisedMinor)} من ${moneyLabel(need.targetMinor)} · ${need.percent}%',
                style: const TextStyle(fontSize: 10, color: kAdminMuted),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addDonation(BuildContext context) async {
    final overview = widget.controller.overview;
    if (overview == null) return;
    final donors = overview.donors.where((d) => d.status == 'active').toList();
    final needs = overview.needs.where((n) => n.status != 'cancelled').toList();
    final name = TextEditingController();
    final phone = TextEditingController();
    final amount = TextEditingController();
    final document = TextEditingController();
    final notes = TextEditingController();
    final today = DateTime.now();
    final date = TextEditingController(
      text:
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}',
    );
    int? donorId;
    String needId = '';
    var busy = false;
    String? error;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: kAdminSurface,
          title: const Text('تسجيل تبرع نقدي', style: TextStyle(fontSize: 16)),
          content: SizedBox(
            width: 370,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<int?>(
                    initialValue: donorId,
                    isExpanded: true,
                    dropdownColor: kAdminSurface,
                    decoration: const InputDecoration(
                      labelText: 'حساب متبرع (اختياري)',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('متبرع غير مسجّل')),
                      ...donors.map(
                        (d) => DropdownMenuItem<int?>(
                          value: d.id,
                          child: Text(d.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setDialogState(() {
                              donorId = v;
                              final selected = donors.where((d) => d.id == v);
                              if (selected.isNotEmpty) {
                                name.text = selected.first.name;
                                phone.text = selected.first.phone;
                              }
                            }),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'اسم المتبرع', isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'الهاتف (اختياري)', isDense: true),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: needId,
                    isExpanded: true,
                    dropdownColor: kAdminSurface,
                    decoration: const InputDecoration(
                      labelText: 'الاحتياج (اختياري)',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('دون ربط باحتياج')),
                      ...needs.map(
                        (n) => DropdownMenuItem(
                          value: n.requestId,
                          child: Text(
                            '#${n.requestId} · ${n.title}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: busy ? null : (v) => setDialogState(() => needId = v ?? ''),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'المبلغ (د.ل)',
                      hintText: '150.000',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: date,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'تاريخ التبرع',
                      hintText: 'YYYY-MM-DD',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: document,
                    decoration: const InputDecoration(
                      labelText: 'مرجع مستند الاستلام (مطلوب)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notes,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'ملاحظات', isDense: true),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!, style: const TextStyle(color: kAdminDanger, fontSize: 11.5)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setDialogState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await widget.controller.registerDonation(
                          donorUserId: donorId,
                          donorName: name.text.trim(),
                          donorPhone: phone.text.trim(),
                          requestId: needId,
                          amount: amount.text.trim(),
                          donatedAt: date.text.trim(),
                          supportingDocument: document.text.trim(),
                          notes: notes.text.trim(),
                        );
                        if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            busy = false;
                            error = '$e';
                          });
                        }
                      }
                    },
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('تسجيل'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم تسجيل التبرع وترحيله ماليًا.')));
    }
  }

  Future<void> _editNeed(BuildContext context, PublicNeed need) async {
    final title = TextEditingController(text: need.title);
    final description = TextEditingController(text: need.description);
    final target = TextEditingController(
      text: (need.targetMinor / 1000).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), ''),
    );
    var published = need.published;
    var busy = false;
    String? error;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: kAdminSurface,
          title: Text('تعديل الاحتياج #${need.requestId}', style: const TextStyle(fontSize: 16)),
          content: SizedBox(
            width: 370,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'العنوان', isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: description,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'الوصف العام', isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: target,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'الهدف (د.ل)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: busy ? null : () => setDialogState(() => published = !published),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            published
                                ? Icons.toggle_on_rounded
                                : Icons.toggle_off_rounded,
                            color: published ? kAdminAccent : kAdminMuted,
                            size: 30,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            published ? 'منشور للمتبرعين' : 'غير منشور',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!, style: const TextStyle(color: kAdminDanger, fontSize: 11.5)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setDialogState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await widget.controller.updateNeed(
                          requestId: need.requestId,
                          title: title.text.trim(),
                          description: description.text.trim(),
                          target: target.text.trim(),
                          published: published,
                        );
                        if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            busy = false;
                            error = '$e';
                          });
                        }
                      }
                    },
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم تحديث الاحتياج.')));
    }
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.tone,
    required this.icon,
  });

  final String label;
  final String value;
  final Color tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: kAdminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kAdminLine.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone, size: 18),
          const SizedBox(height: 7),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: tone),
          ),
          Text(label, style: const TextStyle(fontSize: 9, color: kAdminMuted)),
        ],
      ),
    );
  }
}

class _DonationTile extends StatelessWidget {
  const _DonationTile({required this.donation, required this.controller});

  final Donation donation;
  final AdminController controller;

  @override
  Widget build(BuildContext context) {
    final color = switch (donation.status) {
      'confirmed' => kAdminAccent,
      'cancelled' => kAdminDanger,
      _ => kAdminWarn,
    };
    final receipt = donation.receipt;
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      onTap: () => _open(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  donation.donorName,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                donation.amount.isEmpty ? moneyLabel(donation.amountMinor) : donation.amount,
                style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: kAdminAccent),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${donation.reference} · ${donation.statusLabel}'
            '${donation.needTitle.isEmpty ? '' : ' · ${donation.needTitle}'}',
            style: const TextStyle(fontSize: 10, color: kAdminMuted),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Text(
                formatDateTime(donation.donatedAt),
                style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
              ),
              const Spacer(),
              if (receipt != null)
                StatusChip(
                  label: receipt.voided ? 'إيصال مبطل' : 'إيصال ${receipt.number}',
                  color: receipt.voided ? kAdminDanger : kAdminInfo,
                )
              else
                StatusChip(label: donation.statusLabel, color: color),
            ],
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kAdminSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _DonationSheet(donation: donation, controller: controller),
    );
  }
}

class _DonationSheet extends StatefulWidget {
  const _DonationSheet({required this.donation, required this.controller});

  final Donation donation;
  final AdminController controller;

  @override
  State<_DonationSheet> createState() => _DonationSheetState();
}

class _DonationSheetState extends State<_DonationSheet> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.donation;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Avatar(name: 'تبرع', size: 44),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.donorName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(d.reference,
                          style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                    ],
                  ),
                ),
                Text(
                  d.amount.isEmpty ? moneyLabel(d.amountMinor) : d.amount,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: kAdminAccent),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _row('الحالة', d.statusLabel),
            _row('طريقة الدفع', d.method == 'cash' ? 'نقدي' : 'إلكتروني'),
            _row('التاريخ', formatDateTime(d.donatedAt)),
            _row('هاتف المتبرع', d.donorPhone),
            _row('الاحتياج', d.needTitle.isEmpty ? 'دون ربط' : '#${d.requestId} · ${d.needTitle}'),
            _row('مستند الاستلام', d.supportingDocument),
            _row('ملاحظات', d.notes),
            if (d.receipt != null) ...[
              const SizedBox(height: 6),
              Text(
                'الإيصال: ${d.receipt!.number}'
                ' · ${d.receipt!.voided ? 'مبطل' : 'ساري'}'
                ' · ${formatDateTime(d.receipt!.issuedAt)}',
                style: const TextStyle(fontSize: 11, color: kAdminInfo),
              ),
            ],
            const SizedBox(height: 16),
            if (d.confirmed) ...[
              if (d.receipt == null)
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _receipt('issue'),
                  icon: const Icon(Icons.receipt_long_rounded, size: 17, color: kAdminInfo),
                  label: const Text('إصدار إيصال',
                      style: TextStyle(color: kAdminInfo, fontSize: 11.5)),
                )
              else if (!d.receipt!.voided)
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _receipt('void'),
                  icon: const Icon(Icons.receipt_long_outlined, size: 17, color: kAdminWarn),
                  label: const Text('إبطال الإيصال',
                      style: TextStyle(color: kAdminWarn, fontSize: 11.5)),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _cancel,
                icon: const Icon(Icons.cancel_outlined, size: 17, color: kAdminDanger),
                label: const Text('إلغاء التبرع وعكس القيد',
                    style: TextStyle(color: kAdminDanger, fontSize: 11.5)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: kAdminMuted)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12.5, height: 1.5))),
        ],
      ),
    );
  }

  Future<void> _receipt(String action) async {
    final reason = TextEditingController();
    if (action == 'void') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: kAdminSurface,
          title: const Text('إبطال الإيصال', style: TextStyle(fontSize: 16)),
          content: TextField(
            controller: reason,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'سبب الإبطال', isDense: true),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('إبطال'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    setState(() => _busy = true);
    try {
      if (action == 'issue') {
        await widget.controller.issueReceipt(widget.donation.id);
      } else {
        await widget.controller.voidReceipt(widget.donation.id, reason.text.trim());
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _cancel() async {
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: const Text('إلغاء التبرع', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'سيُعكس القيد المالي ويُبطَل الإيصال إن وُجد.',
              style: TextStyle(fontSize: 12, color: kAdminMuted, height: 1.6),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reason,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'سبب الإلغاء', isDense: true),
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
            child: const Text('إلغاء التبرع'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await widget.controller.cancelDonation(widget.donation.id, reason.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}
