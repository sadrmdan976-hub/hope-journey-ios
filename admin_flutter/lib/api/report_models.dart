import 'models.dart';

class FinanceAccount {
  const FinanceAccount({
    required this.code,
    required this.name,
    this.type = '',
    this.parent = '',
    this.active = true,
  });

  factory FinanceAccount.fromJson(Map<String, dynamic> json) => FinanceAccount(
    code: asText(json['code']),
    name: asText(json['name']),
    type: asText(json['type']),
    parent: asText(json['parent']),
    active: json['active'] == null ? true : asBool(json['active']),
  );

  final String code;
  final String name;
  final String type;
  final String parent;
  final bool active;
}

class FinanceFund {
  const FinanceFund({
    required this.id,
    required this.code,
    required this.name,
    this.purpose = '',
    this.restricted = false,
    this.active = true,
    this.balance = 0,
  });

  factory FinanceFund.fromJson(Map<String, dynamic> json) => FinanceFund(
    id: asInt(json['id']),
    code: asText(json['code']),
    name: asText(json['name']),
    purpose: asText(json['purpose']),
    restricted: asBool(json['restricted']),
    active: json['active'] == null ? true : asBool(json['active']),
    balance: asInt(json['balance']),
  );

  final int id;
  final String code;
  final String name;
  final String purpose;
  final bool restricted;
  final bool active;
  final int balance;
}

class FinanceLine {
  const FinanceLine({
    this.account = '',
    this.accountName = '',
    this.fundId = 0,
    this.fundName = '',
    this.debit = 0,
    this.credit = 0,
    this.memo = '',
  });

  factory FinanceLine.fromJson(Map<String, dynamic> json) => FinanceLine(
    account: asText(json['account']),
    accountName: asText(json['accountName']),
    fundId: asInt(json['fundId']),
    fundName: asText(json['fundName']),
    debit: asInt(json['debit']),
    credit: asInt(json['credit']),
    memo: asText(json['memo']),
  );

  final String account;
  final String accountName;
  final int fundId;
  final String fundName;
  final int debit;
  final int credit;
  final String memo;
}

class FinanceJournal {
  const FinanceJournal({
    required this.id,
    this.number = '',
    this.date = '',
    this.memo = '',
    this.sourceType = '',
    this.voided = false,
    this.createdBy = '',
    this.lines = const [],
  });

  factory FinanceJournal.fromJson(Map<String, dynamic> json) => FinanceJournal(
    id: asInt(json['id']),
    number: asText(json['number']),
    date: asText(json['date']),
    memo: asText(json['memo']),
    sourceType: asText(json['sourceType']),
    voided: asBool(json['voided']),
    createdBy: asText(json['createdBy']),
    lines: asMapList(json['lines']).map(FinanceLine.fromJson).toList(),
  );

  final int id;
  final String number;
  final String date;
  final String memo;
  final String sourceType;
  final bool voided;
  final String createdBy;
  final List<FinanceLine> lines;
}

class FinanceBudget {
  const FinanceBudget({
    required this.id,
    this.fundName = '',
    this.accountName = '',
    this.year = 0,
    this.amount = 0,
    this.executed = 0,
    this.note = '',
  });

  factory FinanceBudget.fromJson(Map<String, dynamic> json) => FinanceBudget(
    id: asInt(json['id']),
    fundName: asText(json['fundName']),
    accountName: asText(json['accountName']),
    year: asInt(json['year']),
    amount: asInt(json['amount']),
    executed: asInt(json['executed']),
    note: asText(json['note']),
  );

  final int id;
  final String fundName;
  final String accountName;
  final int year;
  final int amount;
  final int executed;
  final String note;
}

class FinanceAid {
  const FinanceAid({
    required this.id,
    this.number = '',
    this.patientName = '',
    this.requestId = '',
    this.fundName = '',
    this.amount = 0,
    this.date = '',
    this.purpose = '',
    this.status = '',
  });

  factory FinanceAid.fromJson(Map<String, dynamic> json) => FinanceAid(
    id: asInt(json['id']),
    number: asText(json['number']),
    patientName: asText(json['patientName']),
    requestId: asText(json['requestId']),
    fundName: asText(json['fundName']),
    amount: asInt(json['amount']),
    date: asText(json['date']),
    purpose: asText(json['purpose']),
    status: asText(json['status']),
  );

  final int id;
  final String number;
  final String patientName;
  final String requestId;
  final String fundName;
  final int amount;
  final String date;
  final String purpose;
  final String status;
}

class TrialRow {
  const TrialRow({
    this.code = '',
    this.name = '',
    this.type = '',
    this.debit = 0,
    this.credit = 0,
    this.balance = 0,
  });

  factory TrialRow.fromJson(Map<String, dynamic> json) => TrialRow(
    code: asText(json['code']),
    name: asText(json['name']),
    type: asText(json['type']),
    debit: asInt(json['debit']),
    credit: asInt(json['credit']),
    balance: asInt(json['balance']),
  );

  final String code;
  final String name;
  final String type;
  final int debit;
  final int credit;
  final int balance;
}

