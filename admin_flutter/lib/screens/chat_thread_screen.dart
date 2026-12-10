import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.controller,
    required this.thread,
  });

  final AdminController controller;
  final ChatThread thread;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _composer = TextEditingController();
  final _focus = FocusNode();

  List<ChatMessage> _messages = const [];
  Timer? _timer;
  bool _loading = true;
  bool _sending = false;
  bool _typing = false;
  String? _error;
  int _lastId = 0;
  int _readUpto = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 7), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _composer.dispose();
    _focus.dispose();
    unawaited(widget.controller.refreshThreads(silent: true));
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final page = await widget.controller.api.chatMessages(widget.thread);
      if (!mounted) return;
      setState(() {
        _messages = page.messages;
        _typing = page.userTyping;
        _lastId = page.messages.isEmpty ? 0 : page.messages.last.id;
        _loading = false;
        _error = null;
      });
      await _markRead();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _poll() async {
    if (_sending || _loading) return;
    try {
      final page = await widget.controller.api.chatMessages(
        widget.thread,
        after: _lastId,
      );
      if (!mounted) return;
      if (page.messages.isEmpty) {
        if (_typing != page.userTyping) setState(() => _typing = page.userTyping);
        return;
      }
      setState(() {
        _messages = [..._messages, ...page.messages];
        _lastId = page.messages.last.id;
        _typing = page.userTyping;
        _error = null;
      });
      await _markRead();
    } catch (_) {
      // Polling failures stay silent; the composer still works and the next
      // tick retries.
    }
  }

  Future<void> _markRead() async {
    final last = _lastId;
    if (last == 0 || last == _readUpto) return;
    _readUpto = last;
    try {
      await widget.controller.api.markChatRead(widget.thread, last);
    } catch (_) {
      _readUpto = 0;
    }
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final message = await widget.controller.api.sendChatMessage(widget.thread, text);
      if (!mounted) return;
      _composer.clear();
      setState(() {
        _messages = [..._messages, message];
        _lastId = message.id > _lastId ? message.id : _lastId;
        _sending = false;
      });
      _focus.requestFocus();
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Avatar(
              name: widget.thread.name,
              size: 36,
              color: widget.thread.role == 'patient' ? kAdminAccent : kAdminInfo,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.thread.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _typing
                        ? 'يكتب الآن…'
                        : widget.thread.role == 'patient'
                        ? 'محادثة مريض'
                        : (widget.thread.kind.isNotEmpty
                              ? 'محادثة ${widget.thread.kind}'
                              : 'محادثة جهة'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: _typing ? kAdminAccent : kAdminMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _messageArea()),
          _composerBar(),
        ],
      ),
    );
  }

  Widget _messageArea() {
    if (_loading) return const LoadingList();
    if (_error != null && _messages.isEmpty) {
      return ErrorState(
        message: _error!,
        onRetry: () {
          setState(() {
            _loading = true;
            _error = null;
          });
          _load();
        },
      );
    }
    if (_messages.isEmpty) {
      return const EmptyState(
        icon: Icons.waving_hand_outlined,
        title: 'ابدأ المحادثة',
        description: 'اكتب أول رسالة للتواصل مع هذا الشخص.',
      );
    }
    final reversed = _messages.reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      itemCount: reversed.length + (_typing ? 1 : 0),
      itemBuilder: (context, index) {
        if (_typing && index == 0) {
          return const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              child: _TypingBubble(),
            ),
          );
        }
        final message = reversed[_typing ? index - 1 : index];
        return _MessageBubble(message: message);
      },
    );
  }

  Widget _composerBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0A1A2B),
        border: Border(top: BorderSide(color: kAdminLine)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _composer,
                focusNode: _focus,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: 'اكتب رسالتك…',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 46,
              height: 46,
              child: FilledButton(
                onPressed: _sending ? null : _send,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(46, 46),
                  shape: const CircleBorder(),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06221D)),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromAdmin;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFF17564C) : kAdminSurface2,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(mine ? 14 : 4),
            bottomRight: Radius.circular(mine ? 4 : 14),
          ),
          border: Border.all(
            color: mine
                ? kAdminAccent.withValues(alpha: 0.35)
                : kAdminLine.withValues(alpha: 0.7),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.body,
              style: const TextStyle(fontSize: 13, height: 1.5, color: kAdminText),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatClock(message.createdAt),
                  style: const TextStyle(fontSize: 9, color: kAdminMuted),
                ),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.readByUser ? Icons.done_all_rounded : Icons.done_rounded,
                    size: 13,
                    color: message.readByUser ? kAdminAccent : kAdminMuted,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: kAdminSurface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kAdminLine),
      ),
      child: const Text(
        'يكتب الآن…',
        style: TextStyle(fontSize: 11, color: kAdminMuted),
      ),
    );
  }
}
