import 'package:material_ui/material_ui.dart';

import '../models/document_item.dart';
import '../models/request_item.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState app;
  final ValueChanged<int> onNavigate;
  final ValueNotifier<String?> focusRequestId;

  const HomeScreen({
    super.key,
    required this.app,
    required this.onNavigate,
    required this.focusRequestId,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  List<RequestItem> _requests = [];
  List<DocumentItem> _documents = [];

  @override
  void initState() {
    super.initState();
    widget.focusRequestId.addListener(_onFocusRequest);
    _load().then((_) => _onFocusRequest());
  }

  @override
  void dispose() {
    widget.focusRequestId.removeListener(_onFocusRequest);
    super.dispose();
  }

  void _onFocusRequest() {
    final id = widget.focusRequestId.value;
    if (id == null || id.isEmpty || !mounted) return;
    widget.focusRequestId.value = null;
    for (final r in _requests) {
      if (r.id == id) {
        _showRequest(r);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('لم يعد هذا الطلب موجودًا في قائمتك')),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => NotificationsScreen(app: widget.app)),
    );
    if (mounted) _load();
  }

  void _showRequest(RequestItem r) {
    final color = requestStatusColor(r.status);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(r.title,
                        style: const TextStyle(
                            color: kText,
                            fontSize: 17,
                            fontWeight: FontWeight.w700)),
                  ),
                  StatusPill(label: r.statusLabel, color: color),
                ],
              ),
              const SizedBox(height: 6),
              Text('${r.kindLabel} · ${r.id}',
                  style: mutedStyle(size: 11.5, color: kMuted2),
                  textDirection: TextDirection.ltr),
              const SizedBox(height: 14),
              if (r.service.isNotEmpty) _detailRow('الخدمة', r.service),
              if (r.center.isNotEmpty) _detailRow('المركز', r.center),
              if (r.date.isNotEmpty) _detailRow('التاريخ', r.date),
              if (r.slot.isNotEmpty) _detailRow('الفترة', r.slot),
              if (r.type.isNotEmpty) _detailRow('نوع الدعم', r.type),
              if (r.priority.isNotEmpty) _detailRow('الأولوية', r.priority),
              if (r.description.isNotEmpty) _detailRow('التفاصيل', r.description),
              _detailRow('تاريخ الإنشاء', r.shortDate),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: mutedStyle(size: 12, color: kMuted2)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(color: kText, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  Future<void> _load() async {
    if (mounted) setState(() => _error = null);
    try {
      final results = await Future.wait([
        widget.app.api.getJson('/api/requests'),
        widget.app.api.getJson('/api/patient/case'),
      ]);
      final reqData = results[0];
      final caseData = results[1];
      final list = reqData['requests'];
      final docs = caseData['documents'];
      if (!mounted) return;
      setState(() {
        _requests = list is List
            ? list.whereType<Map>().map((e) => RequestItem.fromJson(Map<String, dynamic>.from(e))).toList()
            : [];
        _documents = docs is List
            ? docs.whereType<Map>().map((e) => DocumentItem.fromJson(Map<String, dynamic>.from(e))).toList()
            : [];
        _loading = false;
      });
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تحميل البيانات — تحقق من الاتصال.';
        });
      }
    }
  }

  int get _openCount =>
      _requests.where((r) => r.status != 'done' && r.status != 'cancelled').length;

  @override
  Widget build(BuildContext context) {
    final patient = widget.app.patient;
    final name = patient?.name ?? 'المريض';
    final initial = name.trim().isEmpty ? 'ر' : name.trim().substring(0, 1);
    return SafeArea(
      child: RefreshIndicator(
        color: kBlue,
        backgroundColor: kCard,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 26),
          children: [
            PageHeader(
              title: 'أهلًا، $name',
              subtitle: _openCount > 0
                  ? 'لديك $_openCount طلب قيد المتابعة'
                  : 'متابعة رحلتك مع رحلة أمل',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'الإشعارات',
                    onPressed: _openNotifications,
                    icon: Badge(
                      isLabelVisible: widget.app.unreadNotifications > 0,
                      label: Text('${widget.app.unreadNotifications}'),
                      backgroundColor: kGold,
                      textColor: const Color(0xFF1A1204),
                      child: const Icon(Icons.notifications_none_rounded,
                          color: kText, size: 24),
                    ),
                  ),
                  const SizedBox(width: 2),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: kBlueStrong.withValues(alpha: 0.3),
                    child: Text(initial,
                        style: const TextStyle(
                            color: kBlue,
                            fontWeight: FontWeight.w700,
                            fontSize: 17)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 8, color: Color(0xFF69D39A)),
                  const SizedBox(width: 6),
                  Text('متصلة بالمنظومة',
                      style: mutedStyle(size: 11.5, color: const Color(0xFF69D39A))),
                  const Spacer(),
                  if (widget.app.unreadNotifications > 0)
                    StatusPill(
                        label: '${widget.app.unreadNotifications} إشعار جديد',
                        color: kGold),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const LoadingBody()
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ErrorCard(message: _error!, onRetry: _load),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _quick(
                      icon: Icons.photo_camera_rounded,
                      title: 'تصوير مستند',
                      subtitle: 'كاميرا ورفع',
                      color: kBlue,
                      onTap: () => widget.onNavigate(1),
                    ),
                    const SizedBox(width: 10),
                    _quick(
                      icon: Icons.chat_bubble_rounded,
                      title: 'الدردشة',
                      subtitle: 'مع الإدارة',
                      color: kGold,
                      onTap: () => widget.onNavigate(2),
                    ),
                    const SizedBox(width: 10),
                    _quick(
                      icon: Icons.folder_rounded,
                      title: 'ملفي',
                      subtitle: '${_documents.length} مستند',
                      color: const Color(0xFF69D39A),
                      onTap: () => widget.onNavigate(1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _stat('$_openCount', 'طلب مفتوح'),
                    const SizedBox(width: 10),
                    _stat('${_documents.length}', 'مستند'),
                    const SizedBox(width: 10),
                    _stat('${widget.app.unreadChat}', 'رسالة غير مقروءة'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('أحدث الطلبات',
                    style: TextStyle(
                        color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 8),
              if (_requests.isEmpty)
                const EmptyState(
                  icon: Icons.event_note_rounded,
                  title: 'لا توجد طلبات بعد',
                  message: 'يمكنك متابعة طلبات الدعم والمواعيد من هنا بمجرد إنشائها عبر المنصة.',
                )
              else
                ..._requests.take(5).map(
                      (r) => Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: _requestTile(r),
                      ),
                    ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _quick({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: hopeCardDecoration(radius: 16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(height: 8),
              Text(title,
                  style: const TextStyle(
                      color: kText, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mutedStyle(size: 10.5, color: kMuted2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: HopeCard(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    color: kBlue, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center, style: mutedStyle(size: 10.5, color: kMuted2)),
          ],
        ),
      ),
    );
  }

  Widget _requestTile(RequestItem r) {
    final color = requestStatusColor(r.status);
    return GestureDetector(
      onTap: () => _showRequest(r),
      behavior: HitTestBehavior.opaque,
      child: HopeCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              r.kind == 'appointment' ? Icons.calendar_month_rounded : Icons.volunteer_activism_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: kText, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(
                  r.subtitle.isEmpty ? r.kindLabel : r.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mutedStyle(size: 11.5, color: kMuted2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill(label: r.statusLabel, color: color),
        ],
      ),
      ),
    );
  }
}
