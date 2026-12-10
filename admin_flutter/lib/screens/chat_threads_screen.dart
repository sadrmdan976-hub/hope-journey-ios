import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'chat_thread_screen.dart';

class ChatThreadsScreen extends StatefulWidget {
  const ChatThreadsScreen({
    super.key,
    required this.controller,
    this.initialFilter,
  });

  final AdminController controller;
  final String? initialFilter;

  @override
  State<ChatThreadsScreen> createState() => _ChatThreadsScreenState();
}

class _ChatThreadsScreenState extends State<ChatThreadsScreen> {
  String _query = '';
  late String _filter = widget.initialFilter ?? 'all';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final all = widget.controller.threads;
        final query = _query.trim().toLowerCase();
        final threads = all.where((t) {
          if (_filter == 'unread' && t.unread == 0) return false;
          if (_filter == 'patients' && t.role != 'patient') return false;
          if (query.isEmpty) return true;
          return [t.name, t.phone, t.city, t.lastBody]
              .join(' ')
              .toLowerCase()
              .contains(query);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'ابحث في المحادثات…',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _filterChip('الكل', 'all'),
                  _filterChip('غير مقروء', 'unread'),
                  _filterChip('المرضى', 'patients'),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: RefreshIndicator(
                color: kAdminAccent,
                backgroundColor: kAdminSurface,
                onRefresh: () => widget.controller.refreshThreads(silent: true),
                child: _body(threads, all.isEmpty),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        selectedColor: kAdminAccent.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          color: selected ? kAdminAccent : kAdminMuted,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
        showCheckmark: false,
        side: BorderSide(color: selected ? kAdminAccent.withValues(alpha: 0.5) : kAdminLine),
      ),
    );
  }

  Widget _body(List<ChatThread> threads, bool noDataAtAll) {
    if (widget.controller.threadsLoading && widget.controller.threads.isEmpty) {
      return const LoadingList();
    }
    if (widget.controller.threadsError != null && widget.controller.threads.isEmpty) {
      return ErrorState(
        message: widget.controller.threadsError!,
        onRetry: () => widget.controller.refreshThreads(),
      );
    }
    if (noDataAtAll) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.forum_outlined,
            title: 'لا توجد محادثات بعد',
            description: 'ستظهر هنا محادثات المرضى والأطباء مع فريق المنظومة.',
          ),
        ],
      );
    }
    if (threads.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'لا نتائج',
            description: 'جرّب تغيير كلمة البحث أو الفلتر.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: threads.length,
      itemBuilder: (context, index) {
        final thread = threads[index];
        return AdminCard(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          onTap: () => _open(thread),
          child: Row(
            children: [
              Avatar(
                name: thread.name,
                size: 46,
                color: thread.role == 'patient' ? kAdminAccent : kAdminInfo,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            thread.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          formatTimeAgo(thread.lastAt),
                          style: const TextStyle(fontSize: 10, color: kAdminMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(left: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: kAdminSurface2,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            thread.kind.isNotEmpty
                                ? thread.kind
                                : (thread.role == 'patient' ? 'مريض' : 'جهة'),
                            style: const TextStyle(fontSize: 8.5, color: kAdminMuted),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            thread.userTyping
                                ? 'يكتب الآن…'
                                : (thread.lastSender == 'admin'
                                      ? 'أنت: ${thread.lastBody}'
                                      : thread.lastBody),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: thread.userTyping ? kAdminAccent : kAdminMuted,
                            ),
                          ),
                        ),
                        if (thread.unread > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            constraints: const BoxConstraints(minWidth: 18),
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: kAdminAccent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${thread.unread}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF06221D),
                              ),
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
      },
    );
  }

  Future<void> _open(ChatThread thread) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadScreen(
          controller: widget.controller,
          thread: thread,
        ),
      ),
    );
    if (mounted) await widget.controller.refreshThreads(silent: true);
  }
}
