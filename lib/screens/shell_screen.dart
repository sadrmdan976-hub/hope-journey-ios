import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../services/notification_intent.dart';
import '../theme.dart';
import 'case_screen.dart';
import 'chat_screen.dart';
import 'documents_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends StatefulWidget {
  final AppState app;
  const ShellScreen({super.key, required this.app});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;
  final ValueNotifier<String?> _requestFocus = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    widget.app.notificationIntent.addListener(_onIntent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onIntent());
  }

  @override
  void dispose() {
    widget.app.notificationIntent.removeListener(_onIntent);
    _requestFocus.dispose();
    super.dispose();
  }

  void _onIntent() {
    final intent = widget.app.notificationIntent.value;
    if (intent == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _routeIntent(intent);
    });
  }

  void _routeIntent(NotificationIntent intent) {
    switch (intent.target) {
      case NotificationTarget.chat:
        _go(2);
        break;
      case NotificationTarget.documents:
        _go(1);
        break;
      case NotificationTarget.profile:
        _go(3);
        break;
      case NotificationTarget.home:
        _go(0);
        break;
      case NotificationTarget.requests:
        _go(0);
        _requestFocus.value = intent.refId;
        break;
      case NotificationTarget.notifications:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => NotificationsScreen(app: widget.app),
          ),
        );
        break;
      case NotificationTarget.caseFile:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CaseScreen(app: widget.app)),
        );
        break;
    }
  }

  void _go(int index) {
    if (_index != index) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) => Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(app: app, onNavigate: _go, focusRequestId: _requestFocus),
            DocumentsScreen(app: app),
            ChatScreen(app: app, active: _index == 2),
            ProfileScreen(app: app),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          height: 68,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'الرئيسية',
            ),
            const NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder_rounded),
              label: 'المستندات',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: app.unreadChat > 0,
                label: Text('${app.unreadChat}'),
                backgroundColor: kGold,
                textColor: const Color(0xFF1A1204),
                child: const Icon(Icons.chat_bubble_outline_rounded),
              ),
              selectedIcon: Badge(
                isLabelVisible: app.unreadChat > 0,
                label: Text('${app.unreadChat}'),
                backgroundColor: kGold,
                textColor: const Color(0xFF1A1204),
                child: const Icon(Icons.chat_bubble_rounded),
              ),
              label: 'الدردشة',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'حسابي',
            ),
          ],
        ),
      ),
    );
  }
}
