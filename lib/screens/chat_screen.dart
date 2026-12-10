import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ChatScreen extends StatefulWidget {
  final AppState app;
  final bool active;
  const ChatScreen({super.key, required this.app, this.active = true});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ChatMessage>[];
  final _ids = <int>{};
  Timer? _timer;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  int _maxId = 0;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _start();
    } else if (!widget.active && oldWidget.active) {
      _stop();
    }
  }

  void _start() {
    widget.app.chatOpen = true;
    _timer?.cancel();
    _load(initial: _messages.isEmpty);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    widget.app.chatOpen = false;
    widget.app.refreshUnread();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.app.chatOpen = false;
    widget.app.refreshUnread();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    try {
      final data = await widget.app.api.chatMessages(after: _maxId);
      final list = data['messages'];
      var added = false;
      if (list is List) {
        for (final raw in list) {
          if (raw is! Map) continue;
          final m = ChatMessage.fromJson(Map<String, dynamic>.from(raw));
          if (m.id <= 0 || !_ids.add(m.id)) continue;
          _messages.add(m);
          added = true;
          if (m.id > _maxId) _maxId = m.id;
        }
        _messages.sort((a, b) => a.id.compareTo(b.id));
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
      });
      if (added || initial) {
        _jumpToBottom();
        await widget.app.markChatRead(_maxId);
      }
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted && initial) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted && initial) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تحميل المحادثة — تحقق من الاتصال.';
        });
      }
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final data = await widget.app.api.sendChat(text);
      final raw = data['message'];
      if (raw is Map) {
        final m = ChatMessage.fromJson(Map<String, dynamic>.from(raw));
        if (m.id > 0 && _ids.add(m.id)) {
          _messages.add(m);
          if (m.id > _maxId) _maxId = m.id;
        }
      }
      _input.clear();
      if (!mounted) return;
      setState(() => _sending = false);
      _jumpToBottom();
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) {
        setState(() {
          _sending = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = 'تعذّر إرسال الرسالة — تحقق من الاتصال.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const PageHeader(
            title: 'الدردشة مع الإدارة',
            subtitle: 'فريق رحلة أمل — نرد عليك في أقرب وقت',
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: hopeCardDecoration(radius: 18),
              clipBehavior: Clip.antiAlias,
              child: Container(
                color: kBgSoft.withValues(alpha: 0.55),
                child: _loading
                    ? const LoadingBody()
                    : _messages.isEmpty
                        ? const EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'ابدأ المحادثة',
                            message: 'اكتب رسالتك لفريق الإدارة — استفسار عن حالتك أو مستنداتك.',
                          )
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                            itemCount: _messages.length,
                            itemBuilder: (context, i) {
                              final m = _messages[i];
                              final prev = i > 0 ? _messages[i - 1] : null;
                              final showDay = prev == null ||
                                  _day(m.createdAt) != _day(prev.createdAt);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (showDay) _dayChip(m.createdAt),
                                  _bubble(m),
                                ],
                              );
                            },
                          ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: kDanger, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(color: kDanger, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'اكتب رسالتك…',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: FilledButton(
                        onPressed: _sending ? null : _send,
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(50, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _sending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final admin = m.isAdmin;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            admin ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: [
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.72),
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
              decoration: BoxDecoration(
                color: admin ? kCard : kBlueStrong,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(14),
                  topRight: const Radius.circular(14),
                  bottomLeft: Radius.circular(admin ? 4 : 14),
                  bottomRight: Radius.circular(admin ? 14 : 4),
                ),
                border: admin ? Border.all(color: kLine) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (admin)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        m.adminName.isEmpty ? 'الإدارة المركزية' : m.adminName,
                        style: const TextStyle(
                            color: kBlue, fontSize: 10.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  Text(
                    m.body,
                    style: TextStyle(
                      color: admin ? kText : Colors.white,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Align(
                    alignment: AlignmentDirectional.bottomEnd,
                    child: Text(
                      _time(m.createdAt),
                      style: TextStyle(
                        color: admin ? kMuted2 : Colors.white.withValues(alpha: 0.7),
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(String iso) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kLine),
          ),
          child: Text(_day(iso),
              style: const TextStyle(color: kMuted2, fontSize: 10.5)),
        ),
      ),
    );
  }

  static String _day(String iso) {
    if (iso.length >= 10) return iso.substring(0, 10);
    return iso;
  }

  static String _time(String iso) {
    if (iso.length >= 16) return iso.substring(11, 16);
    return '';
  }
}
