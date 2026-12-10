import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CasesScreen extends StatefulWidget {
  const CasesScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<CasesScreen> createState() => _CasesScreenState();
}

class _CasesScreenState extends State<CasesScreen> {
  String _query = '';
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final all = widget.controller.cases;
        final query = _query.trim().toLowerCase();
        final cases = all.where((c) {
          if (_filter == 'pending' && c.reviewStatus != 'pending') return false;
          if (_filter == 'verified' && c.reviewStatus != 'verified') return false;
          if (_filter == 'needs_update' && c.reviewStatus != 'needs_update') return false;
          if (query.isEmpty) return true;
          return [c.patientName, c.patientPhone, c.patientCity, c.caseNumber]
              .join(' ')
              .toLowerCase()
              .contains(query);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'ابحث باسم المريض أو رقم الملف…',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip('الكل', 'all'),
                  _chip('قيد المراجعة', 'pending'),
                  _chip('موثّقة', 'verified'),
                  _chip('تحتاج تحديثًا', 'needs_update'),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: RefreshIndicator(
                color: kAdminAccent,
                backgroundColor: kAdminSurface,
                onRefresh: () {
                  return Future.wait([
                    widget.controller.refreshCases(silent: true),
                    widget.controller.refreshOverview(silent: true),
                  ]);
                },
                child: _body(cases, all.isEmpty),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        selectedColor: kAdminAccent.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          color: selected ? kAdminAccent : kAdminMuted,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
        showCheckmark: false,
        side: BorderSide(color: selected ? kAdminAccent.withValues(alpha: 0.5) : kAdminLine),
      ),
    );
  }

  Widget _body(List<CaseSummary> cases, bool emptyEverything) {
    if (widget.controller.casesLoading && widget.controller.cases.isEmpty) {
      return const LoadingList();
    }
    if (widget.controller.casesError != null && widget.controller.cases.isEmpty) {
      return ErrorState(
        message: widget.controller.casesError!,
        onRetry: () => widget.controller.refreshCases(),
      );
    }
    if (emptyEverything) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.folder_open_rounded,
            title: 'لا توجد ملفات طبية بعد',
            description: 'تُنشأ ملفات الحالات عندما يرفع المرضى مستنداتهم من التطبيق.',
          ),
        ],
      );
    }
    if (cases.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'لا نتائج',
            description: 'جرّب تغيير كلمة البحث أو الفلتر.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: cases.length,
      itemBuilder: (context, index) {
        final item = cases[index];
        return AdminCard(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(13),
          onTap: () => _open(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.patientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  StatusChip(
                    label: caseStatusLabel(item.reviewStatus),
                    color: caseStatusColor(item.reviewStatus),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (item.caseNumber.isNotEmpty) 'ملف ${item.caseNumber}',
                  if (item.patientCity.isNotEmpty) item.patientCity,
                ].join(' · '),
                style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _counter(Icons.description_outlined, '${item.documentCount} مستند'),
                  const SizedBox(width: 14),
                  _counter(Icons.verified_outlined, '${item.verifiedCount} موثّق'),
                  const Spacer(),
                  if (item.sharingConsent)
                    _counter(Icons.share_outlined, 'مشاركة مسموحة'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'آخر تحديث ${formatTimeAgo(item.updatedAt)}',
                style: const TextStyle(fontSize: 10, color: kAdminMuted),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _counter(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: kAdminMuted),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10.5, color: kAdminMuted)),
      ],
    );
  }

  void _open(CaseSummary summary) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kAdminSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CaseSheet(
        controller: widget.controller,
        summary: summary,
      ),
    );
  }
}

class _CaseSheet extends StatefulWidget {
  const _CaseSheet({required this.controller, required this.summary});

  final AdminController controller;
  final CaseSummary summary;

  @override
  State<_CaseSheet> createState() => _CaseSheetState();
}

