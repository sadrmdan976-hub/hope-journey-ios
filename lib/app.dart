import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'screens/login_screen.dart';
import 'screens/partner/partner_shell.dart';
import 'screens/shell_screen.dart';
import 'services/app_state.dart';
import 'theme.dart';
import 'widgets/common.dart';

class HopeApp extends StatefulWidget {
  final AppState app;
  const HopeApp({super.key, required this.app});

  @override
  State<HopeApp> createState() => _HopeAppState();
}

class _HopeAppState extends State<HopeApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.app.bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.app.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.app,
      builder: (context, _) {
        return MaterialApp(
          title: 'رحلة أمل',
          debugShowCheckedModeBanner: false,
          theme: buildHopeTheme(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _root(widget.app),
        );
      },
    );
  }

  Widget _root(AppState app) {
    switch (app.status) {
      case AuthStatus.loading:
        return const _Splash();
      case AuthStatus.loggedOut:
        return LoginScreen(app: app);
      case AuthStatus.loggedIn:
        return app.accountKind == AccountKind.partner
            ? PartnerShell(app: app)
            : ShellScreen(app: app);
    }
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HopeLogo(size: 86),
            SizedBox(height: 22),
            Text('رحلة أمل',
                style: TextStyle(
                    color: kBlue, fontSize: 26, fontWeight: FontWeight.w800)),
            SizedBox(height: 6),
            Text('جارٍ تجهيز رحلتك…',
                style: TextStyle(color: kMuted2, fontSize: 12.5)),
            SizedBox(height: 24),
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(color: kBlue, strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}
