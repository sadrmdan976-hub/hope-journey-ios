import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AdminBootstrap());
}

class AdminBootstrap extends StatefulWidget {
  const AdminBootstrap({super.key});

  @override
  State<AdminBootstrap> createState() => _AdminBootstrapState();
}

class _AdminBootstrapState extends State<AdminBootstrap> {
  final _store = AdminStore();
  AdminConfig? _config;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await _store.load();
    if (!mounted) return;
    setState(() => _config = loaded);
  }

  Future<void> _update(AdminConfig config) async {
    await _store.save(config);
    if (!mounted) return;
    setState(() => _config = config);
  }

  Future<void> _unlink() async {
    await _store.clear();
    if (!mounted) return;
    setState(
      () => _config = const AdminConfig(
        baseUrl: kDefaultAdminBaseUrl,
        entryToken: '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Color(0xFF081422),
          body: Center(
            child: CircularProgressIndicator(color: Color(0xFF4CC7A5)),
          ),
        ),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HOPE JOURNEY — Admin',
      theme: _theme(),
      home: config.ready
          ? AdminWebScreen(
              key: ValueKey('${config.baseUrl}|${config.entryToken}'),
              config: config,
              onChanged: _update,
              onUnlink: _unlink,
            )
          : SetupScreen(
              config: config,
              onSaved: _update,
              onUnlink: config.entryToken.isEmpty ? null : _unlink,
            ),
    );
  }
}

ThemeData _theme() {
  const accent = Color(0xFF4CC7A5);
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: Brightness.dark,
  ).copyWith(primary: accent, surface: const Color(0xFF0E2033));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF081422),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0D1F31),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF23415B)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF23415B)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: accent, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0A1A2B),
      foregroundColor: Color(0xFFEAF2FA),
      elevation: 0,
      centerTitle: false,
    ),
  );
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.config,
    required this.onSaved,
    this.onUnlink,
  });

  final AdminConfig config;
  final Future<void> Function(AdminConfig) onSaved;
  final Future<void> Function()? onUnlink;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _token = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  int _taps = 0;
  Timer? _tapTimer;

  @override
  void dispose() {
    _token.dispose();
    _tapTimer?.cancel();
    super.dispose();
  }

  void _tapLogo() {
    _tapTimer?.cancel();
    _taps++;
    _tapTimer = Timer(const Duration(seconds: 3), () => _taps = 0);
    if (_taps >= 7) {
      _taps = 0;
      _tapTimer?.cancel();
      _openOwnerDialog();
    }
  }

  Future<void> _openOwnerDialog() async {
    final updated = await showOwnerConfigDialog(
      context,
      initial: widget.config,
      requireToken: false,
    );
    if (updated != null) {
      await widget.onSaved(updated);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSaved(
        widget.config.copyWith(entryToken: _token.text.trim()),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'تعذّر حفظ الإعداد على هذا الجهاز.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D2236), Color(0xFF081422)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tapLogo,
                        child: const Center(child: AdminLogo()),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'إدارة رحلة أمل',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF4CC7A5),
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'HOPE JOURNEY — OWNER CONSOLE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF6E8AA5),
                          fontSize: 10.5,
                          letterSpacing: 2.2,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0C1D2E).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF1C3A54)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'ربط جهاز المالك',
                              style: TextStyle(
                                color: Color(0xFFEAF2FA),
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'أدخل رمز دخول الإدارة الخاص بالمنظومة. يُحفظ هذا الرمز '
                              'مشفّرًا داخل Keychain على هذا الجهاز فقط، ثم تظهر شاشة '
                              'رمز الإدارة المعتادة.',
                              style: TextStyle(
                                color: Color(0xFF8FA6BC),
                                fontSize: 12.5,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _token,
                              obscureText: _obscure,
                              enabled: !_busy,
                              textDirection: TextDirection.ltr,
                              autofillHints: const [AutofillHints.password],
                              decoration: InputDecoration(
                                labelText: 'رمز دخول الإدارة',
                                hintText: '••••••••',
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: const Color(0xFF6E8AA5),
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  (value == null || value.trim().length < 8)
                                  ? 'أدخل رمز الدخول كاملًا'
                                  : null,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  color: Color(0xFFFF7B83),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('حفظ وفتح المنظومة'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'للمالك فقط · لا يظهر عنوان الخادم في هذا التطبيق',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF5D7690),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminLogo extends StatelessWidget {
  const AdminLogo({super.key, this.size = 78});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4CC7A5), Color(0xFF1F7F70)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CC7A5).withValues(alpha: 0.25),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(
        Icons.admin_panel_settings_rounded,
        color: const Color(0xFF06221D),
        size: size * 0.5,
      ),
    );
  }
}

class AdminWebScreen extends StatefulWidget {
  const AdminWebScreen({
    super.key,
    required this.config,
    required this.onChanged,
    required this.onUnlink,
  });

