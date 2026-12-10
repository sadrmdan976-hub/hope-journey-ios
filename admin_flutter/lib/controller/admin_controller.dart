import 'package:flutter/foundation.dart';

import '../api/admin_api.dart';
import '../api/models.dart';
import '../api/report_models.dart';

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
  FinancePayload? finance;
  IntelligencePayload? intelligence;
  ReportPayload? report;

  bool overviewLoading = false;
  bool notificationsLoading = false;
  bool threadsLoading = false;
  bool casesLoading = false;
  bool financeLoading = false;
  bool intelligenceLoading = false;
  bool reportLoading = false;

  String? overviewError;
  String? notificationsError;
  String? threadsError;
  String? casesError;
  String? financeError;
  String? intelligenceError;
  String? reportError;

  int financeYear = DateTime.now().year;
  int intelligenceMonths = 6;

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

  Future<void> refreshFinance({int? year, bool silent = false}) async {
    if (year != null) financeYear = year;
    if (!silent) {
      financeLoading = true;
      financeError = null;
      notifyListeners();
    }
    try {
      finance = await api.finance(year: financeYear);
      financeError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      financeError = error.message;
    } catch (_) {
      financeError = 'تعذّر تحميل بيانات المالية. حاول مجددًا.';
    } finally {
      financeLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshIntelligence({int? months, bool silent = false}) async {
    if (months != null) intelligenceMonths = months;
    if (!silent) {
      intelligenceLoading = true;
      intelligenceError = null;
      notifyListeners();
    }
    try {
      intelligence = await api.intelligence(months: intelligenceMonths);
      intelligenceError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      intelligenceError = error.message;
    } catch (_) {
      intelligenceError = 'تعذّر تحميل تحليلات Hope Intelligence.';
    } finally {
      intelligenceLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshReport({
    String from = '',
    String to = '',
    String kind = '',
    String status = '',
    String priority = '',
    String query = '',
    bool silent = false,
  }) async {
    if (!silent) {
      reportLoading = true;
      reportError = null;
      notifyListeners();
    }
    try {
      report = await api.requestReport(
        from: from,
        to: to,
        kind: kind,
        status: status,
        priority: priority,
        query: query,
      );
      reportError = null;
    } on AdminApiException catch (error) {
      _notifyAuth(error);
      reportError = error.message;
    } catch (_) {
      reportError = 'تعذّر توليد التقرير. حاول مجددًا.';
    } finally {
      reportLoading = false;
      notifyListeners();
    }
  }

  Future<void> partnerAction(int id, String action, {String note = ''}) async {
    await api.partnerAction(id, action, note: note);
    await refreshOverview(silent: true);
    await refreshNotifications(silent: true);
  }

  Future<void> createPartnerAccount({
    required String role,
    required String name,
    required String username,
    required String password,
    String org = '',
    String city = '',
    String phone = '',
    String email = '',
  }) async {
    await api.createUser(
      role: role,
      name: name,
      username: username,
      password: password,
      org: org,
      city: city,
      phone: phone,
      email: email,
    );
    await refreshOverview(silent: true);
  }

  Future<void> setUserStatus(int id, String status) async {
    await api.setUserStatus(id, status);
    await refreshOverview(silent: true);
  }

  Future<void> setUserPassword(int id, String password) async {
    await api.setUserPassword(id, password);
  }

  Future<void> registerDonation({
    int? donorUserId,
    required String donorName,
    String donorPhone = '',
    String requestId = '',
    required String amount,
    required String donatedAt,
    required String supportingDocument,
    String notes = '',
  }) async {
    await api.createDonation(
      donorUserId: donorUserId,
      donorName: donorName,
      donorPhone: donorPhone,
      requestId: requestId,
      amount: amount,
      donatedAt: donatedAt,
      supportingDocument: supportingDocument,
      notes: notes,
    );
    await refreshOverview(silent: true);
  }

  Future<void> cancelDonation(int id, String reason) async {
    await api.cancelDonation(id, reason);
    await refreshOverview(silent: true);
  }

  Future<void> issueReceipt(int id, {String reason = ''}) async {
    await api.donationReceipt(id, 'issue', reason: reason);
    await refreshOverview(silent: true);
  }

  Future<void> voidReceipt(int id, String reason) async {
    await api.donationReceipt(id, 'void', reason: reason);
    await refreshOverview(silent: true);
  }

  Future<void> referRequest(String id, int userId, String note) async {
    await api.referRequest(id, userId, note);
    await refreshOverview(silent: true);
    await refreshThreads(silent: true);
  }

  Future<void> updateNeed({
    required String requestId,
    required String title,
    required String description,
    required String target,
    required bool published,
  }) async {
    await api.updateNeed(
      requestId: requestId,
      title: title,
      description: description,
      target: target,
      published: published,
    );
    await refreshOverview(silent: true);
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
      overview = overview!.copyWith(unreadNotifications: 0);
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