class FinancePayload {
  const FinancePayload({
    required this.year,
    this.accounts = const [],
    this.funds = const [],
    this.journals = const [],
    this.budgets = const [],
    this.aids = const [],
    this.cash = 0,
    this.income = 0,
    this.expense = 0,
    this.fundTotal = 0,
    this.trial = const [],
  });

  factory FinancePayload.fromJson(Map<String, dynamic> json) {
    final summary = asMap(json['summary']);
    return FinancePayload(
      year: asInt(json['year']),
      accounts: asMapList(json['accounts']).map(FinanceAccount.fromJson).toList(),
      funds: asMapList(json['funds']).map(FinanceFund.fromJson).toList(),
      journals: asMapList(json['journals']).map(FinanceJournal.fromJson).toList(),
      budgets: asMapList(json['budgets']).map(FinanceBudget.fromJson).toList(),
      aids: asMapList(json['aids']).map(FinanceAid.fromJson).toList(),
      cash: asInt(summary['cash']),
      income: asInt(summary['income']),
      expense: asInt(summary['expense']),
      fundTotal: asInt(summary['fundTotal']),
      trial: asMapList(json['trial']).map(TrialRow.fromJson).toList(),
    );
  }

  final int year;
  final List<FinanceAccount> accounts;
  final List<FinanceFund> funds;
  final List<FinanceJournal> journals;
  final List<FinanceBudget> budgets;
  final List<FinanceAid> aids;
  final int cash;
  final int income;
  final int expense;
  final int fundTotal;
  final List<TrialRow> trial;
}

class IntelTotals {
  const IntelTotals({
    this.patients = 0,
    this.requests = 0,
    this.support = 0,
    this.appointments = 0,
    this.open = 0,
    this.done = 0,
    this.cancelled = 0,
    this.urgentOpen = 0,
    this.partners = 0,
    this.unmet = 0,
    this.aidsPaid = 0,
    this.aidsAmount = 0,
  });

  factory IntelTotals.fromJson(Map<String, dynamic> json) => IntelTotals(
    patients: asInt(json['patients']),
    requests: asInt(json['requests']),
    support: asInt(json['support']),
    appointments: asInt(json['appointments']),
    open: asInt(json['open']),
    done: asInt(json['done']),
    cancelled: asInt(json['cancelled']),
    urgentOpen: asInt(json['urgentOpen']),
    partners: asInt(json['partners']),
    unmet: asInt(json['unmet']),
    aidsPaid: asInt(json['aidsPaid']),
    aidsAmount: asInt(json['aidsAmount']),
  );

  final int patients;
  final int requests;
  final int support;
  final int appointments;
  final int open;
  final int done;
  final int cancelled;
  final int urgentOpen;
  final int partners;
  final int unmet;
  final int aidsPaid;
  final int aidsAmount;
}

class IntelNeed {
  const IntelNeed({this.type = '', this.count = 0, this.share = 0});

  factory IntelNeed.fromJson(Map<String, dynamic> json) => IntelNeed(
    type: asText(json['type']),
    count: asInt(json['count']),
    share: asInt(json['share']),
  );

  final String type;
  final int count;
  final int share;
}

class IntelUnmet {
  const IntelUnmet({
    this.id = '',
    this.type = '',
    this.priority = '',
    this.days = 0,
    this.city = '',
    this.description = '',
  });

  factory IntelUnmet.fromJson(Map<String, dynamic> json) => IntelUnmet(
    id: asText(json['id']),
    type: asText(json['type']),
    priority: asText(json['priority']),
    days: asInt(json['days']),
    city: asText(json['city']),
    description: asText(json['description']),
  );

  final String id;
  final String type;
  final String priority;
  final int days;
  final String city;
  final String description;
}

class IntelRegion {
  const IntelRegion({
    this.city = '',
    this.patients = 0,
    this.requests = 0,
    this.done = 0,
    this.open = 0,
    this.providers = 0,
    this.avgHours = 0,
  });

  factory IntelRegion.fromJson(Map<String, dynamic> json) => IntelRegion(
    city: asText(json['city']),
    patients: asInt(json['patients']),
    requests: asInt(json['requests']),
    done: asInt(json['done']),
    open: asInt(json['open']),
    providers: asInt(json['providers']),
    avgHours: asInt(json['avgHours']),
  );

  final String city;
  final int patients;
  final int requests;
  final int done;
  final int open;
  final int providers;
  final int avgHours;
}

class IntelProvider {
  const IntelProvider({
    required this.id,
    this.name = '',
    this.role = '',
    this.city = '',
    this.referrals = 0,
    this.done = 0,
    this.active = 0,
    this.declined = 0,
    this.avgHours = 0,
  });

  factory IntelProvider.fromJson(Map<String, dynamic> json) => IntelProvider(
    id: asInt(json['id']),
    name: asText(json['name']),
    role: asText(json['role']),
    city: asText(json['city']),
    referrals: asInt(json['referrals']),
    done: asInt(json['done']),
    active: asInt(json['active']),
    declined: asInt(json['declined']),
    avgHours: asInt(json['avgHours']),
  );

  final int id;
  final String name;
  final String role;
  final String city;
  final int referrals;
  final int done;
  final int active;
  final int declined;
  final int avgHours;
}

