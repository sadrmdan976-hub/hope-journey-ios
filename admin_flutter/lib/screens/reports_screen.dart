import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../api/report_models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _from = '';
  String _to = '';
  String _kind = '';
  String _status = '';
  String _priority = '';
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.refreshReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('التقارير', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'تقرير الطلبات بالفلترة والتجميع',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'فلترة التقرير',
            onPressed: _openFilters,
            icon: const Icon(Icons.tune_rounded, size: 21),
          ),
          IconButton(
            tooltip: 'إعادة التوليد',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final report = widget.controller.report;
          if (report == null) {
            if (widget.controller.reportLoading) return const LoadingList();
            return ErrorState(
              message: widget.controller.reportError ?? 'لا يوجد تقرير.',
              onRetry: _reload,
            );
          }
          final hasFilters = _from.isNotEmpty ||
              _to.isNotEmpty ||
              _kind.isNotEmpty ||
              _status.isNotEmpty ||
              _priority.isNotEmpty ||
              _query.isNotEmpty;
          if (widget.controller.reportLoading) {
            return const Center(
              child: CircularProgressIndicator(color: kAdminAccent, strokeWidth: 2.4),
            );
          }
          return RefreshIndicator(
            color: kAdminAccent,
            backgroundColor: kAdminSurface,
            onRefresh: _reloadAsync,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                if (hasFilters)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InputChip(
                      label: Text(
                        _filterSummary(),
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      onDeleted: () => _apply(
                        from: '',
                        to: '',
                        kind: '',
                        status: '',
                        priority: '',
                        query: '',
                      ),
                      deleteIcon: const Icon(Icons.close_rounded, size: 15),
                    ),
                  ),
                _summaryCards(report.summary),
                const SizedBox(height: 12),
                const SectionTitle(title: 'تفاصيل الطلبات', subtitle: 'حسب الفلاتر الحالية'),
                if (report.rows.isEmpty)
                  const EmptyState(
                    icon: Icons.table_rows_outlined,
                    title: 'لا توجد طلبات مطابقة',
                    description: 'عدّل الفلاتر أو وسّع الفترة الزمنية.',
                  )
                else
                  ...report.rows.take(150).map(_rowCard),
                if (report.rows.length > 150)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'يُعرض أول 150 سجلًا من ${report.rows.length}. ضيّق الفلاتر لعرض أقل.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10, color: kAdminMuted),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  'أُنشئ في ${formatDateTime(report.generatedAt)}',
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

  Future<void> _reload() async {
    await widget.controller.refreshReport(
      from: _from,
      to: _to,
      kind: _kind,
      status: _status,
      priority: _priority,
      query: _query,
    );
  }

  Future<void> _reloadAsync() => _reload();

  Future<void> _apply({
    required String from,
    required String to,
    required String kind,
    required String status,
    required String priority,
    required String query,
  }) async {
    setState(() {
      _from = from;
      _to = to;
      _kind = kind;
      _status = status;
      _priority = priority;
      _query = query;
    });
    await _reload();
  }

  String _filterSummary() {
    final parts = <String>[];
    if (_from.isNotEmpty || _to.isNotEmpty) {
      parts.add('الفترة: ${_from.isEmpty ? 'البداية' : _from} ← ${_to.isEmpty ? 'اليوم' : _to}');
    }
    if (_kind.isNotEmpty) parts.add(_kind == 'appointment' ? 'مواعيد' : 'دعم');
    if (_status.isNotEmpty) parts.add(appointmentStatusLabel(_status));
    if (_priority.isNotEmpty) parts.add(_priority);
    if (_query.isNotEmpty) parts.add('بحث: $_query');
    return parts.isEmpty ? 'كل الطلبات' : parts.join(' · ');
  }

  Widget _summaryCards(ReportSummary s) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('ملخص التقرير',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              ),
              Text('${s.total} طلب',
                  style: const TextStyle(fontSize: 12, color: kAdminAccent)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill('قيد المراجعة', s.pending, kAdminWarn),
              _pill('بانتظار الجهة', s.awaiting, kAdminInfo),
              _pill('مؤكد', s.confirmed, kAdminAccent),
              _pill('منجز', s.done, kAdminAccent),
              _pill('ملغى', s.cancelled, kAdminDanger),
              _pill('عاجل', s.urgent, kAdminDanger),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: (s.completionRate / 100).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: kAdminSurface2,
                    valueColor: const AlwaysStoppedAnimation(kAdminAccent),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('إنجاز ${s.completionRate}%',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w800, color: kAdminAccent)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${s.appointments} موعد · ${s.support} طلب دعم · ${s.referred} موجّه لجهة',
            style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        '$label $count',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Widget _rowCard(ReportRow row) {
    final r = row.request;
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '#${r.id} · ${r.patient}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusChip(
                      label: row.statusLabel.isEmpty ? r.statusLabel : row.statusLabel,
                      color: requestStatusColor(r.status),
                    ),
                  ],
                ),
                Text(
                  '${row.kindLabel.isEmpty ? r.kindLabel : row.kindLabel}'
                  '${row.city.isEmpty ? '' : ' · ${row.city}'}'
                  '${r.provider.isEmpty ? '' : ' · ${r.provider}'}'
                  '${row.refLabel.isEmpty ? '' : ' · ${row.refLabel}'}',
                  style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                ),
                Text(
                  formatDateTime(r.createdAt),
                  style: const TextStyle(fontSize: 9, color: kAdminMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilters() async {
    var kind = _kind;
    var status = _status;
    var priority = _priority;
    final query = TextEditingController(text: _query);
    var from = _from;
    var to = _to;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kAdminSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('فلترة التقرير',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: sheetContext,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setSheetState(() => from = _date(picked));
                          }
                        },
                        child: Text(from.isEmpty ? 'من تاريخ' : from,
                            style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: sheetContext,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setSheetState(() => to = _date(picked));
                          }
                        },
                        child: Text(to.isEmpty ? 'إلى تاريخ' : to,
                            style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('النوع', style: TextStyle(fontSize: 11.5, color: kAdminMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    _choice('الكل', kind == '', () => setSheetState(() => kind = '')),
                    _choice('مواعيد', kind == 'appointment',
                        () => setSheetState(() => kind = 'appointment')),
                    _choice('دعم', kind == 'support',
                        () => setSheetState(() => kind = 'support')),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('الحالة', style: TextStyle(fontSize: 11.5, color: kAdminMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _choice('الكل', status == '', () => setSheetState(() => status = '')),
                    for (final entry in const {
                      'pending': 'قيد المراجعة',
                      'referred': 'بانتظار الجهة',
                      'confirmed': 'مؤكد',
                      'done': 'منجز',
                      'cancelled': 'ملغى',
                    }.entries)
                      _choice(entry.value, status == entry.key,
                          () => setSheetState(() => status = entry.key)),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('الأولوية', style: TextStyle(fontSize: 11.5, color: kAdminMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    _choice('الكل', priority == '', () => setSheetState(() => priority = '')),
                    _choice('عاجل', priority == 'عاجل',
                        () => setSheetState(() => priority = 'عاجل')),
                    _choice('عادي', priority == 'عادي',
                        () => setSheetState(() => priority = 'عادي')),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: query,
                  decoration: const InputDecoration(
                    labelText: 'بحث (اسم، هاتف، خدمة…)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: const Text('تطبيق الفلاتر'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (applied == true) {
      await _apply(
        from: from,
        to: to,
        kind: kind,
        status: status,
        priority: priority,
        query: query.text.trim(),
      );
    }
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      selected: selected,
      label: Text(label, style: const TextStyle(fontSize: 10.5)),
      onSelected: (_) => onTap(),
    );
  }

  static String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