  final AdminConfig config;
  final Future<void> Function(AdminConfig) onChanged;
  final Future<void> Function() onUnlink;

  @override
  State<AdminWebScreen> createState() => _AdminWebScreenState();
}

class _AdminWebScreenState extends State<AdminWebScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _loading = true;
  String? _error;
  int _taps = 0;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF081422))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null || !isAllowedAdminUrl(uri, widget.config.baseUrl)) {
              _showMessage('تم منع رابط خارج نطاق المنظومة.');
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onProgress: (value) {
            if (!mounted) return;
            setState(() => _progress = value / 100);
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
            setState(() {
              _loading = false;
              _error =
                  'تعذّر الوصول إلى المنظومة. تأكد أن الخادم شغّال '
                  'وأن اتصال الإنترنت مستقر.';
            });
          },
        ),
      )
      ..loadRequest(widget.config.entryUri);
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _tapTitle() {
    _tapTimer?.cancel();
    _taps++;
    _tapTimer = Timer(const Duration(seconds: 3), () => _taps = 0);
    if (_taps >= 7) {
      _taps = 0;
      _tapTimer?.cancel();
      _openOwnerDialog();
    }
  }

  Future<void> _openOwnerDialog() async {
    final updated = await showOwnerConfigDialog(
      context,
      initial: widget.config,
      requireToken: true,
      allowUnlink: true,
    );
    if (updated == null) return;
    if (updated.entryToken.isEmpty) {
      await widget.onUnlink();
      return;
    }
    await widget.onChanged(updated);
  }

  Future<void> _logout() async {
    await WebViewCookieManager().clearCookies();
    if (!mounted) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    await _controller.loadRequest(widget.config.entryUri);
    _showMessage('تم تسجيل الخروج وإعادة فتح شاشة الدخول.');
  }

  Future<void> _reload() async {
    setState(() => _error = null);
    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 10,
        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tapTitle,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdminLogo(size: 32),
              SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'لوحة الإدارة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'رحلة أمل — للمالك',
                    style: TextStyle(fontSize: 10.5, color: Color(0xFF7D93A8)),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        bottom: _loading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(
                  value: _progress > 0 && _progress < 1 ? _progress : null,
                  minHeight: 2,
                  backgroundColor: const Color(0xFF10283D),
                  color: const Color(0xFF4CC7A5),
                ),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_error != null)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0xFF081422),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: Color(0xFF6E8AA5),
                            size: 52,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFB9CBDD),
                              fontSize: 13.5,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 18),
                          OutlinedButton.icon(
                            onPressed: _reload,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<AdminConfig?> showOwnerConfigDialog(
  BuildContext context, {
  required AdminConfig initial,
  required bool requireToken,
  bool allowUnlink = false,
}) async {
  final url = TextEditingController(text: initial.baseUrl);
  final token = TextEditingController(text: initial.entryToken);
  var obscure = true;
  var busy = false;
  String? error;

  final result = await showDialog<AdminConfig>(
    context: context,
    barrierDismissible: !busy,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        backgroundColor: const Color(0xFF0E2033),
        title: const Text('إعداد المالك'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'هذه الشاشة للمالك فقط. يُحفظ العنوان والرمز مشفّرين على '
                'الجهاز ولا يظهران في واجهة الاستخدام.',
                style: TextStyle(
                  color: Color(0xFF8FA6BC),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: url,
                enabled: !busy,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'Backend URL',
                  hintText: 'https://example.trycloudflare.com',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: token,
                enabled: !busy,
                obscureText: obscure,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: 'Admin entry token',
                  isDense: true,
                  suffixIcon: IconButton(
                    onPressed: () => setDialogState(() => obscure = !obscure),
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: const Color(0xFF6E8AA5),
                    ),
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error!,
                  style: const TextStyle(
                    color: Color(0xFFFF7B83),
                    fontSize: 12,
                  ),
                ),
              ],
              if (allowUnlink) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: busy
                      ? null
                      : () =>
                            Navigator.of(dialogContext)
                                .pop(initial.copyWith(entryToken: '')),
                  child: const Text(
                    'إلغاء ربط هذا الجهاز',
                    style: TextStyle(color: Color(0xFFFF9AA0)),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final normalized = normalizeBaseUrl(url.text);
                    final entered = token.text.trim();
                    if (normalized == null) {
                      setDialogState(
                        () => error = 'أدخل عنوان HTTPS صالحًا بدون مسار.',
                      );
                      return;
                    }
                    if (requireToken && entered.length < 8) {
                      setDialogState(
                        () => error = 'رمز دخول الإدارة غير صالح.',
                      );
                      return;
                    }
                    setDialogState(() {
                      busy = true;
                      error = null;
                    });
                    Navigator.of(dialogContext).pop(
                      AdminConfig(baseUrl: normalized, entryToken: entered),
                    );
                  },
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('حفظ'),
          ),
        ],
      ),
    ),
  );

  url.dispose();
  token.dispose();
  return result;
}
