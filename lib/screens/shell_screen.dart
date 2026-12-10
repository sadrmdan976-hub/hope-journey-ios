import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../theme.dart';
import 'chat_screen.dart';
import 'documents_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends StatefulWidget {
  final AppState app;
  const ShellScreen({super.key, required this.app});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) => Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(app: app, onNavigate: _go),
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
