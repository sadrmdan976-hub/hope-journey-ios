import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api/admin_api.dart';
import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import 'cases_screen.dart';
import 'chat_thread_screen.dart';
import 'chat_threads_screen.dart';
import 'notifications_screen.dart';
import 'overview_screen.dart';
import 'patients_screen.dart';
import 'requests_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({
    super.key,
    required this.api,
    required this.onLogout,
    required this.onSessionExpired,
  });

  final AdminApiClient api;
  final Future<void> Function() onLogout;
  final Future<void> Function() onSessionExpired;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  late final AdminController _controller;
  int _index = 0;
  bool _signingOut = false;

  static const _titles = [
    'نظرة عامة',
    'الطلبات والحجوزات',
    'المرضى',
    'المحادثات',
    'المستندات',
  ];

  @override
  void initState() {
    super.initState();
    _controller = AdminController(
      api: widget.api,
      onAuthExpired: () {
        scheduleMicrotask(() => widget.onSessionExpired());
      },
    );
    _controller.loadAll();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await _controller.loadAll();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kAdminSurface,
        title: const Text('تسجيل الخروج', style: TextStyle(fontSize: 17)),
        content: const Text(
          'سيتم إنهاء جلسة المالك على هذا الجهاز. ستحتاج بصمة الدخول مرة أخرى.',
          style: TextStyle(fontSize: 13, height: 1.6, color: kAdminMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _signingOut = true);
    await widget.onLogout();
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('الإشعارات')),
          body: NotificationsScreen(controller: _controller),
        ),
      ),
    );
  }

  Future<void> _openPatientChat(AdminPatient patient) async {
    ChatThread? found;
    for (final thread in _controller.threads) {
      if (thread.role == 'patient' && thread.ownerId == patient.id) {
        found = thread;
        break;
      }
    }
    if (found == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('لا توجد محادثة سابقة مع هذا المريض. تظهر المحادثة بعد أول رسالة.'),
          ),
        );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadScreen(controller: _controller, thread: found!),
      ),
    );
    if (mounted) await _controller.refreshThreads(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final unreadNotifications = _controller.unreadNotifications;
    final unreadChats = _controller.unreadChats;
    final pending = _controller.overview?.stats.pending ?? 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings_rounded, color: kAdminAccent, size: 24),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titles[_index],
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const Text(
                  'رحلة أمل · الإدارة المركزية',
                  style: TextStyle(fontSize: 9.5, color: kAdminMuted, letterSpacing: 0.3),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'طازج الآن',
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: _openNotifications,
            icon: _BadgedIcon(
              icon: Icons.notifications_none_rounded,
              count: unreadNotifications,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'المزيد',
            color: kAdminSurface,
            onSelected: (value) {
              if (value == 'logout') _logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18, color: kAdminDanger),
                    SizedBox(width: 10),
                    Text('تسجيل الخروج'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: [
              OverviewScreen(
                controller: _controller,
                onOpenTab: (tab) => setState(() => _index = tab),
                onOpenNotifications: _openNotifications,
              ),
              RequestsScreen(controller: _controller),
              PatientsScreen(
                controller: _controller,
                onOpenChat: _openPatientChat,
              ),
              ChatThreadsScreen(controller: _controller),
              CasesScreen(controller: _controller),
            ],
          ),
          if (_signingOut) ...[
            const ModalBarrier(dismissible: false, color: Colors.black54),
            const Center(
              child: CircularProgressIndicator(color: kAdminAccent, strokeWidth: 2.4),
            ),
          ],
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: _BadgedIcon(icon: Icons.event_note_rounded, count: pending),
            selectedIcon: _BadgedIcon(icon: Icons.event_note_rounded, count: pending),
            label: 'الطلبات',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_alt_outlined),
            selectedIcon: Icon(Icons.people_alt_rounded),
            label: 'المرضى',
          ),
          NavigationDestination(
            icon: _BadgedIcon(icon: Icons.forum_outlined, count: unreadChats),
            selectedIcon: _BadgedIcon(icon: Icons.forum_rounded, count: unreadChats),
            label: 'الدردشة',
          ),
          const NavigationDestination(
            icon: Icon(Icons.folder_copy_outlined),
            selectedIcon: Icon(Icons.folder_copy_rounded),
            label: 'المستندات',
          ),
        ],
      ),
    );
  }
}

class _BadgedIcon extends StatelessWidget {
  const _BadgedIcon({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge.count(
      count: count,
      isLabelVisible: count > 0,
      backgroundColor: kAdminDanger,
      textStyle: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white),
      child: Icon(icon),
    );
  }
}
