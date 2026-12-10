import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../api/report_models.dart';
import '../controller/admin_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, required this.controller});

  final AdminController controller;

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.refreshFinance();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المالية والمحاسبة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              'الصندوق والصناديق الفرعية والقيود',
              style: TextStyle(fontSize: 9.5, color: kAdminMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'السنة السابقة',
            onPressed: () => widget.controller.refreshFinance(
              year: widget.controller.financeYear - 1,
            ),
            icon: const Icon(Icons.chevron_right_rounded, size: 22),
          ),
          Center(
            child: Text(
              '${widget.controller.financeYear}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: 'السنة التالية',
            onPressed: () => widget.controller.refreshFinance(
              year: widget.controller.financeYear + 1,
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final finance = widget.controller.finance;
          if (finance == null) {
            if (widget.controller.financeLoading) return const LoadingList();
            return ErrorState(
              message: widget.controller.financeError ?? 'لا توجد بيانات مالية.',
              onRetry: widget.controller.refreshFinance,
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: _Money(
                        label: 'النقدية',
                        value: finance.cash,
                        tone: kAdminAccent,
                        icon: Icons.payments_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Money(
                        label: 'إيرادات السنة',
                        value: finance.income,
                        tone: kAdminInfo,
                        icon: Icons.trending_up_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Money(
                        label: 'مصروفات السنة',
                        value: finance.expense,
                        tone: kAdminWarn,
                        icon: Icons.trending_down_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                child: Row(
                  children: [
                    const Icon(Icons.savings_outlined, size: 15, color: kAdminMuted),
                    const SizedBox(width: 6),
                    Text(
                      'إجمالي أرصدة الصناديق: ${moneyLabel(finance.fundTotal)}',
                      style: const TextStyle(fontSize: 10.5, color: kAdminMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _chip('الملخص', 0),
                    _chip('الصناديق', 1),
                    _chip('القيود', 2),
                    _chip('الموازنات', 3),
                    _chip('المساعدات', 4),
                    _chip('ميزان المراجعة', 5),
                    _chip('الحسابات', 6),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  color: kAdminAccent,
                  backgroundColor: kAdminSurface,
                  onRefresh: widget.controller.refreshFinance,
                  child: switch (_tab) {
                    1 => _funds(finance),
                    2 => _journals(finance),
                    3 => _budgets(finance),
                    4 => _aids(finance),
                    5 => _trial(finance),
                    6 => _accounts(finance),
                    _ => _summary(finance),
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, int value) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          selected: _tab == value,
          label: Text(label),
          onSelected: (_) => setState(() => _tab = value),
        ),
      );

  Widget _listShell(List<Widget> children, {String title = '', String subtitle = ''}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
      children: [
        if (title.isNotEmpty)
          SectionTitle(title: title, subtitle: subtitle.isEmpty ? null : subtitle),
        ...children,
      ],
    );
  }

  Widget _summary(FinancePayload finance) {
    return _listShell(
      [
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ملخص السنة المالية',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _line('النقدية في الصندوق', moneyLabel(finance.cash), kAdminAccent),
              _line('إيرادات السنة', moneyLabel(finance.income), kAdminInfo),
              _line('مصروفات السنة', moneyLabel(finance.expense), kAdminWarn),
              _line('إجمالي أرصدة الصناديق', moneyLabel(finance.fundTotal), kAdminText),
              const Divider(height: 22),
              Text(
                '${finance.journals.length} قيد · ${finance.funds.length} صندوق · '
                '${finance.budgets.length} بند موازنة · ${finance.aids.length} مساعدة',
                style: const TextStyle(fontSize: 10.5, color: kAdminMuted, height: 1.6),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SectionTitle(title: 'أحدث القيود', subtitle: 'آخر الحركات المالية المسجلة'),
        ...finance.journals.take(5).map(_journalCard),
      ],
      title: 'المالية',
      subtitle: 'عرض قراءة فقط — الإنشاء والتعديل عبر لوحة الويب للحفاظ على سلامة القيود.',
    );
  }

  Widget _funds(FinancePayload finance) {
    if (finance.funds.isEmpty) {
      return _listShell(const [
        EmptyState(icon: Icons.savings_outlined, title: 'لا توجد صناديق'),
      ]);
    }
    return _listShell(
      finance.funds
          .map(
            (f) => AdminCard(
              margin: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: kAdminAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.account_balance_wallet_outlined,
                        color: kAdminAccent, size: 19),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${f.code} · ${f.name}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                        if (f.purpose.isNotEmpty)
                          Text(f.purpose,
                              style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                        Text(
                          '${f.restricted ? 'مقيّد' : 'غير مقيّد'} · ${f.active ? 'نشط' : 'متوقف'}',
                          style: const TextStyle(fontSize: 9.5, color: kAdminMuted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    moneyLabel(f.balance),
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800, color: kAdminAccent),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      title: 'الصناديق',
      subtitle: 'أرصدة الصناديق المحسوبة من القيود',
    );
  }

  Widget _journals(FinancePayload finance) {
    if (finance.journals.isEmpty) {
      return _listShell(const [
        EmptyState(icon: Icons.receipt_long_outlined, title: 'لا توجد قيود هذه السنة'),
      ]);
    }
    return _listShell(
      finance.journals.take(60).map(_journalCard).toList(),
      title: 'قيود اليومية',
      subtitle: 'آخر ${finance.journals.length > 60 ? 60 : finance.journals.length} قيد',
    );
  }

  Widget _journalCard(FinanceJournal j) {
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${j.number} · ${j.memo.isEmpty ? 'دون بيان' : j.memo}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              StatusChip(
                label: j.voided ? 'معكوس' : j.date,
                color: j.voided ? kAdminDanger : kAdminInfo,
              ),
            ],
          ),
          const SizedBox(height: 7),
          ...j.lines.take(4).map(
                (l) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${l.account} ${l.accountName}'
                          '${l.fundName.isEmpty ? '' : ' · ${l.fundName}'}',
                          style: const TextStyle(fontSize: 10, color: kAdminMuted),
                        ),
                      ),
                      if (l.debit > 0)
                        Text('مدين ${moneyLabel(l.debit)}',
                            style:
                                const TextStyle(fontSize: 10, color: kAdminAccent)),
                      if (l.credit > 0)
                        Text('دائن ${moneyLabel(l.credit)}',
                            style: const TextStyle(fontSize: 10, color: kAdminWarn)),
                    ],
                  ),
                ),
              ),
          if (j.lines.length > 4)
            Text('+${j.lines.length - 4} سطور أخرى',
                style: const TextStyle(fontSize: 9.5, color: kAdminMuted)),
          Text(
            'المصدر: ${j.sourceType} · ${j.createdBy}',
            style: const TextStyle(fontSize: 9, color: kAdminMuted),
          ),
        ],
      ),
    );
  }

  Widget _budgets(FinancePayload finance) {
    if (finance.budgets.isEmpty) {
      return _listShell(const [
        EmptyState(icon: Icons.pie_chart_outline_rounded, title: 'لا توجد بنود موازنة'),
      ]);
    }
    return _listShell(
      finance.budgets
          .map(
            (b) {
              final ratio = b.amount == 0 ? 0.0 : (b.executed / b.amount).clamp(0.0, 1.0);
              return AdminCard(
                margin: const EdgeInsets.only(bottom: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${b.accountName.isEmpty ? b.fundName : b.accountName} · ${b.year}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6,
                        backgroundColor: kAdminSurface2,
                        valueColor: AlwaysStoppedAnimation(
                          ratio >= 0.9 ? kAdminDanger : kAdminAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'المنفّذ ${moneyLabel(b.executed)} من ${moneyLabel(b.amount)}'
                      '${b.note.isEmpty ? '' : ' · ${b.note}'}',
                      style: const TextStyle(fontSize: 10, color: kAdminMuted),
                    ),
                  ],
                ),
              );
            },
          )
          .toList(),
      title: 'الموازنات',
      subtitle: 'نسبة التنفيذ لكل بند',
    );
  }

  Widget _aids(FinancePayload finance) {
    if (finance.aids.isEmpty) {
      return _listShell(const [
        EmptyState(icon: Icons.health_and_safety_outlined, title: 'لا توجد مساعدات مسجلة'),
      ]);
    }
    return _listShell(
      finance.aids
          .map(
            (a) => AdminCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.patientName} · ${a.number}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${a.fundName.isEmpty ? 'دون صندوق' : a.fundName}'
                          '${a.purpose.isEmpty ? '' : ' · ${a.purpose}'}',
                          style: const TextStyle(fontSize: 10, color: kAdminMuted),
                        ),
                        Text(a.date, style: const TextStyle(fontSize: 9, color: kAdminMuted)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        moneyLabel(a.amount),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800, color: kAdminInfo),
                      ),
                      Text(a.status, style: const TextStyle(fontSize: 9, color: kAdminMuted)),
                    ],
                  ),
                ],
              ),
            ),
          )
          .toList(),
      title: 'المساعدات المالية',
      subtitle: 'المساعدات المصروفة من الصناديق',
    );
  }

  Widget _trial(FinancePayload finance) {
    if (finance.trial.isEmpty) {
      return _listShell(const [
        EmptyState(icon: Icons.balance_rounded, title: 'لا توجد حركات لميزان المراجعة'),
      ]);
    }
    return _listShell(
      [
        AdminCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: const BoxDecoration(
                  color: kAdminSurface2,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                ),
                child: const Row(
                  children: [
                    Expanded(flex: 3, child: Text('الحساب', style: TextStyle(fontSize: 10, color: kAdminMuted))),
                    Expanded(flex: 2, child: Text('مدين', style: TextStyle(fontSize: 10, color: kAdminMuted))),
                    Expanded(flex: 2, child: Text('دائن', style: TextStyle(fontSize: 10, color: kAdminMuted))),
                    Expanded(flex: 2, child: Text('الرصيد', style: TextStyle(fontSize: 10, color: kAdminMuted))),
                  ],
                ),
              ),
              ...finance.trial.map(
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${r.code} ${r.name}',
                          style: const TextStyle(fontSize: 9.5),
                          maxLines: 2,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(moneyLabel(r.debit),
                            style: const TextStyle(fontSize: 9, color: kAdminAccent)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(moneyLabel(r.credit),
                            style: const TextStyle(fontSize: 9, color: kAdminWarn)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(moneyLabel(r.balance),
                            style: const TextStyle(fontSize: 9, color: kAdminText)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      title: 'ميزان المراجعة',
      subtitle: 'أرصدة الحسابات للسنة الحالية',
    );
  }

  Widget _accounts(FinancePayload finance) {
    if (finance.accounts.isEmpty) {
      return _listShell(const [
        EmptyState(icon: Icons.account_tree_outlined, title: 'لا توجد حسابات'),
      ]);
    }
    return _listShell(
      finance.accounts
          .map(
            (a) => Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kAdminSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kAdminLine.withValues(alpha: 0.7)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(a.code,
                        style: const TextStyle(fontSize: 10, color: kAdminMuted)),
                  ),
                  Expanded(
                    child: Text(a.name,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                  Text(
                    _accountTypeLabel(a.type),
                    style: const TextStyle(fontSize: 9.5, color: kAdminInfo),
                  ),
                  if (!a.active) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.block_rounded, size: 13, color: kAdminDanger),
                  ],
                ],
              ),
            ),
          )
          .toList(),
      title: 'دليل الحسابات',
      subtitle: 'الحسابات المحاسبية المعتمدة',
    );
  }

  Widget _line(String label, String value, Color tone) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: kAdminMuted)),
          ),
          Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: tone)),
        ],
      ),
    );
  }

  static String _accountTypeLabel(String type) => switch (type) {
        'asset' => 'أصول',
        'liability' => 'التزامات',
        'equity' => 'حقوق ملكية',
        'income' => 'إيرادات',
        'expense' => 'مصروفات',
        _ => type,
      };
}

class _Money extends StatelessWidget {
  const _Money({
    required this.label,
    required this.value,
    required this.tone,
    required this.icon,
  });

  final String label;
  final int value;
  final Color tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 11, 9, 11),
      decoration: BoxDecoration(
        color: kAdminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kAdminLine.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone, size: 16),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              moneyLabel(value),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: tone),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 8.5, color: kAdminMuted)),
        ],
      ),
    );
  }
}
