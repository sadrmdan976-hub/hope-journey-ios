import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key, required this.controller, this.initialFilter = 0});

  final AdminController controller;
  final int initialFilter;

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  late int _filter = widget.initialFilter; // 0 all, 1 appointments, 2 support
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
        final requests = overview.requests.where((r) {
          if (_filter == 1 && !r.isAppointment) return false;
          if (_filter == 2 && r.isAppointment) return false;
          if (query.isEmpty) return true;
          return [r.id, r.patient, r.phone, r.service, r.center, r.type, r.desc]
              .join(' ')
              .toLowerCase()
              .contains(query);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                children: [
                  TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      hintText: 'ابحث باسم المريض أو رقم الطلب…',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _FilterChip(
                        label: 'الكل',
                        count: overview.requests.length,
                        selected: _filter == 0,
                        onTap: () => setState(() => _filter = 0),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'حجوزات',
                        count: overview.requests.where((r) => r.isAppointment).length,
                        selected: _filter == 1,
                        onTap: () => setState(() => _filter = 1),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'دعم',
                        count: overview.requests.where((r) => !r.isAppointment).length,
                        selected: _filter == 2,
                        onTap: () => setState(() => _filter = 2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: kAdminAccent,
                backgroundColor: kAdminSurface,
                onRefresh: () => widget.controller.refreshOverview(silent: true),
                child: requests.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          EmptyState(
                            icon: Icons.inbox_rounded,
                            title: 'لا توجد طلبات مطابقة',
                            description: 'غيّر البحث أو الفلتر لعرض طلبات أخرى.',
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: requests.length,
                        itemBuilder: (context, index) => _RequestTile(
                          request: requests[index],
                          onTap: () => _openDetail(requests[index]),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openDetail(AdminRequest request) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kAdminSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _RequestDetailSheet(
        request: request,
        controller: widget.controller,
        onChanged: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? kAdminAccent.withValues(alpha: 0.14) : kAdminSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? kAdminAccent.withValues(alpha: 0.5) : kAdminLine,
            ),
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
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request, required this.onTap});

  final AdminRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = requestStatusColor(request.status);
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(
                name: request.patient,
                size: 42,
                color: request.isUrgent ? kAdminDanger : kAdminAccent,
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
                            request.patient,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusChip(label: request.statusLabel, color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${request.kindLabel} · #${request.id}',
                      style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.phone_rounded, size: 14, color: kAdminMuted),
              const SizedBox(width: 4),
              Text(request.phone, style: const TextStyle(fontSize: 11, color: kAdminMuted)),
              const Spacer(),
              if (request.isUrgent) ...[
                const Icon(Icons.bolt_rounded, size: 15, color: kAdminDanger),
                const Text('عاجل', style: TextStyle(fontSize: 10.5, color: kAdminDanger)),
              ],
              const SizedBox(width: 8),
              Text(
                formatTimeAgo(request.createdAt),
                style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestDetailSheet extends StatefulWidget {
  const _RequestDetailSheet({
    required this.request,
    required this.controller,
    required this.onChanged,
  });

  final AdminRequest request;
  final AdminController controller;
  final VoidCallback onChanged;

  @override
  State<_RequestDetailSheet> createState() => _RequestDetailSheetState();
}

class _RequestDetailSheetState extends State<_RequestDetailSheet> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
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
                decoration: BoxDecoration(
                  color: kAdminLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Avatar(name: request.patient, size: 50),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.patient,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${request.kindLabel} · الطلب #${request.id}',
                        style: const TextStyle(fontSize: 11, color: kAdminMuted),
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: request.statusLabel,
                  color: requestStatusColor(request.status),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _detailRow('رقم الهاتف', request.phone),
            if (request.isAppointment) ...[
              _detailRow('الخدمة', request.service),
              _detailRow('المركز', request.center),
              _detailRow('التاريخ', request.date),
              _detailRow('الفترة', request.slot),
            ] else ...[
              _detailRow('نوع الدعم', request.type),
              _detailRow('الأولوية', request.priority.isEmpty ? 'عادي' : request.priority),
              _detailRow('جهة التواصل', request.contact),
            ],
            if (request.notes.isNotEmpty || request.desc.isNotEmpty)
              _detailRow(request.isAppointment ? 'ملاحظات' : 'الوصف', request.isAppointment ? request.notes : request.desc),
            if (request.provider.isNotEmpty) _detailRow('الجهة الموجه إليها', request.provider),
            _detailRow('تاريخ الإنشاء', formatDateTime(request.createdAt)),
            const SizedBox(height: 18),
            if (_actionsFor(request.status).isNotEmpty) ...[
              const Text(
                'تحديث حالة الطلب',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kAdminMuted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _actionsFor(request.status)
                    .map((action) => _actionButton(action))
                    .toList(),
              ),
            ] else
              const Text(
                'هذا الطلب مغلق ولا يحتاج إجراءً.',
                style: TextStyle(fontSize: 12, color: kAdminMuted),
              ),
            if (request.isOpen && (widget.controller.overview?.providers.isNotEmpty ?? false)) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _busy ? null : _refer,
                icon: const Icon(Icons.alt_route_rounded, size: 18, color: kAdminInfo),
                label: const Text(
                  'توجيه الطلب إلى جهة',
                  style: TextStyle(color: kAdminInfo, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: kAdminMuted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12.5, color: kAdminText, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  List<_StatusAction> _actionsFor(String status) {
    switch (status) {
      case 'pending':
      case 'referred':
        return const [
          _StatusAction('confirmed', 'تأكيد الطلب', kAdminAccent, Icons.check_circle_outline_rounded),
          _StatusAction('cancelled', 'إلغاء الطلب', kAdminDanger, Icons.cancel_outlined),
        ];
      case 'confirmed':
        return const [
          _StatusAction('done', 'إغلاق كمكتمل', kAdminAccent, Icons.task_alt_rounded),
          _StatusAction('pending', 'إعادة للمراجعة', kAdminWarn, Icons.replay_rounded),
          _StatusAction('cancelled', 'إلغاء الطلب', kAdminDanger, Icons.cancel_outlined),
        ];
      default:
        return const [];
    }
  }

  Widget _actionButton(_StatusAction action) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : () => _apply(action),
      style: OutlinedButton.styleFrom(
        foregroundColor: action.color,
        side: BorderSide(color: action.color.withValues(alpha: 0.4)),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      icon: Icon(action.icon, size: 17),
      label: Text(action.label, style: const TextStyle(fontSize: 11.5)),
    );
  }

  Future<void> _refer() async {
    final providers = widget.controller.overview?.providers ?? const <ProviderRef>[];
    if (providers.isEmpty) return;
    var selected = providers.first.id;
    final note = TextEditingController();
    final submit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: kAdminSurface,
          title: const Text('توجيه الطلب', style: TextStyle(fontSize: 16)),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'اختر الجهة التي ستستلم الطلب. يمكنها بعدها القبول أو الاعتذار من بوابتها.',
                  style: TextStyle(fontSize: 12, color: kAdminMuted, height: 1.6),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: SingleChildScrollView(
                    child: Column(
                      children: providers
                          .map((p) => InkWell(
                                onTap: () => setDialogState(() => selected = p.id),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                  child: Row(
                                    children: [
                                      Icon(
                                        selected == p.id
                                            ? Icons.radio_button_checked_rounded
                                            : Icons.radio_button_off_rounded,
                                        size: 19,
                                        color: selected == p.id ? kAdminAccent : kAdminMuted,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(p.name, style: const TextStyle(fontSize: 13)),
                                            Text(
                                              [p.city, p.role == 'hospital' ? 'مستشفى' : 'جمعية']
                                                  .where((x) => x.isNotEmpty)
                                                  .join(' · '),
                                              style: const TextStyle(
                                                  fontSize: 10.5, color: kAdminMuted),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: note,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة للجهة (اختياري)',
                    isDense: true,
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('توجيه'),
            ),
          ],
        ),
      ),
    );
    if (submit != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.controller.referRequest(widget.request.id, selected, note.text.trim());
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      widget.onChanged();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم توجيه الطلب إلى الجهة.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _apply(_StatusAction action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: Text(action.label),
        content: Text(
          'سيتم تحديث الطلب وإشعار المريض بالحالة الجديدة. هل تريد المتابعة؟',
          style: const TextStyle(fontSize: 13, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.controller.setRequestStatus(widget.request.id, action.status);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      widget.onChanged();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم تحديث حالة الطلب.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }
}

class _StatusAction {
  const _StatusAction(this.status, this.label, this.color, this.icon);

  final String status;
  final String label;
  final Color color;
  final IconData icon;
}