class IntelTrend {
  const IntelTrend({
    this.month = '',
    this.label = '',
    this.created = 0,
    this.done = 0,
  });

  factory IntelTrend.fromJson(Map<String, dynamic> json) => IntelTrend(
    month: asText(json['month']),
    label: asText(json['label']),
    created: asInt(json['created']),
    done: asInt(json['done']),
  );

  final String month;
  final String label;
  final int created;
  final int done;
}

class IntelCancer {
  const IntelCancer({this.label = '', this.count = 0, this.share = 0});

  factory IntelCancer.fromJson(Map<String, dynamic> json) => IntelCancer(
    label: asText(json['label']),
    count: asInt(json['count']),
    share: asInt(json['share']),
  );

  final String label;
  final int count;
  final int share;
}

class IntelligencePayload {
  const IntelligencePayload({
    this.generatedAt = '',
    this.months = 6,
    this.totals = const IntelTotals(),
    this.doneCount = 0,
    this.avgHours = 0,
    this.openOver7 = 0,
    this.needs = const [],
    this.unmet = const [],
    this.regions = const [],
    this.providers = const [],
    this.trend = const [],
    this.cancerTypes = const [],
    this.casesTracked = 0,
    this.insights = const [],
  });

  factory IntelligencePayload.fromJson(Map<String, dynamic> json) {
    final processing = asMap(json['processing']);
    return IntelligencePayload(
      generatedAt: asText(json['generatedAt']),
      months: asInt(json['months'], 6),
      totals: IntelTotals.fromJson(asMap(json['totals'])),
      doneCount: asInt(processing['doneCount']),
      avgHours: asInt(processing['avgHours']),
      openOver7: asInt(processing['openOver7']),
      needs: asMapList(json['needs']).map(IntelNeed.fromJson).toList(),
      unmet: asMapList(asMap(json['unmet'])['items']).map(IntelUnmet.fromJson).toList(),
      regions: asMapList(json['regions']).map(IntelRegion.fromJson).toList(),
      providers: asMapList(json['providers']).map(IntelProvider.fromJson).toList(),
      trend: asMapList(json['trend']).map(IntelTrend.fromJson).toList(),
      cancerTypes: asMapList(json['cancerTypes']).map(IntelCancer.fromJson).toList(),
      casesTracked: asInt(json['casesTracked']),
      insights: (json['insights'] is List)
          ? (json['insights'] as List).map((e) => asText(e)).toList()
          : const [],
    );
  }

  final String generatedAt;
  final int months;
  final IntelTotals totals;
  final int doneCount;
  final int avgHours;
  final int openOver7;
  final List<IntelNeed> needs;
  final List<IntelUnmet> unmet;
  final List<IntelRegion> regions;
  final List<IntelProvider> providers;
  final List<IntelTrend> trend;
  final List<IntelCancer> cancerTypes;
  final int casesTracked;
  final List<String> insights;
}

class ReportSummary {
  const ReportSummary({
    this.total = 0,
    this.pending = 0,
    this.awaiting = 0,
    this.confirmed = 0,
    this.done = 0,
    this.cancelled = 0,
    this.appointments = 0,
    this.support = 0,
    this.urgent = 0,
    this.referred = 0,
    this.completionRate = 0,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) => ReportSummary(
    total: asInt(json['total']),
    pending: asInt(json['pending']),
    awaiting: asInt(json['awaiting']),
    confirmed: asInt(json['confirmed']),
    done: asInt(json['done']),
    cancelled: asInt(json['cancelled']),
    appointments: asInt(json['appointments']),
    support: asInt(json['support']),
    urgent: asInt(json['urgent']),
    referred: asInt(json['referred']),
    completionRate: asInt(json['completionRate']),
  );

  final int total;
  final int pending;
  final int awaiting;
  final int confirmed;
  final int done;
  final int cancelled;
  final int appointments;
  final int support;
  final int urgent;
  final int referred;
  final int completionRate;
}

class ReportRow {
  const ReportRow({
    required this.request,
    this.city = '',
    this.kindLabel = '',
    this.statusLabel = '',
    this.refLabel = '',
  });

  factory ReportRow.fromJson(Map<String, dynamic> json) => ReportRow(
    request: AdminRequest.fromJson(json),
    city: asText(json['city']),
    kindLabel: asText(json['kindLabel']),
    statusLabel: asText(json['statusLabel']),
    refLabel: asText(json['refLabel']),
  );

  final AdminRequest request;
  final String city;
  final String kindLabel;
  final String statusLabel;
  final String refLabel;
}

class ReportPayload {
  const ReportPayload({
    this.summary = const ReportSummary(),
    this.rows = const [],
    this.generatedAt = '',
  });

  factory ReportPayload.fromJson(Map<String, dynamic> json) => ReportPayload(
    summary: ReportSummary.fromJson(asMap(json['summary'])),
    rows: asMapList(json['rows']).map(ReportRow.fromJson).toList(),
    generatedAt: asText(json['generatedAt']),
  );

  final ReportSummary summary;
  final List<ReportRow> rows;
  final String generatedAt;
}
