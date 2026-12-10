import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'api/admin_api.dart';
import 'config.dart';
import 'screens/change_pin_screen.dart';
import 'screens/login_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/shell_screen.dart';
import 'theme.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AdminHost(store: AdminStore()));
}

enum _Phase { booting, setup, login, mustChange, shell }

class AdminHost extends StatefulWidget {
  const AdminHost({super.key, required this.store});

  final AdminStore store;

  @override
  State<AdminHost> createState() => _AdminHostState();
}

class _AdminHostState extends State<AdminHost> {
  AdminConfig? _config;
  AdminApiClient? _api;
  _Phase _phase = _Phase.booting;
  String? _loginNotice;
  String _currentPin = '';

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final config = await widget.store.load();
    if (!mounted) return;
    if (!config.ready) {
      setState(() {
        _config = config;
        _phase = _Phase.setup;
      });
      return;
    }
    await _startSession(config, allowRestore: true);
  }

  /// Creates a fresh client, plants the gateway cookie, then revalidates a
  /// stored owner session. Any failure falls back to the PIN screen instead of
  /// blocking the app.
  Future<void> _startSession(
    AdminConfig config, {
    required bool allowRestore,
    String? notice,
  }) async {
    final api = AdminApiClient(config: config);
    StoredAdminSession? stored;
    if (allowRestore) {
      stored = await widget.store.loadSession();
      if (stored != null) api.adoptSession(stored);
    }

    String? gatewayError;
    try {
      await api.enter();
    } on AdminApiException catch (error) {
      gatewayError = error.message;
    } catch (_) {
      gatewayError = 'تعذّر الوصول إلى الخادم. تحقّق من الاتصال ثم أعد المحاولة.';
    }

    var restored = false;
    if (stored != null) {
      try {
        restored = await api.restore();
      } catch (_) {
        restored = false;
      }
    }
    if (!mounted) return;

    if (restored) {
      await widget.store.saveSession(api.session);
      if (!mounted) return;
      _enterShell(config, api);
      return;
    }

    if (stored != null) await widget.store.clearSession();
    if (!mounted) return;
    setState(() {
      _config = config;
      _api = api;
      _loginNotice = notice ?? gatewayError;
      _phase = _Phase.login;
    });
  }

  void _enterShell(AdminConfig config, AdminApiClient api) {
    setState(() {
      _config = config;
      _api = api;
      _loginNotice = null;
      _currentPin = '';
      _phase = _Phase.shell;
    });
  }

  Future<AdminLoginResult> _login(String pin) async {
    final api = _api;
    if (api == null) {
      throw const AdminApiException(
        'لم يُفتح اتصال بالخادم. أعد تشغيل التطبيق ثم حاول.',
        kind: 'auth',
      );
    }
    _currentPin = pin;
    await api.enter();
    final result = await api.login(pin);
    await widget.store.saveSession(api.session);
    return result;
  }

  Future<void> _afterLogin(AdminLoginResult result) async {
    if (!mounted) return;
    if (result.mustChange) {
      setState(() => _phase = _Phase.mustChange);
      return;
    }
    _enterShell(_config!, _api!);
  }

  Future<void> _pinChanged() async {
    final api = _api!;
    await widget.store.saveSession(api.session);
    if (!mounted) return;
    _enterShell(_config!, api);
  }

  Future<void> _saveSetup(AdminConfig config) async {
    await widget.store.save(config);
    if (!mounted) return;
    await _startSession(config, allowRestore: false);
  }

  Future<void> _applyOwnerConfig(AdminConfig config) async {
    await widget.store.save(config);
    await widget.store.clearSession();
    if (!mounted) return;
    await _startSession(config, allowRestore: false);
  }

  Future<void> _unlink() async {
    await widget.store.clear();
    if (!mounted) return;
    setState(() {
      _config = const AdminConfig(baseUrl: kDefaultAdminBaseUrl, entryToken: '');
      _api = null;
      _loginNotice = null;
      _phase = _Phase.setup;
    });
  }

  Future<void> _logout() async {
    final api = _api;
    if (api != null) {
      await api.logout();
    }
    await widget.store.clearSession();
    if (!mounted) return;
    final config = _config;
    if (config == null || !config.ready) {
      setState(() {
        _api = null;
        _phase = _Phase.setup;
      });
      return;
    }
    await _startSession(config, allowRestore: false);
  }

  Future<void> _sessionExpired() async {
    final api = _api;
    api?.clearSession();
    await widget.store.clearSession();
    if (!mounted) return;
    if (_phase == _Phase.login) return;
    setState(() {
      _loginNotice = 'انتهت جلسة الإدارة على الخادم. سجّل الدخول من جديد.';
      _phase = _Phase.login;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HOPE Admin',
      debugShowCheckedModeBanner: false,
      theme: buildAdminTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _home(),
    );
  }

  Widget _home() {
    switch (_phase) {
      case _Phase.booting:
        return const _AdminSplash();
      case _Phase.setup:
        final config =
            _config ??
            const AdminConfig(baseUrl: kDefaultAdminBaseUrl, entryToken: '');
        return SetupScreen(
          config: config,
          onSaved: _saveSetup,
          onUnlink: _unlink,
        );
      case _Phase.login:
        final config = _config;
        if (config == null) return const _AdminSplash();
        return LoginScreen(
          key: ValueKey('login-${_loginNotice ?? ''}'),
          config: config,
          initialError: _loginNotice,
          onLogin: _login,
          onLoggedIn: _afterLogin,
          onOwnerConfig: _applyOwnerConfig,
          onUnlink: _unlink,
        );
      case _Phase.mustChange:
        final api = _api;
        if (api == null) return const _AdminSplash();
        return ChangePinScreen(
          api: api,
          currentPin: _currentPin,
          onChanged: _pinChanged,
          onLogout: _logout,
        );
      case _Phase.shell:
        final api = _api;
        if (api == null) return const _AdminSplash();
        return ShellScreen(
          key: ValueKey(api),
          api: api,
          onLogout: _logout,
          onSessionExpired: _sessionExpired,
        );
    }
  }
}

class _AdminSplash extends StatelessWidget {
  const _AdminSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminLogo(size: 82),
            SizedBox(height: 20),
            Text(
              'إدارة رحلة أمل',
              style: TextStyle(
                color: kAdminText,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'جارٍ تجهيز جلسة المالك…',
              style: TextStyle(color: kAdminMuted, fontSize: 12),
            ),
            SizedBox(height: 22),
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(color: kAdminAccent, strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}
