import 'package:material_ui/material_ui.dart';

import '../../models/partner.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'partner_shell.dart';

class PartnerWorkTab extends StatefulWidget {
  final AppState app;
  const PartnerWorkTab({super.key, required this.app});

  @override
  State<PartnerWorkTab> createState() => _PartnerWorkTabState();
}

class _PartnerWorkTabState extends State<PartnerWorkTab> {
  int _filter = 0;
  final Set<int> _busyRefs = <int>{};
  bool _busyService = false;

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

  Future<void> _act(PartnerReferral ref, String action) async {
    setState(() => _busyRefs.add(ref.id));
    try {
      await widget.app.actOnReferral(ref.id, action);
      if (!mounted) return;
      showPartnerSnack(
        context,
        switch (action) {
          'accept' => 'تم قبول الإحالة — بدأتم تنفيذها.',
          'decline' => 'تم الاعتذار عن الإحالة.',
          'done' => 'تم إنجاز الإحالة.',
          _ => 'تم تحديث الإحالة.',
        },
      );
    } on ApiException catch (e) {
      if (mounted) showPartnerSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) showPartnerSnack(context, 'تعذّر تحديث الإحالة.', error: true);
    } finally {
      if (mounted) setState(() => _busyRefs.remove(ref.id));
    }
  }

  Future<void> _editService([PartnerService? service]) async {
    final app = widget.app;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ServiceDialog(
        categories: app.partnerServiceCats,
        service: service,
      ),
    );
    if (result == null) return;
    setState(() => _busyService = true);
    try {
      if (service == null) {
        await app.createPartnerService(
          title: '${result['title']}',
          category: '${result['category']}',
          description: '${result['description']}',
        );
      } else {
        await app.updatePartnerService(
          id: service.id,
          title: '${result['title']}',
          category: '${result['category']}',
          description: '${result['description']}',
        );
      }
      if (mounted) {
        showPartnerSnack(context,
            service == null ? 'تمت إضافة الخدمة.' : 'تم تحديث الخدمة.');
      }
    } on ApiException catch (e) {
      if (mounted) showPartnerSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) showPartnerSnack(context, 'تعذّر حفظ الخدمة.', error: true);
    } finally {
      if (mounted) setState(() => _busyService = false);
    }
  }

  Future<void> _toggleService(PartnerService service) async {
    setState(() => _busyService = true);
    try {
      await widget.app.updatePartnerService(
          id: service.id, available: !service.available);
    } on ApiException catch (e) {
      if (mounted) showPartnerSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) showPartnerSnack(context, 'تعذّر تحديث حالة الخدمة.', error: true);
    } finally {
      if (mounted) setState(() => _busyService = false);
    }
  }

  Future<void> _deleteService(PartnerService service) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الخدمة'),
        content: Text('حذف «${service.title}» نهائيًا من خدمات جهتك؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kDanger,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busyService = true);
    try {
      await widget.app.deletePartnerService(service.id);
      if (mounted) showPartnerSnack(context, 'تم حذف الخدمة.');
    } on ApiException catch (e) {
      if (mounted) showPartnerSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) showPartnerSnack(context, 'تعذّر حذف الخدمة.', error: true);
    } finally {
      if (mounted) setState(() => _busyService = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final donor = app.partnerUser?.isDonor == true;
        return SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: kBlue,
            child: donor ? _donorBody(app) : _providerBody(app),
          ),
        );
      },
    );
  }

  // --------------------------------------------------------------- provider

  Widget _providerBody(AppState app) {
    final filterLabels = ['الكل', 'جديدة', 'قيد التنفيذ', 'منجزة'];
    final refs = app.partnerReferrals.where((r) {
      return switch (_filter) {
        1 => r.status == 'new',
        2 => r.status == 'accepted',
        3 => r.status == 'done',
        _ => true,
      };
    }).toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 26),
      children: [
        const PageHeader(
          title: 'الإحالات والخدمات',
          subtitle: 'تابع الحالات المحالة إليك وأدر الخدمات التي تعرضها.',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              const Expanded(
                child: Text('الخدمات المعروضة',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kText)),
              ),
              TextButton.icon(
                onPressed: _busyService ? null : () => _editService(),
                icon: const Icon(Icons.add_rounded, size: 18, color: kBlue),
                label: const Text('إضافة خدمة',
                    style: TextStyle(color: kBlue, fontSize: 12)),
              ),
            ],
          ),
        ),
        if (app.partnerServices.isEmpty)
          const EmptyState(
            icon: Icons.medical_services_outlined,
            title: 'لم تضف خدمات بعد',
            message: 'أضف الخدمات المتاحة لديكم (أدوية، فحوصات، مواعيد…) لتظهر ضمن خدمات الجهة.',
          )
        else
          for (final s in app.partnerServices)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: HopeCard(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(s.title,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: kText)),
                        ),
                        StatusPill(
                          label: s.available ? 'متاحة' : 'متوقفة',
                          color: s.available ? const Color(0xFF69D39A) : kMuted2,
                        ),
                        PopupMenuButton<String>(
                          enabled: !_busyService,
                          color: kCard,
                          icon: const Icon(Icons.more_vert_rounded,
                              color: kMuted2, size: 20),
                          onSelected: (value) {
                            if (value == 'edit') _editService(s);
                            if (value == 'toggle') _toggleService(s);
                            if (value == 'delete') _deleteService(s);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('تعديل')),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(s.available ? 'إيقاف مؤقت' : 'تفعيل'),
                            ),
                            const PopupMenuItem(
                                value: 'delete',
                                child: Text('حذف',
                                    style: TextStyle(color: kDanger))),
                          ],
                        ),
                      ],
                    ),
                    if (s.category.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      StatusPill(label: s.category, color: kBlue),
                    ],
                    if (s.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(s.description,
                          style: mutedStyle(size: 12, color: kMuted)),
                    ],
                  ],
                ),
              ),
            ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              const Expanded(
                child: Text('الحالات المحالة',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kText)),
              ),
              Text('${app.partnerReferrals.length} إحالة',
                  style: mutedStyle(size: 11.5, color: kMuted2)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: filterLabels.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final selected = _filter == i;
              return ChoiceChip(
                selected: selected,
                label: Text(filterLabels[i]),
                onSelected: (_) => setState(() => _filter = i),
                labelStyle: TextStyle(
                    fontSize: 11.5,
                    color: selected ? kText : kMuted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                backgroundColor: kCard,
                selectedColor: kBlueStrong.withValues(alpha: 0.35),
                side: BorderSide(color: selected ? kBlue : kLine),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (refs.isEmpty)
          const EmptyState(
            icon: Icons.inbox_rounded,
            title: 'لا توجد إحالات في هذا التصنيف',
            message: 'تُرسل الإدارة الحالات المناسبة إلى جهتكم وتظهر هنا مباشرة.',
          )
        else
          for (final ref in refs)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: _ReferralCard(
                referral: ref,
                busy: _busyRefs.contains(ref.id),
                onAction: (action) => _act(ref, action),
                onOpen: () => _showReferral(ref),
              ),
            ),
      ],
    );
  }

  void _showReferral(PartnerReferral ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: kLine, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    ref.isAppointment ? 'طلب موعد' : 'طلب دعم',
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: kText),
                  ),
                ),
                StatusPill(label: ref.statusLabel, color: _refColor(ref.status)),
              ],
            ),
            const SizedBox(height: 12),
            _row('المريض', ref.patientName),
            _row('الهاتف', ref.patientPhone),
            _row('المدينة', ref.patientCity),
            _row('حالة الطلب', ref.requestStatusLabel),
            if (ref.service.isNotEmpty) _row('الخدمة', ref.service),
            if (ref.center.isNotEmpty) _row('المركز', ref.center),
            if (ref.date.isNotEmpty) _row('التاريخ', ref.date),
            if (ref.slot.isNotEmpty) _row('الفترة', ref.slot),
            if (ref.type.isNotEmpty) _row('النوع', ref.type),
            if (ref.priority.isNotEmpty) _row('الأولوية', ref.priority),
            if (ref.description.isNotEmpty) _row('الوصف', ref.description),
            if (ref.requestNotes.isNotEmpty) _row('ملاحظات', ref.requestNotes),
            if (ref.note.isNotEmpty) _row('ملاحظة الإدارة', ref.note),
            const SizedBox(height: 14),
            if (ref.status == 'new')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _act(ref, 'decline');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kDanger,
                        side: BorderSide(color: kDanger.withValues(alpha: 0.5)),
                      ),
                      child: const Text('اعتذار'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _act(ref, 'accept');
                      },
                      child: const Text('قبول الإحالة'),
                    ),
                  ),
                ],
              ),
            if (ref.status == 'accepted')
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _act(ref, 'done');
                },
                child: const Text('تم الإنجاز'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(label, style: mutedStyle(size: 12, color: kMuted2)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 12.5, color: kText, height: 1.5)),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ donor

  Widget _donorBody(AppState app) {
    final donations = app.partnerDonations;
    final payment = app.partnerMeta['payment'];
    final paymentMessage = payment is Map ? '${payment['message'] ?? ''}' : '';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 26),
      children: [
        const PageHeader(
          title: 'تبرعاتي',
          subtitle: 'سجل التبرعات المسجلة باسمك وإيصالاتها.',
        ),
        if (paymentMessage.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: HopeCard(
              border: kGold.withValues(alpha: 0.35),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, color: kGold, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Text(paymentMessage,
                          style: mutedStyle(size: 12, color: kText))),
                ],
              ),
            ),
          ),
        if (donations.isEmpty)
          const EmptyState(
            icon: Icons.volunteer_activism_outlined,
            title: 'لا توجد تبرعات مسجلة',
            message: 'تُسجّل الإدارة التبرعات النقدية بعد استلامها مع المستند، وتظهر هنا مع الإيصال.',
          )
        else
          for (final d in donations)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: HopeCard(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(d.needTitle.isEmpty ? 'تبرع عام' : d.needTitle,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: kText)),
                        ),
                        Text(d.amount,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF69D39A))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        StatusPill(
                            label: d.statusLabel.isEmpty ? d.status : d.statusLabel,
                            color: d.status == 'confirmed'
                                ? const Color(0xFF69D39A)
                                : d.status == 'cancelled'
                                    ? kDanger
                                    : kGold),
                        const Spacer(),
                        Text(d.donatedAt,
                            style: mutedStyle(size: 11, color: kMuted2)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.receipt_long_rounded,
                            size: 15,
                            color: d.receiptNumber.isEmpty ? kMuted2 : kBlue),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            d.receiptNumber.isEmpty
                                ? 'لا يوجد إيصال صادر بعد'
                                : 'إيصال رقم ${d.receiptNumber}${d.receiptVoid ? ' (ملغى)' : ''}',
                            style: mutedStyle(size: 11.5, color: kMuted),
                          ),
                        ),
                        if (d.reference.isNotEmpty)
                          Text(d.reference,
                              style: mutedStyle(size: 10.5, color: kMuted2)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

Color _refColor(String status) => switch (status) {
      'new' => kGold,
      'accepted' => kBlue,
      'done' => const Color(0xFF69D39A),
      'declined' => kDanger,
      'cancelled' => kMuted2,
      _ => kMuted,
    };

class _ReferralCard extends StatelessWidget {
  const _ReferralCard({
    required this.referral,
    required this.busy,
    required this.onAction,
    required this.onOpen,
  });

  final PartnerReferral referral;
  final bool busy;
  final void Function(String action) onAction;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ref = referral;
    return HopeCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(ref.patientName.isEmpty ? 'مريض' : ref.patientName,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: kText)),
                    ),
                    StatusPill(label: ref.statusLabel, color: _refColor(ref.status)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${ref.isAppointment ? 'موعد' : 'دعم'} · ${ref.patientCity}'
                  '${ref.service.isNotEmpty ? ' · ${ref.service}' : ''}',
                  style: mutedStyle(size: 11.5, color: kMuted2),
                ),
                if (ref.requestNotes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(ref.requestNotes,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: mutedStyle(size: 12, color: kMuted)),
                ],
              ],
            ),
          ),
          if (ref.status == 'new' || ref.status == 'accepted') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (ref.status == 'new') ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => onAction('decline'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(38),
                        foregroundColor: kDanger,
                        side: BorderSide(color: kDanger.withValues(alpha: 0.45)),
                      ),
                      child: const Text('اعتذار', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : () => onAction('accept'),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(38)),
                      child: const Text('قبول', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ] else
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : () => onAction('done'),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(38)),
                      child: const Text('تم الإنجاز', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onOpen,
                  icon: const Icon(Icons.open_in_new_rounded,
                      size: 18, color: kMuted2),
                  tooltip: 'التفاصيل',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ServiceDialog extends StatefulWidget {
  const _ServiceDialog({required this.categories, this.service});

  final List<String> categories;
  final PartnerService? service;

  @override
  State<_ServiceDialog> createState() => _ServiceDialogState();
}

class _ServiceDialogState extends State<_ServiceDialog> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  String _category = '';

  List<String> get _cats => widget.categories.isEmpty
      ? const ['أدوية', 'فحوصات وتحاليل', 'مواعيد واستشارات']
      : widget.categories;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    _title = TextEditingController(text: s?.title ?? '');
    _description = TextEditingController(text: s?.description ?? '');
    _category = s != null && _cats.contains(s.category)
        ? s.category
        : (_cats.isNotEmpty ? _cats.first : '');
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.service == null ? 'إضافة خدمة' : 'تعديل الخدمة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'عنوان الخدمة'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category.isEmpty ? null : _category,
              decoration: const InputDecoration(labelText: 'الفئة'),
              items: _cats
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? ''),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'وصف مختصر (اختياري)',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
          onPressed: () {
            final title = _title.text.trim();
            if (title.length < 2) return;
            Navigator.pop(context, {
              'title': title,
              'category': _category,
              'description': _description.text.trim(),
            });
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
