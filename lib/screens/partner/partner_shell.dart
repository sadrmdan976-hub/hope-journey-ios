import 'package:material_ui/material_ui.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import 'partner_home.dart';
import 'partner_profile.dart';
import 'partner_work.dart';

/// Root shell for association / hospital / donor accounts.
class PartnerShell extends StatefulWidget {
  final AppState app;
  const PartnerShell({super.key, required this.app});

  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> {
  int _index = 0;

  void _go(int index) {
    if (_index != index) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final donor = app.partnerUser?.isDonor == true;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) => Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            PartnerHomeTab(app: app, onOpenWork: () => _go(1)),
            PartnerWorkTab(app: app),
            PartnerProfileTab(app: app),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          height: 68,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(donor
                  ? Icons.volunteer_activism_outlined
                  : Icons.handshake_outlined),
              selectedIcon: Icon(donor
                  ? Icons.volunteer_activism_rounded
                  : Icons.handshake_rounded),
              label: donor ? 'تبرعاتي' : 'الإحالات والخدمات',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'الملف',
            ),
          ],
        ),
      ),
    );
  }
}

class PartnerStatCard extends StatelessWidget {
  const PartnerStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = kBlue,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
          ],
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: color),
          ),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: mutedStyle(size: 11, color: kMuted2)),
        ],
      ),
    );
  }
}

void showPartnerSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: error ? const Color(0xFF3A1418) : null,
      content: Text(message),
    ),
  );
}
