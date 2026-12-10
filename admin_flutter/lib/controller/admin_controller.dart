import 'package:flutter/foundation.dart';

import '../api/admin_api.dart';
import '../api/models.dart';

/// Shared, read-mostly state for the owner shell. Each section reloads
/// independently so a slow chat request never blocks the overview.
class AdminController extends ChangeNotifier {
  AdminController({required this.api, this.onAuthExpired});

  final AdminApiClient api;
  final VoidCallback? onAuthExpired;

  AdminOverview? overview;
  NotificationFeed? notifications;
  List<ChatThread> threads = const [];
  List<CaseSummary> cases = const [];

  bool overviewLoading = false;
  bool notificationsLoading = false;
  bool threadsLoading = false;
  bool casesLoading = false;

  String? overviewError;
  String? notificationsError;
  String? threadsError;
  String? casesError;

  bool _authNotified = false;

  int get unreadChats => threads.fold(0, (sum, t) => sum + t.unread);
  int get unreadNotifications =>
      notifications?.unread ?? overview?.unreadNotifications ?? 0;

  void _notifyAuth(AdminApiException error) {
    if (!error.isAuth || _authNotified) return;
    _authNotified = true;
    onAuthExpired?.call();
  }

  Future<void> loadAll() async {
    await Future.wait([
      refreshOverview(),
      refreshThreads(),
      refreshNotifications(),
      refreshCases(),
    ]);
  }

  Future<void> refreshOverview({bool silent = false}) async {
    if (!silent) {
      overviewLoading = true;
      overviewError = null;
      notifyListeners();
    }
    try {
      overview = await api.overview();
      overviewError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      overviewError = error.message;
    } catch (_) {
      overviewError = 'تعذّر تحميل نظرة عامة. حاول مجددًا.';
    } finally {
      overviewLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshThreads({bool silent = false}) async {
    if (!silent) {
      threadsLoading = true;
      threadsError = null;
      notifyListeners();
    }
    try {
      threads = await api.chatThreads();
      threadsError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      threadsError = error.message;
    } catch (_) {
      threadsError = 'تعذّر تحميل المحادثات. حاول مجددًا.';
    } finally {
      threadsLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshNotifications({bool silent = false}) async {
    if (!silent) {
      notificationsLoading = true;
      notificationsError = null;
      notifyListeners();
    }
    try {
      notifications = await api.notifications();
      notificationsError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      notificationsError = error.message;
    } catch (_) {
      notificationsError = 'تعذّر تحميل الإشعارات. حاول مجددًا.';
    } finally {
      notificationsLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCases({bool silent = false}) async {
    if (!silent) {
      casesLoading = true;
      casesError = null;
      notifyListeners();
    }
    try {
      cases = await api.cases();
      casesError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      casesError = error.message;
    } catch (_) {
      casesError = 'تعذّر تحميل ملفات الحالات. حاول مجددًا.';
    } finally {
      casesLoading = false;
      notifyListeners();
    }
  }

  Future<void> setRequestStatus(String id, String status) async {
    await api.setRequestStatus(id, status);
    await refreshOverview(silent: true);
    await refreshThreads(silent: true);
  }

  Future<void> reviewDocument(
    int documentId,
    String status, {
    String reason = '',
  }) async {
    await api.reviewDocument(documentId, status, reason: reason);
    await refreshCases(silent: true);
  }

  Future<void> markNotificationRead(int id) async {
    final unread = await api.markNotificationsRead(id: id);
    final current = notifications;
    if (current != null) {
      notifications = NotificationFeed(
        items: current.items
            .map((n) => n.id == id
                ? AdminNotification(
                    id: n.id,
                    kind: n.kind,
                    title: n.title,
                    body: n.body,
                    refType: n.refType,
                    refId: n.refId,
                    read: true,
                    createdAt: n.createdAt,
                  )
                : n)
            .toList(),
        unread: unread,
      );
    }
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    await api.markNotificationsRead();
    final current = notifications;
    if (current != null) {
      notifications = NotificationFeed(
        items: current.items
            .map((n) => AdminNotification(
                  id: n.id,
                  kind: n.kind,
                  title: n.title,
                  body: n.body,
                  refType: n.refType,
                  refId: n.refId,
                  read: true,
                  createdAt: n.createdAt,
                ))
            .toList(),
        unread: 0,
      );
    }
    if (overview != null) {
      overview = AdminOverview(
        stats: overview!.stats,
        requests: overview!.requests,
        patients: overview!.patients,
        unreadNotifications: 0,
        serverTime: overview!.serverTime,
      );
    }
    notifyListeners();
  }

  Future<void> refreshThreadAfterRead(ChatThread thread) async {
    await refreshThreads(silent: true);
    await refreshOverview(silent: true);
  }

  @override
  void dispose() {
    api.clearSession();
    super.dispose();
  }
}
