import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final feed = controller.notifications;
        return Column(
          children: [
            if (feed != null && feed.items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        feed.unread > 0
                            ? '${feed.unread} إشعار غير مقروء'
                            : 'كل الإشعارات مقروءة',
                        style: TextStyle(
                          fontSize: 12,
                          color: feed.unread > 0 ? kAdminAccent : kAdminMuted,
                        ),
                      ),
                    ),
                    if (feed.unread > 0)
                      TextButton(
                        onPressed: () => _markAll(context),
                        child: const Text('تحديد الكل كمقروء', style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: kAdminAccent,
                backgroundColor: kAdminSurface,
                onRefresh: () => controller.refreshNotifications(silent: true),
                child: _body(context, feed),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context, NotificationFeed? feed) {
    if (controller.notificationsLoading && feed == null) {
      return const LoadingList();
    }
    if (controller.notificationsError != null && feed == null) {
      return ErrorState(
        message: controller.notificationsError!,
        onRetry: () => controller.refreshNotifications(),
      );
    }
    if (feed == null || feed.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'لا إشعارات',
            description: 'ستصل هنا تنبيهات الطلبات الجديدة والمستندات التي تنتظر المراجعة.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: feed.items.length,
      itemBuilder: (context, index) {
        final item = feed.items[index];
        return _NotificationTile(
          item: item,
          onTap: () => _open(context, item),
        );
      },
    );
  }

  Future<void> _markAll(BuildContext context) async {
    try {
      await controller.markAllNotificationsRead();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('تم تحديد كل الإشعارات كمقروءة.')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _open(BuildContext context, AdminNotification item) async {
    if (!item.read) {
      try {
        await controller.markNotificationRead(item.id);
      } catch (_) {
        // Reading the detail still works if the read receipt fails.
      }
    }
    if (!context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kAdminSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _NotificationSheet(item: item),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AdminNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _tone.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(_icon, size: 19, color: _tone),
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
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: item.read ? FontWeight.w600 : FontWeight.w800,
                          color: item.read ? kAdminMuted : kAdminText,
                        ),
                      ),
                    ),
                    Text(
                      formatTimeAgo(item.createdAt),
                      style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                    ),
                  ],
                ),
                if (item.body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: kAdminMuted, height: 1.5),
                  ),
                ],
              ],
            ),
          ),
          if (!item.read) ...[
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 5),
              decoration: const BoxDecoration(color: kAdminAccent, shape: BoxShape.circle),
            ),
          ],
        ],
      ),
    );
  }

  IconData get _icon {
    switch (item.kind) {
      case 'request':
      case 'appointment':
        return Icons.event_note_rounded;
      case 'document':
        return Icons.description_rounded;
      case 'message':
      case 'chat':
        return Icons.chat_bubble_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color get _tone {
    switch (item.kind) {
      case 'document':
        return kAdminWarn;
      case 'message':
      case 'chat':
        return kAdminInfo;
      default:
        return kAdminAccent;
    }
  }
}

class _NotificationSheet extends StatelessWidget {
  const _NotificationSheet({required this.item});

  final AdminNotification item;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(height: 20),
            Text(
              item.title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              formatDateTime(item.createdAt),
              style: const TextStyle(fontSize: 11, color: kAdminMuted),
            ),
            if (item.body.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                item.body,
                style: const TextStyle(fontSize: 13.5, height: 1.8, color: kAdminText),
              ),
            ],
            if (item.refType.isNotEmpty && item.refId.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: kAdminSurface2,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'مرتبط بـ ${item.refType} · ${item.refId}',
                  style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                ),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }
}
