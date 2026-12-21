import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';
import 'integrations.dart';

// ═══════════════════════════ DASHBOARD ═══════════════════════════
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final inc = s.incomeL, exp = s.expenseL;
    final rate = inc > 0 ? ((inc - exp) / inc * 100).round() : 0;
    final cats = s.catBreakdown;
    final catColors = [Pal.red, Pal.amber, Pal.blue, Pal.green, Pal.violet, Pal.teal];
    final flow = s.flow14();
    var net14 = 0.0;
    for (final f in flow) {
      net14 += f.$2 - f.$3;
    }
    final recent = (List<Txn>.from(s.txns)..sort((a, b) => b.date.compareTo(a.date))).take(7).toList();
    final tiles = [
      (Icons.pie_chart_outline, Pal.green, t('الميزانيات', 'Budgets'), t('حدود الصرف', 'Spending limits'), 3),
      (Icons.savings_outlined, Pal.teal, t('أهداف الادخار', 'Savings goals'), t('ادخار لأهدافك', 'Save for your goals'), 4),
      (Icons.layers_outlined, Pal.violet, t('الديون والأقساط', 'Debts & instalments'), t('قروض وتمويلات', 'Loans & financing'), 5),
      (Icons.account_balance_wallet_outlined, Pal.amber, t('الفواتير الدورية', 'Recurring bills'), t('إيجار واشتراكات', 'Rent & subscriptions'), 6),
      (Icons.groups_outlined, Pal.blue, t('مساحة العائلة', 'Family space'), t('تقسيم المصاريف والمصروف', 'Split bills & allowances'), 8),
      (Icons.apartment, Pal.violet, t('الأصول المادية', 'Physical assets'), t('عقار وسيارات وذهب', 'Property, cars & gold'), 7),
      (Icons.calendar_month_outlined, Pal.red, t('التقويم المالي', 'Financial calendar'), t('مواعيد الاستحقاق', 'Due dates'), 9),
    ];
    final active = s.accounts.where((a) => a.active).toList();
    final totalCat = cats.fold(0.0, (a, e) => a + e.value);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      if (s.accounts.isEmpty)
        Card2(
            pad: const EdgeInsets.all(20),
            grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const IconBox(Icons.rocket_launch_outlined, Pal.green, size: 52),
              const SizedBox(height: 14),
              Tx(t('مرحباً بك في ميزان', 'Welcome to Mizan'), size: 22, w: bold),
              const SizedBox(height: 8),
              Tx(t('التطبيق فارغ ويعمل ببياناتك الحقيقية فقط. ابدأ بهذه الخطوات:\n١) اضبط عملة الدفتر وأسعار الصرف من «الإعدادات» (أسعار عدن تختلف عن صنعاء).\n٢) أضف حساباتك البنكية ومحافظك النقدية.\n٣) سجّل دخلك ومصروفاتك.', 'The app is empty and works only with your real data. Start here:\n1) Set the ledger currency and exchange rates in Settings (Aden and Sana\'a rates differ).\n2) Add your bank accounts and cash wallets.\n3) Record your income and expenses.'), size: 13, muted: true),
              const SizedBox(height: 16),
              Wrap(spacing: 10, runSpacing: 10, children: [
                Btn(t('إضافة أول حساب', 'Add first account'), icon: Icons.add, onTap: () => accountForm(context)),
                Btn(t('الإعدادات', 'Settings'), icon: Icons.settings_outlined, soft: true, onTap: () => s.go(13)),
              ]),
            ])),
      Seg(
          opts: {'day': t('يومي', 'Daily'), 'week': t('أسبوعي', 'Weekly'), 'month': t('شهري', 'Monthly'), 'quarter': t('ربع سنوي', 'Quarterly'), 'year': t('سنوي', 'Yearly')},
          value: s.period,
          onChanged: (v) {
            s.period = v;
            s.changed();
          }),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            flex: 5,
            child: Pick(
                value: s.member,
                opts: {'all': t('جميع أفراد الأسرة', 'All family members'), for (final m in s.members) m.key: s.memberLabel(m)},
                onChanged: (v) {
                  s.member = v;
                  s.changed();
                })),
        const SizedBox(width: 8),
        Expanded(
            flex: 4,
            child: Pick(
                value: s.base,
                opts: curOpts(s),
                onChanged: (v) {
                  s.base = v;
                  s.changed();
                })),
        const SizedBox(width: 8),
        Container(
            decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
            child: IconBtn(s.hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, () {
              s.hide = !s.hide;
              s.changed();
            })),
      ]),
      const SizedBox(height: 14),
      Notice(t('قاعدة محاسبية جوهرية', 'Core accounting rule'),
          t('السحب من الحساب البنكي إلى المحفظة النقدية تحويل داخلي وليس مصروفاً؛ لا يُسجَّل المصروف إلا عند الشراء الفعلي منعاً للازدواج.', 'Withdrawing from the bank into the cash wallet is an internal transfer, not an expense. Spending is recorded only on actual purchase to avoid double counting.'),
          action: Btn(t('تسجيل سحب كاش', 'Record cash withdrawal'), soft: true, onTap: () => cashWithdrawForm(context))),
      statCard(context,
          icon: Icons.trending_up,
          color: Pal.green,
          label: t('صافي الثروة الإجمالي', 'Total net worth'),
          value: s.fmt(s.netWorth),
          foot: Wrap(spacing: 16, children: [
            Tx('${t('الأصول:', 'Assets:')} ${s.fmt(s.assetsBase)}', size: 12, muted: true),
            Tx('${t('الديون:', 'Debts:')} ${s.fmt(s.debtsBase)}', size: 12, color: Pal.red),
          ])),
      statCard(context,
          icon: Icons.account_balance_wallet_outlined,
          color: Pal.amber,
          label: t('السيولة النقدية المتاحة', 'Available liquidity'),
          value: s.money(s.avail),
          vc: Pal.green,
          foot: Tx(t('بنوك وكاش ومحافظ إلكترونية جاهزة للاستخدام', 'Banks, cash & e-wallets ready to use'), size: 12, muted: true)),
      statCard(context,
          icon: Icons.south_west,
          color: Pal.green,
          label: t('إجمالي الدخل', 'Total income'),
          value: s.money(inc, sign: true),
          vc: Pal.green,
          foot: InkWell(onTap: () => txnForm(context, type: 'income'), child: Text('+ ${t('تسجيل دخل', 'Record income')}', style: const TextStyle(color: Pal.green, fontWeight: bold, fontSize: 13)))),
      statCard(context,
          icon: Icons.north_east,
          color: Pal.red,
          label: t('إجمالي المصروفات', 'Total expenses'),
          value: s.money(exp),
          vc: Pal.red,
          foot: Row(children: [
            Expanded(child: InkWell(onTap: () => txnForm(context), child: Text('+ ${t('تسجيل مصروف', 'Record expense')}', style: const TextStyle(color: Pal.red, fontWeight: bold, fontSize: 13)))),
            Tx('${t('معدل الادخار:', 'Savings rate:')} ${s.pc(rate)}', size: 12, muted: true),
          ])),
      GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            for (final x in tiles)
              InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => s.go(x.$5),
                  child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        IconBox(x.$1, x.$2, size: 36),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(x.$3, w: bold, lines: 1), Tx(x.$4, size: 11, muted: true, lines: 1)]),
                      ]))),
          ]),
      const SizedBox(height: 18),
      Sec('${t('الحسابات النشطة', 'Active accounts')} (${s.dg('${active.length}')})', action: t('إدارة الحسابات', 'Manage'), onAction: () => s.go(1)),
      for (final a in active)
        Card2(
            pad: const EdgeInsets.all(14),
            child: Row(children: [
              IconBox(accIcon(a.type), accColor(a.type), size: 42),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx(a.name, w: bold, lines: 1, size: 13),
                Tx([if (a.bank.isNotEmpty && a.bank != 'cash') s.bankName(a.bank), s.typeName(a.type)].join(' · '), size: 11, muted: true, lines: 1),
              ])),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Tx(s.accFmt(a, a.bal), w: bold, size: 14), Tx(a.cur, size: 10, muted: true)]),
            ])),
      InkWell(
          onTap: () => accountForm(context),
          child: DashedBox(color: p.muted, child: Container(height: 56, alignment: Alignment.center, child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add, color: p.muted), const SizedBox(width: 6), Tx(t('حساب جديد', 'New account'), muted: true, w: semi)])))),
      const SizedBox(height: 18),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Tx(t('المصروفات حسب التصنيف', 'Spending by category'), size: 16, w: bold)), Tx(s.money(totalCat), muted: true, size: 12)]),
        const SizedBox(height: 14),
        if (cats.isEmpty) Tx(t('لا مصروفات في هذه الفترة', 'No expenses in this period'), muted: true),
        for (var i = 0; i < cats.length; i++) ...[
          Row(children: [
            Expanded(child: Tx(s.catName(cats[i].key), w: semi, size: 13)),
            Tx('${s.pc(totalCat > 0 ? cats[i].value / totalCat * 100 : 0)}  ', size: 12, muted: true),
            Tx(s.money(cats[i].value), w: bold, size: 13),
          ]),
          const SizedBox(height: 6),
          Meter(totalCat > 0 ? cats[i].value / totalCat : 0.0, catColors[i % catColors.length], h: 7),
          const SizedBox(height: 12),
        ],
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('التدفقات النقدية (آخر 14 يوماً)', 'Cash flow (last 14 days)'), size: 16, w: bold),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.circle, size: 9, color: Pal.green), const SizedBox(width: 4), Tx(t('دخل', 'Income'), size: 11, muted: true),
          const SizedBox(width: 14),
          Icon(Icons.circle, size: 9, color: Pal.red), const SizedBox(width: 4), Tx(t('مصروف', 'Expense'), size: 11, muted: true),
        ]),
        const SizedBox(height: 12),
        SizedBox(height: 150, width: double.infinity, child: CustomPaint(painter: FlowChart(flow, s.ar, Pal.green, Pal.red, p.muted, p.border))),
        const Divider(height: 24),
        Row(children: [Expanded(child: Tx(t('صافي التدفق النقدي', 'Net cash flow'), size: 12, muted: true)), Tx(s.money(net14), w: bold, color: net14 >= 0 ? Pal.green : Pal.red)]),
      ])),
      Sec(t('أحدث المعاملات', 'Recent transactions'), action: t('عرض السجل الكامل', 'View full ledger'), onAction: () => s.go(2)),
      Card2(
          pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: recent.isEmpty ? Empty(Icons.receipt_long_outlined, t('لا توجد معاملات بعد', 'No transactions yet'), t('أضف أول معاملة لك', 'Add your first transaction')) : Column(children: [for (final x in recent) txnTile(context, x)])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ ACCOUNTS ═══════════════════════════
void showStatement(BuildContext c, Account a) {
  final s = c.s;
  final list = s.txns.where((x) => x.account == a.id || x.to == a.id).toList()..sort((x, y) => y.date.compareTo(x.date));
  showDialog(
      context: c,
      builder: (ctx) => AlertDialog(
          backgroundColor: c.p.card,
          title: Tx(a.name, w: bold, size: 16),
          content: SizedBox(width: double.maxFinite, child: list.isEmpty ? Tx(c.t('لا توجد عمليات', 'No operations'), muted: true) : ListView(shrinkWrap: true, children: [for (final x in list) txnTile(ctx, x)])),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(c.t('إغلاق', 'Close')))]));
}

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});
  @override
  State<AccountsScreen> createState() => _AccountsState();
}

