import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/app_state.dart';
import '../services/notification_intent.dart';
import '../theme.dart';
import '../widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  final AppState app;
  const NotificationsScreen({super.key, required this.app});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.app.api.notifications();
      final list = data['notifications'];
      if (!mounted) return;
      setState(() {
        _items = list is List
            ? list
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
        _unread = (data['unread'] as num?)?.toInt() ?? 0;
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
          _error = 'تعذّر تحميل الإشعارات — تحقق من الاتصال.';
        });
      }
    }
  }

  Future<void> _markAll() async {
    try {
      await widget.app.markNotificationRead(all: true);
      if (!mounted) return;
      setState(() {
        _items = _items
            .map((e) => <String, dynamic>{...e, 'read': true})
            .toList();
        _unread = 0;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _open(Map<String, dynamic> item) async {
    final id = (item['id'] as num?)?.toInt() ?? 0;
    if (item['read'] != true && id > 0) {
      try {
        await widget.app.markNotificationRead(id: id);
        if (mounted) {
          setState(() {
            final index = _items.indexWhere((e) => (e['id'] as num?)?.toInt() == id);
            if (index >= 0) {
              _items[index] = <String, dynamic>{..._items[index], 'read': true};
            }
            _unread = widget.app.unreadNotifications;
          });
        }
      } catch (_) {
        // Navigation is still useful if the read flag could not be stored.
      }
    }
    final intent = NotificationIntent.fromNotification(item);
    widget.app.openNotification(intent);
    if (!mounted) return;
    if (intent.target != NotificationTarget.notifications &&
        intent.target != NotificationTarget.home) {
      Navigator.of(context).maybePop();
    }
  }

  IconData _icon(Map<String, dynamic> item) {
    switch ((item['refType'] ?? '').toString()) {
      case 'chat':
        return Icons.chat_bubble_outline_rounded;
      case 'request':
      case 'aid':
        return Icons.event_note_rounded;
      case 'document':
        return Icons.description_outlined;
      case 'case':
        return Icons.folder_shared_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  String _date(String raw) {
    if (raw.length >= 16) return '${raw.substring(0, 10)} · ${raw.substring(11, 16)}';
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('الإشعارات'),
        centerTitle: true,
        actions: [
          if (_unread > 0)
            TextButton(
              onPressed: _markAll,
              child: const Text('تحديد الكل كمقروء',
                  style: TextStyle(color: kBlue, fontSize: 11.5)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kBlue))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ErrorCard(message: _error!, onRetry: _load),
                  ),
                )
              : RefreshIndicator(
                  color: kBlue,
                  backgroundColor: kCard,
                  onRefresh: _load,
                  child: _items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 90),
                            EmptyState(
                              icon: Icons.notifications_none_rounded,
                              title: 'لا توجد إشعارات',
                              message: 'ستظهر هنا تحديثات الطلبات والدردشة والمستندات.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            final unread = item['read'] != true;
                            return Material(
                              color: unread
                                  ? kBlue.withValues(alpha: 0.07)
                                  : kCard,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _open(item),
                                child: Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: kBlue.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(_icon(item), color: kBlue, size: 20),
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
                                                    (item['title'] ?? '').toString(),
                                                    style: TextStyle(
                                                      color: kText,
                                                      fontSize: 13.5,
                                                      fontWeight: unread
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                                if (unread)
                                                  const Icon(Icons.circle,
                                                      size: 8, color: kGold),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              (item['body'] ?? '').toString(),
                                              style: mutedStyle(size: 11.5, color: kMuted2),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              _date((item['createdAt'] ?? '').toString()),
                                              style: mutedStyle(size: 10.5, color: kMuted2),
                                              textDirection: TextDirection.ltr,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