class _CaseSheetState extends State<_CaseSheet> {
  CaseDetail? _detail;
  bool _loading = true;
  String? _error;
  int? _busyDoc;
  bool _bulkBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final detail = await widget.controller.api.caseDetail(widget.summary.id);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.94,
      minChildSize: 0.4,
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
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
              const SizedBox(height: 18),
              Row(
                children: [
                  Avatar(name: widget.summary.patientName, size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.summary.patientName,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            if (widget.summary.caseNumber.isNotEmpty)
                              'ملف ${widget.summary.caseNumber}',
                            if (widget.summary.patientPhone.isNotEmpty)
                              widget.summary.patientPhone,
                          ].join(' · '),
                          style: const TextStyle(fontSize: 11, color: kAdminMuted),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: caseStatusLabel(widget.summary.reviewStatus),
                    color: caseStatusColor(widget.summary.reviewStatus),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: kAdminAccent, strokeWidth: 2.4),
                  ),
                )
              else if (_error != null)
                ErrorState(
                  message: _error!,
                  onRetry: () {
                    setState(() {
                      _loading = true;
                      _error = null;
                    });
                    _load();
                  },
                )
              else if (_detail != null) ...[
                _medicalSummary(_detail!),
                const SizedBox(height: 16),
                SectionTitle(
                  title: 'المستندات',
                  subtitle: '${_detail!.documents.length} مستند مرفوع',
                ),
                if (_detail!.documents.where((d) => d.status == 'pending').length > 1) ...[
                  OutlinedButton.icon(
                    onPressed: _bulkBusy ? null : _reviewAllPending,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kAdminAccent,
                      minimumSize: const Size.fromHeight(40),
                    ),
                    icon: _bulkBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: kAdminAccent,
                            ),
                          )
                        : const Icon(Icons.done_all_rounded, size: 18),
                    label: Text(
                      'توثيق كل المستندات المعلّقة '
                      '(${_detail!.documents.where((d) => d.status == 'pending').length})',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_detail!.documents.isEmpty)
                  const EmptyState(
                    icon: Icons.folder_off_outlined,
                    title: 'لا مستندات مرفوعة',
                    description: 'لم يرفع المريض أي مستند لهذا الملف بعد.',
                  )
                else
                  ..._detail!.documents.map(_documentTile),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _medicalSummary(CaseDetail detail) {
    final facts = <(String, String)>[
      if (detail.cancerTypeLabel.isNotEmpty) ('نوع الحالة', detail.cancerTypeLabel),
      if (detail.stage.isNotEmpty) ('المرحلة', detail.stage),
      if (detail.treatingCenter.isNotEmpty) ('مركز العلاج', detail.treatingCenter),
      if (detail.physician.isNotEmpty) ('الطبيب المعالج', detail.physician),
      if (detail.diagnosis.isNotEmpty) ('التشخيص', detail.diagnosis),
      if (detail.reviewReason.isNotEmpty) ('ملاحظات المراجعة', detail.reviewReason),
    ];
    if (facts.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kAdminSurface2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kAdminLine.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < facts.length; i++) ...[
            if (i > 0) const Divider(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    facts[i].$1,
                    style: const TextStyle(fontSize: 11, color: kAdminMuted),
                  ),
                ),
                Expanded(
                  child: Text(
                    facts[i].$2,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _documentTile(AdminDocument document) {
    final busy = _busyDoc == document.id;
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _documentIcon(document.category),
                size: 22,
                color: documentStatusColor(document.status),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${documentCategoryLabel(document.category)} · ${_sizeLabel(document.size)}',
                      style: const TextStyle(fontSize: 10, color: kAdminMuted),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: documentStatusLabel(document.status),
                color: documentStatusColor(document.status),
              ),
            ],
          ),
          if (document.reviewReason.isNotEmpty && document.status == 'rejected') ...[
            const SizedBox(height: 8),
            Text(
              'سبب الرفض: ${document.reviewReason}',
              style: const TextStyle(fontSize: 10.5, color: kAdminDanger),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _review(document, 'rejected'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    foregroundColor: kAdminDanger,
                    side: BorderSide(color: kAdminDanger.withValues(alpha: 0.4)),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('رفض', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy ? null : () => _review(document, 'verified'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  icon: busy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF06221D),
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 17),
                  label: const Text('توثيق'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _reviewAllPending() async {
    final pending = _detail?.documents.where((d) => d.status == 'pending').toList() ?? [];
    if (pending.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: const Text('توثيق جماعي', style: TextStyle(fontSize: 16)),
        content: Text(
          'سيتم توثيق ${pending.length} مستندًا معلّقًا دفعة واحدة. '
          'راجع الملفات أولًا لأن التوثيق يغيّر حالة الملف لدى المريض.',
          style: const TextStyle(fontSize: 12.5, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('توثيق الكل'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _bulkBusy = true);
    var done = 0;
    String? failure;
    for (final doc in pending) {
      try {
        await widget.controller.reviewDocument(doc.id, 'verified');
        done++;
      } catch (error) {
        failure = '$error';
        break;
      }
    }
    if (!mounted) return;
    setState(() => _bulkBusy = false);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            failure == null
                ? 'تم توثيق $done مستندًا.'
                : 'تم توثيق $done مستندًا ثم توقّف التنفيذ: $failure',
          ),
        ),
      );
  }

  Future<void> _review(AdminDocument document, String status) async {
    var reason = '';
    if (status == 'rejected') {
      final reasonController = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: kAdminSurface,
          title: const Text('سبب رفض المستند', style: TextStyle(fontSize: 16)),
          content: TextField(
            controller: reasonController,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'اكتب سببًا واضحًا ليظهر للمريض…'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
              child: const Text('رفض'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      reason = reasonController.text.trim();
      if (reason.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('سبب الرفض مطلوب.')));
        return;
      }
    }
    setState(() => _busyDoc = document.id);
    try {
      await widget.controller.reviewDocument(document.id, status, reason: reason);
      if (!mounted) return;
      setState(() => _busyDoc = null);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              status == 'verified' ? 'تم توثيق المستند.' : 'تم رفض المستند وإبلاغ المريض.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyDoc = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  IconData _documentIcon(String category) {
    switch (category) {
      case 'identity':
        return Icons.badge_outlined;
      case 'medical':
        return Icons.medical_information_outlined;
      case 'prescription':
        return Icons.receipt_long_outlined;
      case 'scan':
        return Icons.monitor_heart_outlined;
      case 'referral':
        return Icons.forward_to_inbox_outlined;
      case 'financial':
        return Icons.payments_outlined;
      default:
        return Icons.description_outlined;
    }
  }

  String _sizeLabel(int bytes) {
    if (bytes <= 0) return 'حجم غير معروف';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