class _AccountsState extends State<AccountsScreen> {
  String q = '', type = 'all';
  bool archived = false;
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final list = s.accounts.where((a) => a.active != archived && (type == 'all' || a.type.name == type) && (q.isEmpty || a.name.toLowerCase().contains(q.toLowerCase()))).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الحسابات المالية', 'Financial accounts'),
          sub: t('أضف حساباتك في البنوك اليمنية ومحافظك النقدية والإلكترونية، كل حساب بعملته (ريال يمني / سعودي / دولار)', 'Add your accounts at Yemeni banks, cash and e-wallets — each in its own currency (YER / SAR / USD)'),
          actions: [Btn(t('حساب جديد', 'New account'), icon: Icons.add, onTap: () => accountForm(context))]),
      Card2(
          child: Column(children: [
        TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: t('بحث عن حساب...', 'Search accounts...'), prefixIcon: const Icon(Icons.search))),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(flex: 3, child: Pick(value: type, opts: {'all': t('جميع أنواع الحسابات', 'All account types'), for (final e in AccType.values) e.name: s.typeName(e)}, onChanged: (v) => setState(() => type = v))),
          const SizedBox(width: 8),
          Expanded(
              flex: 2,
              child: InkWell(
                  onTap: () => setState(() => archived = !archived),
                  child: Container(padding: const EdgeInsets.symmetric(vertical: 14), alignment: Alignment.center, decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)), child: Tx(archived ? t('المؤرشفة', 'Archived') : t('الحسابات النشطة', 'Active accounts'), size: 12.5, w: semi, align: TextAlign.center)))),
        ]),
      ])),
      if (list.isEmpty) Empty(Icons.account_balance_outlined, t('لا توجد حسابات', 'No accounts'), t('اضغط «حساب جديد» للبدء', 'Tap "New account" to start')),
      for (final a in list)
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconBox(accIcon(a.type), accColor(a.type)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx(a.name, w: bold, size: 15),
              Tx([if (a.bank.isNotEmpty && a.bank != 'cash') s.bankName(a.bank), if (a.owner.isNotEmpty) a.owner, s.typeName(a.type)].join(' · '), size: 12, muted: true),
            ])),
            Tag(a.cur, accColor(a.type)),
          ]),
          if (a.desc.isNotEmpty) ...[const SizedBox(height: 10), Tx(a.desc, size: 13, muted: true)],
          const Divider(height: 26),
          Tx(t('الرصيد الحالي', 'Current balance'), size: 12, muted: true),
          const SizedBox(height: 4),
          Tx(s.accFmt(a, a.bal.abs()), size: 26, w: bold),
          if (a.type == AccType.credit && a.bal < 0) Tx(t('رصيد دين مستحق السداد', 'Outstanding debt balance'), size: 12, color: Pal.red),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Tx('${t('عدد العمليات:', 'Operations:')} ${s.dg('${s.opsOf(a)}')}', size: 12, muted: true)),
            Tx(a.reconciled ? t('تمت المطابقة ✓', 'Reconciled ✓') : t('لم تُطابَق بعد', 'Not reconciled'), size: 12, color: a.reconciled ? Pal.green : p.muted),
          ]),
          const Divider(height: 26),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Btn(t('كشف الحساب', 'Statement'), soft: true, onTap: () => showStatement(context, a)),
            Btn(t('تحويل', 'Transfer'), soft: true, color: Pal.blue, onTap: () => transferForm(context, from: a)),
            IconBtn(archived ? Icons.unarchive_outlined : Icons.archive_outlined, () {
              a.active = !a.active;
              s.changed();
            }),
            IconBtn(Icons.edit_outlined, () => accountForm(context, edit: a)),
            IconBtn(Icons.balance_outlined, () => reconcileForm(context, a)),
            IconBtn(Icons.delete_outline, () async {
              if (s.opsOf(a) > 0) {
                toast(context, t('لا يمكن حذف حساب لديه معاملات — استخدم الأرشفة', 'An account with transactions cannot be deleted — archive it instead'));
                return;
              }
              if (await confirmBox(context, t('حذف هذا الحساب؟', 'Delete this account?'))) {
                s.accounts.remove(a);
                s.changed();
              }
            }, color: Pal.red),
          ]),
        ])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ TRANSACTIONS ═══════════════════════════
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TxState();
}

