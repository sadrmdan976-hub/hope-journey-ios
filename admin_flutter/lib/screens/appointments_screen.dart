import 'package:material_ui/material_ui.dart';

import '../controller/admin_controller.dart';
import '../theme.dart';
import 'requests_screen.dart';

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المواعيد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'حجوزات المرضى الطبية ومتابعة تأكيدها',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
      ),
      body: RequestsScreen(controller: controller, initialFilter: 1),
    );
  }
}