class _TxState extends State<TransactionsScreen> {
  String q = '', type = 'all', acct = 'all', cat = 'all', mem = 'all', sort = 'date';
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final list = s.txns.where((x) {
      if (type != 'all' && x.type.name != type) return false;
      if (acct != 'all' && x.account != acct && x.to != acct) return false;
      if (cat != 'all' && x.category != cat) return false;
      if (mem != 'all' && x.member != mem) return false;
      final l = q.toLowerCase();
      return l.isEmpty || x.title.toLowerCase().contains(l) || x.party.toLowerCase().contains(l) || s.catName(x.category).toLowerCase().contains(l);
    }).toList()
      ..sort((a, b) => sort == 'date' ? b.date.compareTo(a.date) : s.tv(b).compareTo(s.tv(a)));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead('${t('المعاملات', 'Transactions')} (${s.dg('${s.txns.length}')})',
          sub: t('سجل القيود المزدوجة: البحث والتصفية والتصدير والتدقيق', 'Double-entry ledger: search, filter, export and audit'),
          actions: [
            Btn(t('إضافة معاملة', 'Add transaction'), icon: Icons.add, onTap: () => txnForm(context)),
            Btn(t('تصدير CSV', 'Export CSV'), icon: Icons.download, soft: true, color: p.muted, onTap: () async {
              try {
                await s.runExternal(() => Files.shareText('mizan-transactions-${ds(kToday)}.csv', '\uFEFF${s.exportCsv()}', mime: 'text/csv'));
              } catch (e) {
                if (context.mounted) toast(context, '$e');
              }
            }),
          ]),
      Card2(
          child: Column(children: [
        TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(hintText: t('بحث في المعاملات...', 'Search transactions...'), prefixIcon: const Icon(Icons.search))),
        const SizedBox(height: 10),
        Pick(value: type, opts: {'all': t('جميع أنواع العمليات', 'All types'), 'income': t('دخل', 'Income'), 'expense': t('مصروف', 'Expense'), 'transfer': t('تحويل', 'Transfer')}, onChanged: (v) => setState(() => type = v)),
        const SizedBox(height: 8),
        Pick(value: acct, opts: {'all': t('جميع الحسابات', 'All accounts'), for (final a in s.accounts) a.id: a.name}, onChanged: (v) => setState(() => acct = v)),
        const SizedBox(height: 8),
        Pick(value: cat, opts: {'all': t('جميع التصنيفات', 'All categories'), ...catOpts(s)}, onChanged: (v) => setState(() => cat = v)),
        const SizedBox(height: 8),
        Pick(value: mem, opts: {'all': t('أفراد الأسرة (الكل)', 'Family members (all)'), for (final m in s.members) m.key: s.memberLabel(m)}, onChanged: (v) => setState(() => mem = v)),
        const SizedBox(height: 10),
        Row(children: [
          for (final e in {'date': '${t('التاريخ', 'Date')} ↓', 'amount': t('المبلغ', 'Amount')}.entries) ...[
            InkWell(
                onTap: () => setState(() => sort = e.key),
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(color: sort == e.key ? tint(Pal.green) : Colors.transparent, border: Border.all(color: sort == e.key ? Pal.green : p.border), borderRadius: BorderRadius.circular(12)),
                    child: Tx(e.value, size: 12.5, w: semi, color: sort == e.key ? Pal.green : null))),
            const SizedBox(width: 8),
          ]
        ]),
      ])),
      if (list.isEmpty) Empty(Icons.receipt_long_outlined, t('لا توجد معاملات', 'No transactions'), t('أضف معاملة أو استورد كشف حساب CSV', 'Add a transaction or import a CSV statement')),
      for (final x in list)
        Card2(
            pad: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: Column(children: [
              txnTile(context, x),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                IconBtn(Icons.visibility_outlined, () => _view(context, x)),
                IconBtn(Icons.copy_outlined, () {
                  s.addTxn(Txn(s.uid(), x.title, ds(kToday), x.type, x.amount, x.account, x.category, to: x.to, toAmount: x.toAmount, party: x.party, member: x.member, family: x.family));
                }),
                IconBtn(Icons.edit_outlined, () => txnForm(context, edit: x)),
                IconBtn(Icons.delete_outline, () async {
                  if (await confirmBox(context, t('حذف هذه المعاملة؟ سيتم عكس أثرها على الأرصدة.', 'Delete this transaction? Its effect on balances will be reversed.'))) s.deleteTxn(x);
                }, color: Pal.red),
              ]),
            ])),
      const AppFooter(),
    ]);
  }

  void _view(BuildContext c, Txn x) {
    final s = c.s, t = c.t;
    Widget row(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [SizedBox(width: 110, child: Tx(k, size: 12, muted: true)), Expanded(child: Tx(v, w: semi, size: 13))]));
    final from = s.acc(x.account), to = s.acc(x.to);
    showDialog(
        context: c,
        builder: (ctx) => AlertDialog(
                backgroundColor: c.p.card,
                title: Tx(x.title, w: bold, size: 16),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  row(t('التاريخ', 'Date'), s.dg(x.date)),
                  row(t('النوع', 'Type'), s.typeLabel(x.type)),
                  row(t('المبلغ', 'Amount'), s.accFmt(from, x.amount)),
                  row(t('من حساب', 'Account'), from?.name ?? '-'),
                  if (to != null) row(t('إلى حساب', 'To account'), to.name),
                  if (to != null && x.toAmount != null) row(t('المستلم', 'Received'), s.accFmt(to, x.toAmount!)),
                  row(t('التصنيف', 'Category'), s.catName(x.category)),
                  row(t('الجهة', 'Payee'), x.party.isEmpty ? '-' : x.party),
                  row(t('الفرد', 'Member'), s.members.where((m) => m.key == x.member).map(s.memberLabel).firstOrNull ?? x.member),
                ]),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('إغلاق', 'Close')))]));
  }
}
