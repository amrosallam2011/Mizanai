import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';

Widget _avatar(String letter, Color color, {double size = 44}) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * .3)),
    child: Text(letter, style: const TextStyle(color: Colors.white, fontWeight: bold, fontSize: 18)));

Future<String?> _pasteDialog(BuildContext c, String title, String hint) {
  final ctrl = TextEditingController();
  return showDialog<String>(
      context: c,
      builder: (ctx) => AlertDialog(
              backgroundColor: c.p.card,
              title: Tx(title, w: bold, size: 16),
              content: TextField(controller: ctrl, minLines: 6, maxLines: 10, decoration: InputDecoration(hintText: hint)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(c.t('إلغاء', 'Cancel'))),
                TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(c.t('استعادة / استيراد', 'Import'))),
              ]));
}

// ═══════════════════════════ FAMILY ═══════════════════════════
class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});
  @override
  State<FamilyScreen> createState() => _FamilyState();
}

class _FamilyState extends State<FamilyScreen> {
  String filter = 'all';

  Future<void> _addExpense(BuildContext c) async {
    final s = c.s, t = c.t;
    final people = s.members.where((m) => m.key != 'Shared').toList();
    final r = await askForm(c, t('تسجيل مصروف مشترك', 'Record shared expense'), [
      F('title', t('الوصف', 'Description')),
      F('amount', t('المبلغ الإجمالي', 'Total amount'), kind: 'num'),
      F('payer', t('سددها', 'Paid by'), opts: {for (final m in people) m.key: m.label}),
      F('cat', t('التصنيف', 'Category'), opts: catOpts, init: 'Entertainment & Outings'),
    ]);
    if (r == null || r['title']!.isEmpty || parseNum(r['amount']) <= 0) return;
    final amt = parseNum(r['amount']), each = amt / people.length;
    s.shared.insert(0, SharedExp(s.uid(), r['title']!, r['payer']!, ds(kToday), r['cat']!, amt, [for (final m in people) Share(m.key, each, m.key == r['payer'])]));
    s.changed();
  }

  Future<void> _addMember(BuildContext c) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, t('إضافة فرد للأسرة', 'Add family member'), [
      F('name', t('الاسم', 'Name')),
      F('role', t('الدور', 'Role'), opts: {'SPOUSE': t('شريك الحياة', 'Spouse'), 'CHILD': t('ابن / ابنة', 'Child'), 'OTHER': t('آخر', 'Other')}),
      F('allow', t('المصروف الشهري (للأبناء)', 'Monthly allowance (children)'), kind: 'num', init: '0'),
    ]);
    if (r == null || r['name']!.isEmpty) return;
    final role = r['role']!;
    final color = [Pal.blue, Pal.amber, Pal.violet, Pal.teal][s.members.length % 4];
    s.members.insert(s.members.length - 1, Member(r['name']!, '${r['name']} (${role[0]}${role.substring(1).toLowerCase()})', role, role == 'CHILD' ? 'ابن / ابنة (مصروف محدد)' : 'عضو', role == 'CHILD' ? 'Child (fixed allowance)' : 'Member', color, 0, allowance: parseNum(r['allow'])));
    s.changed();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final total = s.shared.fold(0.0, (a, e) => a + e.amount);
    final pending = s.shared.fold(0.0, (a, e) => a + e.shares.where((x) => !x.paid).fold(0.0, (b, x) => b + x.amount));
    final closure = total > 0 ? (total - pending) / total * 100 : 100;
    final list = s.shared.where((e) => filter == 'all' || (filter == 'pending' ? !e.settled : e.settled)).toList();
    final debts = [for (final e in s.shared) for (final sh in e.shares) if (!sh.paid) (e, sh)];
    String label(String key) => s.members.firstWhere((m) => m.key == key, orElse: () => s.members.first).label;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(t('مساحة عائلة سلام المالية', 'Sallam family finance space'), Pal.green),
            const SizedBox(height: 14),
            Tx(t('إدارة ميزانية ونفقات الأسرة', 'Family budget & expenses'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('توزيع المصاريف الأسرية، متابعة مصروف الأبناء، وتسوية الفواتير المشتركة بدقة محاسبية دون خلط الأرصدة.', 'Split family expenses, track kids’ allowances and settle shared bills with accounting precision.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              Btn(t('إضافة فرد للأسرة', 'Add family member'), icon: Icons.person_add_alt, soft: true, color: p.text, onTap: () => _addMember(context)),
              Btn(t('تسجيل مصروف مشترك', 'Record shared expense'), icon: Icons.add, onTap: () => _addExpense(context)),
            ]),
            const Divider(height: 30),
            Row(children: [Expanded(child: kv(context, t('أفراد الأسرة المسجلين', 'Registered members'), s.dg('${s.members.length}'), size: 24)), Expanded(child: kv(context, t('إجمالي المصاريف المشتركة', 'Total shared expenses'), s.fmt(total), size: 22, vc: Pal.green))]),
            const SizedBox(height: 16),
            Row(children: [Expanded(child: kv(context, t('أرصدة بانتظار التسوية', 'Pending settlements'), s.fmt(pending), size: 22, vc: Pal.amber)), Expanded(child: kv(context, t('حالة السداد التراكمي', 'Cumulative settlement'), s.pc(closure), size: 24))]),
          ])),
      Sec(t('أفراد العائلة والأدوار والمصروف', 'Members, roles & spending'), icon: Icons.shield_outlined),
      for (final m in s.members)
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _avatar(m.key[0], m.color),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(m.label, w: bold, size: 16), Tx(t(m.roleAr, m.roleEn), size: 12, muted: true)])),
            Tag(m.badge, m.badge == 'CHILD' ? Pal.amber : m.badge == 'OTHER' ? Pal.amber : Pal.green),
          ]),
          const Divider(height: 26),
          if (m.badge == 'CHILD' && m.allowance > 0) ...[
            Row(children: [Expanded(child: Tx(t('صرف الشهر الحالي:', 'Spent this month:'), size: 12.5, muted: true)), Tx(s.fmt(m.spent), w: bold)]),
            const SizedBox(height: 8),
            Meter(m.allowance > 0 ? m.spent / m.allowance : 0, Pal.amber, h: 7),
            const SizedBox(height: 6),
            Row(children: [Expanded(child: Tx(s.pc(m.spent / m.allowance * 100), size: 12, muted: true)), Tx('${t('المصروف الشهري:', 'Monthly allowance:')} ${s.fmt(m.allowance)}', size: 12, muted: true)]),
            const SizedBox(height: 12),
            Btn(t('تحويل المصروف الآن', 'Transfer allowance now'), icon: Icons.send_outlined, soft: true, full: true, onTap: () {
              s.addTxn(Txn(s.uid(), 'Allowance – ${m.key}', ds(kToday), TType.expense, m.allowance, s.mainChecking.id, 'Other', member: m.key));
              m.spent += m.allowance;
              s.changed();
              toast(context, t('تم تحويل المصروف', 'Allowance transferred'));
            }),
          ] else
            Row(children: [Expanded(child: Tx(t('المصروفات المنسوبة:', 'Attributed expenses:'), size: 12.5, muted: true)), Tx(s.fmt(m.unsettled), w: bold)]),
        ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.swap_horiz, color: Pal.green), const SizedBox(width: 8), Expanded(child: Tx(t('تسوية الذمم المعلقة بين الأفراد', 'Settle pending balances'), size: 16, w: bold))]),
        const SizedBox(height: 12),
        if (debts.isEmpty) Tx(t('لا توجد ذمم معلقة ✓', 'No pending balances ✓'), muted: true),
        for (final d in debts)
          Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                Row(children: [
                  Icon(Icons.circle, size: 10, color: Pal.amber),
                  const SizedBox(width: 6),
                  Expanded(child: Tx('${label(d.$2.who)} ${t('يدين لـ', 'owes')} ${label(d.$1.payer)}', w: semi, size: 13)),
                  Tx(s.fmt(d.$2.amount), w: bold, color: Pal.amber),
                ]),
                const SizedBox(height: 10),
                Btn(t('تسوية وسداد المبلغ', 'Settle & pay'), full: true, onTap: () {
                  d.$2.paid = true;
                  for (final m in s.members) {
                    if (m.key == d.$2.who) m.unsettled = (m.unsettled - d.$2.amount).clamp(0, double.infinity).toDouble();
                  }
                  s.log('settle ${d.$1.title}');
                  s.changed();
                }),
              ])),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.pie_chart_outline, color: Pal.green), const SizedBox(width: 8), Expanded(child: Tx(t('سجل المصاريف والفواتير المشتركة', 'Shared expenses & bills'), size: 16, w: bold))]),
        const SizedBox(height: 12),
        Seg(opts: {'all': t('الكل', 'All'), 'pending': t('معلقة', 'Pending'), 'settled': t('مسوّاة', 'Settled')}, value: filter, onChanged: (v) => setState(() => filter = v)),
        const SizedBox(height: 10),
        if (list.isEmpty) Empty(Icons.groups_outlined, t('لا توجد مصاريف', 'No expenses'), ''),
        for (final e in list)
          Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Tx(e.title, w: bold, size: 16)),
                  Tag(e.settled ? t('مسوّاة', 'Settled') : e.partial ? t('معلقة جزئياً', 'Partially pending') : t('معلقة', 'Pending'), e.settled ? Pal.green : Pal.amber),
                ]),
                const SizedBox(height: 6),
                Tx('${t('سددها:', 'Paid by:')} ${label(e.payer)} · ${s.dg(e.date)} · ${e.cat}', size: 12, muted: true),
                const SizedBox(height: 6),
                Tx(s.fmt(e.amount), size: 20, w: bold),
                const SizedBox(height: 12),
                Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Tx(t('توزيع الحصص على الأفراد', 'Share per member'), size: 12, muted: true),
                      const SizedBox(height: 8),
                      for (final sh in e.shares)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              _avatar(sh.who[0], s.members.firstWhere((m) => m.key == sh.who, orElse: () => s.members.first).color, size: 30),
                              const SizedBox(width: 10),
                              Expanded(child: Tx('${label(sh.who)}  ${s.fmt(sh.amount)}', size: 13, w: semi)),
                              sh.paid
                                  ? Row(children: [const Icon(Icons.check_circle_outline, size: 16, color: Pal.green), const SizedBox(width: 4), Tx(t('مسدد', 'Paid'), size: 12, color: Pal.green)])
                                  : InkWell(
                                      onTap: () {
                                        sh.paid = true;
                                        s.changed();
                                      },
                                      child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: Pal.amber, borderRadius: BorderRadius.circular(8)), child: Text(t('تسوية', 'Settle'), style: const TextStyle(color: Colors.white, fontWeight: bold, fontSize: 12)))),
                            ])),
                    ])),
              ])),
      ])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ CALENDAR ═══════════════════════════
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalState();
}

class _CalState extends State<CalendarScreen> {
  DateTime cur = DateTime(kToday.year, kToday.month);
  DateTime sel = kToday;
  String filter = 'all', mode = 'grid';
  bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
  Color _col(Ev e) => e.kind == 'income' ? Pal.green : e.kind == 'loan' ? Pal.amber : Pal.red;

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final all = s.events.where((e) => filter == 'all' || e.kind == filter).toList();
    List<Ev> at(DateTime d) => all.where((e) => _same(e.date, d)).toList();
    final month = all.where((e) => e.date.year == cur.year && e.date.month == cur.month).toList()..sort((a, b) => a.date.compareTo(b.date));
    final oblig = month.where((e) => !e.income).fold(0.0, (a, e) => a + e.amount);
    final inflow = month.where((e) => e.income).fold(0.0, (a, e) => a + e.amount);
    final first = DateTime(cur.year, cur.month, 1);
    final start = DateTime(first.year, first.month, 1 - first.weekday % 7);
    final selEvents = at(sel);
    Widget cell(DateTime d) {
      final inMonth = d.month == cur.month, today = _same(d, kToday), isSel = _same(d, sel), es = at(d);
      return Expanded(
          child: GestureDetector(
              onTap: () => setState(() => sel = d),
              child: Container(
                  height: 66,
                  margin: const EdgeInsets.all(2),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: inMonth ? p.card2 : Colors.transparent, borderRadius: BorderRadius.circular(12), border: Border.all(color: today || isSel ? Pal.green : p.border.withAlpha(120), width: today ? 1.6 : 1)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      if (es.isNotEmpty) Container(width: 16, height: 16, alignment: Alignment.center, decoration: BoxDecoration(color: p.border, shape: BoxShape.circle), child: Text(s.dg('${es.length}'), style: TextStyle(fontSize: 9, color: p.text, fontWeight: bold))),
                      const Spacer(),
                      Tx(s.dg('${d.day}'), size: 12.5, w: bold, color: inMonth ? null : p.muted.withAlpha(110)),
                    ]),
                    const Spacer(),
                    if (es.isNotEmpty)
                      Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                          decoration: BoxDecoration(color: tint(_col(es.first), .2), borderRadius: BorderRadius.circular(5)),
                          child: Text(es.first.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 8.5, color: _col(es.first), fontWeight: bold))),
                  ]))));
    }

    Widget evTile(Ev e) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          IconBox(e.income ? Icons.south_west : e.kind == 'loan' ? Icons.layers_outlined : Icons.receipt_long_outlined, _col(e), size: 38),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(e.title, w: bold, size: 13), Tx(s.dg(ds(e.date)), size: 11, muted: true, mono: true)])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Tx(s.sar(e.amount), w: bold, size: 13, color: _col(e)),
            if (!e.income && e.ref != null)
              InkWell(
                  onTap: () {
                    if (e.ref is Bill) s.payBill(e.ref as Bill);
                    if (e.ref is Debt) s.payInstallment(e.ref as Debt);
                  },
                  child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(t('سداد فوري', 'Pay now'), style: const TextStyle(color: Pal.green, fontWeight: bold, fontSize: 12)))),
          ]),
        ]));

    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(t('التقويم المالي الذكي', 'Smart financial calendar'), Pal.green),
            const SizedBox(height: 14),
            Tx(t('مواعيد الاستحقاقات والتدفقات النقدية', 'Due dates & cash flows'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('رؤية شاملة للفواتير القادمة، أقساط القروض والتمويل، ومواعيد الرواتب والتدفقات النقدية مع إمكانية السداد الفوري.', 'A complete view of upcoming bills, loan instalments, salary dates and cash flows with instant payment.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: InkWell(onTap: () => setState(() => cur = DateTime(cur.year, cur.month + 1)), child: Container(height: 44, decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.chevron_right)))),
              const SizedBox(width: 8),
              Expanded(flex: 3, child: Container(height: 44, alignment: Alignment.center, decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(14)), child: Tx('${s.ar ? monthsAr[cur.month - 1] : monthsEn[cur.month - 1]} ${s.dg('${cur.year}')}', w: bold))),
              const SizedBox(width: 8),
              Expanded(child: InkWell(onTap: () => setState(() => cur = DateTime(cur.year, cur.month - 1)), child: Container(height: 44, decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.chevron_left)))),
              const SizedBox(width: 8),
              Btn(t('اليوم', 'Today'), onTap: () => setState(() {
                    cur = DateTime(kToday.year, kToday.month);
                    sel = kToday;
                  })),
            ]),
            const Divider(height: 28),
            Card2(pad: const EdgeInsets.all(14), child: Row(children: [Expanded(child: kv(context, t('إجمالي الالتزامات المستحقة', 'Total obligations due'), s.fmt(oblig), vc: Pal.red, size: 22)), const Icon(Icons.south_east, color: Pal.red)])),
            Card2(pad: const EdgeInsets.all(14), child: Row(children: [Expanded(child: kv(context, t('التدفقات النقدية المتوقعة', 'Expected cash inflows'), s.fmt(inflow), vc: Pal.green, size: 22)), const Icon(Icons.north_east, color: Pal.green)])),
            Card2(pad: const EdgeInsets.all(14), child: Row(children: [Expanded(child: kv(context, t('صافي السيولة النقدية المتوقع', 'Expected net liquidity'), s.fmt(inflow - oblig), size: 22)), const Icon(Icons.trending_up, color: Pal.blue)])),
          ])),
      Seg(opts: {'all': t('جميع المواعيد', 'All'), 'bill': t('الفواتير والاشتراكات', 'Bills'), 'loan': t('أقساط القروض', 'Loan instalments'), 'income': t('إيداعات الرواتب', 'Salary deposits')}, value: filter, onChanged: (v) => setState(() => filter = v)),
      const SizedBox(height: 8),
      Seg(opts: {'grid': t('عرض شبكي', 'Grid view'), 'list': t('قائمة المواعيد', 'Agenda list')}, value: mode, onChanged: (v) => setState(() => mode = v)),
      const SizedBox(height: 10),
      Card2(
          child: mode == 'grid'
              ? Column(children: [
                  Row(children: [for (var i = 0; i < 7; i++) Expanded(child: Tx(s.ar ? daysAr[i] : daysEn[i], size: 10.5, muted: true, align: TextAlign.center, lines: 1))]),
                  const SizedBox(height: 6),
                  for (var w = 0; w < 6; w++) Row(children: [for (var d = 0; d < 7; d++) cell(DateTime(start.year, start.month, start.day + w * 7 + d))]),
                ])
              : (month.isEmpty ? Empty(Icons.event_available_outlined, t('لا توجد مواعيد هذا الشهر', 'No events this month'), '') : Column(children: [for (final e in month) evTile(e)]))),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_note_outlined, color: Pal.green),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx('${t('مواعيد وتفاصيل يوم', 'Details for')} ${s.dg(ds(sel))}', w: bold, size: 16), Tx('${s.dg('${selEvents.length}')} ${t('التزامات مجدولة', 'scheduled items')}', size: 12, muted: true)])),
        ]),
        const SizedBox(height: 12),
        if (selEvents.isEmpty) Empty(Icons.schedule, t('لا توجد فواتير أو التزامات في هذا التاريخ', 'No bills or obligations on this date'), t('يوم خالٍ من المدفوعات المستحقة', 'A day free of due payments')),
        for (final e in selEvents) evTile(e),
      ])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ BACKUP & REPORTS ═══════════════════════════
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});
  @override
  State<BackupScreen> createState() => _BackupState();
}

class _BackupState extends State<BackupScreen> {
  String tab = 'backup';

  Future<void> _copy(String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) toast(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final liabilities = s.assets.length + s.debts.length + s.accounts.where((a) => a.type == AccType.credit).length;
    Widget count(String k, int v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Tx(k, muted: true, size: 13)), Tx(s.dg('$v'), w: bold)]));
    final inc = s.incomeSar, exp = s.expenseSar;
    final report = StringBuffer()
      ..writeln('MIZAN – ${t('التقرير المالي', 'Financial report')} (${ds(kToday)})')
      ..writeln('${t('صافي الثروة', 'Net worth')}: ${s.fmt(s.netWorth)}')
      ..writeln('${t('الأصول', 'Assets')}: ${s.fmt(s.assetsBase)}')
      ..writeln('${t('الديون', 'Debts')}: ${s.fmt(s.debtsBase)}')
      ..writeln('${t('الدخل', 'Income')}: ${s.money(inc)}')
      ..writeln('${t('المصروفات', 'Expenses')}: ${s.money(exp)}');
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(t('النسخ الاحتياطي والاستيراد والتصدير', 'Backup, import & export'), Pal.green),
            const SizedBox(height: 14),
            Tx(t('أمان البيانات والتقارير المالية المعتمدة', 'Data safety & certified financial reports'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('تصدير واستعادة كاملة لدفتر الأستاذ المالي المشفر، استيراد كشوف الحسابات البنكية CSV، وطباعة التقارير المالية.', 'Full export and restore of the financial ledger, CSV bank-statement import and printable financial reports.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Seg(opts: {'backup': t('النسخ والاستعادة', 'Backup & restore'), 'csv': t('استيراد/تصدير CSV', 'CSV import/export'), 'report': t('التقرير المالي', 'Financial report')}, value: tab, onChanged: (v) => setState(() => tab = v)),
          ])),
      if (tab == 'backup') ...[
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('تصدير نسخة احتياطية كاملة', 'Export full backup'), size: 17, w: bold), Tx(t('ملف JSON معتمد يحتوي كافة الحسابات والقيود والديون', 'Certified JSON file with all accounts, entries and debts'), size: 12, muted: true)])),
            const IconBox(Icons.download, Pal.green),
          ]),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                count(t('الحسابات المالية:', 'Financial accounts:'), s.accounts.length),
                count(t('القيود والمعاملات:', 'Entries & transactions:'), s.txns.length),
                count(t('الميزانيات وأهداف الادخار:', 'Budgets & savings goals:'), s.budgets.length + s.goals.length),
                count(t('الأصول والالتزامات:', 'Assets & liabilities:'), liabilities),
              ])),
          const SizedBox(height: 14),
          Btn(t('تحميل ملف النسخة الاحتياطية (JSON)', 'Download backup file (JSON)'), icon: Icons.download, full: true, onTap: () => _copy(s.exportJson(), t('تم نسخ النسخة الاحتياطية (JSON) إلى الحافظة', 'Backup JSON copied to clipboard'))),
        ])),
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('استعادة من نسخة احتياطية', 'Restore from backup'), size: 17, w: bold), Tx(t('استرجاع كافة السجلات مع فحص مسبق لسلامة الملف', 'Restore all records after validating the file'), size: 12, muted: true)])),
            const IconBox(Icons.upload, Pal.amber),
          ]),
          const SizedBox(height: 14),
          InkWell(
              onTap: () async {
                final src = await _pasteDialog(context, t('استعادة من نسخة احتياطية', 'Restore from backup'), '{ "app": "mizan", ... }');
                if (src == null || src.trim().isEmpty) return;
                final err = s.restore(src);
                if (mounted) toast(context, err == null ? t('تمت الاستعادة بنجاح', 'Restore completed') : '${t('ملف غير صالح', 'Invalid file')}: $err');
              },
              child: DashedBox(color: p.muted, child: SizedBox(height: 150, width: double.infinity, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.upload_outlined, size: 44, color: p.muted), const SizedBox(height: 10), Tx(t('اختر ملف النسخة الاحتياطية (.json)', 'Choose backup file (.json)'), w: semi)])))),
        ])),
      ],
      if (tab == 'csv')
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(t('استيراد / تصدير CSV', 'CSV import / export'), size: 17, w: bold),
          const SizedBox(height: 6),
          Tx(t('الصيغة: date,title,type,amount,account,category', 'Format: date,title,type,amount,account,category'), size: 12, muted: true, mono: true),
          const SizedBox(height: 14),
          Btn(t('تصدير المعاملات (CSV)', 'Export transactions (CSV)'), icon: Icons.download, full: true, onTap: () => _copy(s.exportCsv(), t('تم نسخ CSV إلى الحافظة', 'CSV copied to clipboard'))),
          const SizedBox(height: 10),
          Btn(t('استيراد كشف حساب بنكي (CSV)', 'Import bank statement (CSV)'), icon: Icons.upload, soft: true, color: Pal.amber, full: true, onTap: () async {
            final src = await _pasteDialog(context, t('استيراد CSV', 'Import CSV'), 'date,title,type,amount\n2026-12-16,Coffee,expense,18');
            if (src == null || src.trim().isEmpty) return;
            final n = s.importCsv(src);
            if (mounted) toast(context, '${t('تم استيراد', 'Imported')} ${s.dg('$n')} ${t('قيد', 'rows')}');
          }),
        ])),
      if (tab == 'report')
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(t('التقرير المالي', 'Financial report'), size: 17, w: bold),
          const SizedBox(height: 4),
          Tx('${t('بتاريخ', 'As of')} ${s.dg(ds(kToday))}', size: 12, muted: true, mono: true),
          const Divider(height: 26),
          Tx(t('قائمة المركز المالي', 'Statement of financial position'), size: 13, color: Pal.green, w: bold),
          const SizedBox(height: 8),
          kv(context, t('السيولة', 'Liquidity'), s.money(s.liquidSar)),
          const SizedBox(height: 10),
          kv(context, t('الأصول المادية', 'Physical assets'), s.money(s.physSar)),
          const SizedBox(height: 10),
          kv(context, t('الالتزامات', 'Liabilities'), s.money(s.debtSar), vc: Pal.red),
          const SizedBox(height: 10),
          kv(context, t('صافي الثروة', 'Net worth'), s.fmt(s.netWorth), vc: Pal.green, size: 22),
          const Divider(height: 26),
          Tx(t('قائمة الدخل (الفترة الحالية)', 'Income statement (current period)'), size: 13, color: Pal.green, w: bold),
          const SizedBox(height: 8),
          kv(context, t('الدخل', 'Income'), s.money(inc), vc: Pal.green),
          const SizedBox(height: 10),
          kv(context, t('المصروفات', 'Expenses'), s.money(exp), vc: Pal.red),
          const SizedBox(height: 10),
          kv(context, t('صافي الوفر', 'Net savings'), s.money(inc - exp)),
          const SizedBox(height: 16),
          Btn(t('طباعة / نسخ التقرير', 'Print / copy report'), icon: Icons.print_outlined, full: true, onTap: () => _copy(report.toString(), t('تم نسخ التقرير', 'Report copied'))),
        ])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ CASH ═══════════════════════════
class CashScreen extends StatelessWidget {
  const CashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final wallets = s.accounts.where((a) => a.type == AccType.cash && a.active).toList();
    final ids = wallets.map((a) => a.id).toSet();
    final total = wallets.fold(0.0, (a, w) => a + w.bal);
    final withdrawals = s.txns.where((x) => x.type == TType.transfer && ids.contains(x.to)).fold(0.0, (a, x) => a + x.amount);
    final spent = s.txns.where((x) => x.type == TType.expense && ids.contains(x.account)).fold(0.0, (a, x) => a + x.amount);
    final moves = s.txns.where((x) => ids.contains(x.account) || ids.contains(x.to)).toList()..sort((a, b) => b.date.compareTo(a.date));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const IconBox(Icons.account_balance_wallet_outlined, Pal.amber),
              const SizedBox(width: 12),
              Expanded(child: Tx(t('إدارة النقدية (الكاش)', 'Cash management'), size: 22, w: bold)),
            ]),
            const SizedBox(height: 10),
            Tx(t('نظام تتبع وإدارة النقدية الفيزيائية، سحوبات الصراف الآلي، ومطابقة الدرج بدون ازدواج محاسبي', 'Track physical cash, ATM withdrawals and drawer reconciliation without double counting'), size: 13, muted: true),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              Btn(t('تسجيل سحب كاش', 'Record cash withdrawal'), icon: Icons.south_west, color: Pal.amber, onTap: () => cashWithdrawForm(context)),
              Btn(t('صرف نقدي', 'Cash spending'), icon: Icons.north_east, color: Pal.red, onTap: () => cashSpendForm(context)),
            ]),
            const SizedBox(height: 16),
            Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: tint(Pal.amber, .08), border: Border.all(color: tint(Pal.amber, .5)), borderRadius: BorderRadius.circular(18)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.shield_outlined, color: Pal.amber),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Tx(t('قاعدة محاسبية جوهرية: فصل السحب عن المصروف', 'Core rule: separate withdrawals from spending'), w: bold, color: Pal.amber, size: 13),
                    const SizedBox(height: 6),
                    Tx(t('سحب الأموال من البنك إلى المحفظة النقدية هو مجرد "تحويل داخلي" بين أصولك؛ لا تنقص ثروتك ولا تُسجل كمصروف. يُسجل المصروف فقط عند دفع النقد للمتاجر أو الأفراد.', 'Withdrawing money from the bank into the cash wallet is just an "internal transfer" between your assets; it does not reduce wealth and is not an expense. Spending is recorded only when cash is paid to shops or people.'), size: 12.5, muted: true),
                  ])),
                ])),
          ])),
      Card2(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('إجمالي النقدية في اليد', 'Total cash in hand'), size: 13, muted: true), const SizedBox(height: 8), Tx(s.fmt(total), size: 30, w: bold), const SizedBox(height: 4), Tx('${t('موزعة على', 'Across')} ${s.dg('${wallets.length}')} ${t('محفظة نقدية', 'cash wallets')}', size: 12, muted: true)])),
      Card2(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('سحوبات الصراف المسجلة (تحويلات)', 'Recorded ATM withdrawals (transfers)'), size: 13, muted: true), const SizedBox(height: 8), Tx(s.fmt(withdrawals), size: 30, w: bold, color: Pal.green), const SizedBox(height: 4), Row(children: [const Icon(Icons.check, size: 16, color: Pal.green), const SizedBox(width: 4), Tx(t('لا تؤثر على إجمالي المصروفات', 'Does not affect total expenses'), size: 12, color: Pal.green)])])),
      Card2(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('المصروفات النقدية الفعلية', 'Actual cash expenses'), size: 13, muted: true), const SizedBox(height: 8), Tx(s.fmt(spent), size: 30, w: bold, color: Pal.red), const SizedBox(height: 4), Tx(t('مدفوعات مباشرة تمت من الكاش', 'Payments made directly in cash'), size: 12, muted: true)])),
      Sec(t('المحافظ النقدية (الكاش)', 'Cash wallets'), action: '+ ${t('إضافة محفظة نقدية جديدة', 'Add new cash wallet')}', onAction: () => cashWalletForm(context)),
      for (final w in wallets)
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconBox(Icons.account_balance_wallet_outlined, Pal.amber, size: 50),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(w.name, w: bold, size: 16), Tx(w.owner, size: 12, color: Pal.amber)])),
            Tx('SAR', size: 12, muted: true, mono: true),
          ]),
          const SizedBox(height: 16),
          Tx(t('الرصيد الحالي', 'Current balance'), size: 12, muted: true),
          const SizedBox(height: 4),
          Tx(s.sar(w.bal), size: 28, w: bold),
          const Divider(height: 28),
          Wrap(spacing: 10, runSpacing: 10, children: [
            Btn(t('جرد ومطابقة النقدية', 'Count & reconcile'), icon: Icons.balance_outlined, soft: true, onTap: () => reconcileForm(context, w)),
            Btn('+ ${t('سحب كاش', 'Withdraw')}', soft: true, color: p.muted, onTap: () => cashWithdrawForm(context)),
          ]),
        ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('سجل حركة النقدية والمطابقات', 'Cash movement & reconciliation log'), size: 17, w: bold),
        const SizedBox(height: 8),
        if (moves.isEmpty) Empty(Icons.receipt_long_outlined, t('لا توجد حركات نقدية', 'No cash movements'), ''),
        for (final x in moves) txnTile(context, x),
      ])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ AI ADVISOR ═══════════════════════════
class AiScreen extends StatefulWidget {
  const AiScreen({super.key});
  @override
  State<AiScreen> createState() => _AiState();
}

class _AiState extends State<AiScreen> {
  bool ocr = false, typing = false;
  final ctrl = TextEditingController();

  Future<void> _send(String q) async {
    if (q.trim().isEmpty) return;
    final s = context.s;
    s.chat.add(ChatMsg(true, q.trim()));
    ctrl.clear();
    setState(() => typing = true);
    s.changed();
    await Future.delayed(const Duration(milliseconds: 700));
    s.chat.add(ChatMsg(false, s.advise(q))); // ← replace with a Gemini / Claude API call
    if (mounted) setState(() => typing = false);
    s.changed();
  }

  Future<void> _scan() async {
    final s = context.s, t = context.t;
    // Demo OCR result. Wire image_picker + google_mlkit_text_recognition here to parse a real receipt.
    final r = await askForm(context, t('نتيجة مسح الإيصال (راجع وأكّد)', 'Scanned receipt (review & confirm)'), [
      F('title', t('التاجر', 'Merchant'), init: 'Panda Hypermarket'),
      F('amount', t('الإجمالي (ر.س)', 'Total (SAR)'), kind: 'num', init: '214.50'),
      F('category', t('التصنيف', 'Category'), opts: catOpts, init: 'Food & Groceries'),
      F('date', t('التاريخ', 'Date'), init: ds(kToday)),
    ], ok: t('تحويل إلى قيد محاسبي', 'Convert to ledger entry'));
    if (r == null || parseNum(r['amount']) <= 0) return;
    s.addTxn(Txn(s.uid(), r['title']!, r['date']!, TType.expense, parseNum(r['amount']), s.mainChecking.id, r['category']!, party: r['title']!));
    if (mounted) toast(context, t('تم إنشاء القيد من الإيصال', 'Entry created from receipt'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final suggestions = [
      t('قم بإجراء فحص شامل للملاءة المالية ومعدل الادخار ومصروفاتي الحالية', 'Run a full health check of my solvency, savings rate and current spending'),
      t('احسب مقدار الزكاة الشرعية المستحقة على أموالي النقدية والذهب والصكوك', 'Calculate the zakat due on my cash, gold and sukuk'),
      t('كيف يمكنني تقليص مصاريف المطاعم والترفيه لرفع فائض الادخار إلى 30%؟', 'How can I cut dining and leisure to raise my savings rate to 30%?'),
      t('أريد خطة مالية لسداد أقساط التمويل وبناء صندوق طوارئ يكفي 6 أشهر', 'I want a plan to repay my financing and build a 6-month emergency fund'),
    ];
    final msgs = [ChatMsg(false, s.greeting), ...s.chat];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(t('مركز ميزان للذكاء الاصطناعي', 'Mizan AI centre'), Pal.green),
            const SizedBox(height: 14),
            Tx(t('المستشار المالي ومسح الإيصالات الذكي', 'Financial advisor & smart receipt scanner'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('استشارات مالية معتمدة على دفتر الأستاذ الفعلي، حساب الزكاة الشرعية، وتحويل الإيصالات الورقية فوراً إلى قيود محاسبية.', 'Advice grounded in your real ledger, zakat calculation, and instant conversion of paper receipts into accounting entries.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Seg(opts: {'chat': '🤖 ${t('المستشار الذكي', 'Smart advisor')}', 'ocr': '📷 ${t('ماسح الإيصالات (OCR)', 'Receipt scanner (OCR)')}'}, value: ocr ? 'ocr' : 'chat', onChanged: (v) => setState(() => ocr = v == 'ocr')),
          ])),
      if (ocr)
        Card2(
            child: Column(children: [
          const IconBox(Icons.photo_camera_outlined, Pal.green, size: 60),
          const SizedBox(height: 14),
          Tx(t('ماسح الإيصالات (OCR)', 'Receipt scanner (OCR)'), size: 17, w: bold),
          const SizedBox(height: 6),
          Tx(t('صوّر إيصال الشراء ليتم استخراج التاجر والمبلغ والتاريخ وتصنيفها تلقائياً ثم تأكيد القيد.', 'Photograph a receipt to extract merchant, amount and date, auto-categorise it, then confirm the entry.'), size: 13, muted: true, align: TextAlign.center),
          const SizedBox(height: 16),
          Btn(t('مسح إيصال (تجريبي)', 'Scan receipt (demo)'), icon: Icons.document_scanner_outlined, full: true, onTap: _scan),
        ]))
      else ...[
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.auto_awesome, color: Pal.green, size: 20), const SizedBox(width: 8), Tx(t('أسئلة واستشارات مقترحة', 'Suggested questions'), w: bold)]),
          const SizedBox(height: 12),
          for (final q in suggestions)
            InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _send(q),
                child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(16), color: p.card2.withAlpha(90)),
                    child: Row(children: [const Icon(Icons.circle, size: 8, color: Pal.green), const SizedBox(width: 10), Expanded(child: Tx(q, size: 13, w: semi))]))),
        ])),
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(t('البيانات المتاحة للمستشار', 'Data available to the advisor'), size: 13, muted: true, w: semi),
          const SizedBox(height: 10),
          Row(children: [Expanded(child: Tx(t('صافي الثروة:', 'Net worth:'), muted: true)), Tx(s.fmt(s.netWorth), w: bold)]),
          const SizedBox(height: 6),
          Row(children: [Expanded(child: Tx(t('السيولة النقدية:', 'Cash liquidity:'), muted: true)), Tx(s.money(s.availSar), w: bold, color: Pal.green)]),
          const SizedBox(height: 6),
          Row(children: [Expanded(child: Tx(t('معدل الادخار:', 'Savings rate:'), muted: true)), Tx(s.pc(s.incomeSar > 0 ? (s.incomeSar - s.expenseSar) / s.incomeSar * 100 : 0), w: bold)]),
        ])),
        Card2(
            child: Column(children: [
          for (final m in msgs)
            Align(
                alignment: m.user ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: m.user ? tint(Pal.green, .2) : p.card2, borderRadius: BorderRadius.circular(18)),
                    child: boldText(context, m.text, size: 13.5))),
          if (typing) Align(alignment: AlignmentDirectional.centerStart, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Tx('…', size: 20, muted: true))),
          const SizedBox(height: 4),
          Row(children: [
            InkWell(
                onTap: () => _send(ctrl.text),
                child: Container(width: 50, height: 50, decoration: BoxDecoration(color: Pal.green, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.send, color: Colors.white))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: ctrl, onSubmitted: _send, decoration: InputDecoration(hintText: t('اطرح سؤالاً مالياً (مثال: كيف أوزع مدخراتي بين الصكوك؟)', 'Ask a financial question (e.g. how should I split savings across sukuk?)')))),
          ]),
        ])),
      ],
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ SETTINGS ═══════════════════════════
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  late final name = TextEditingController(text: context.s.uname);
  late final mail = TextEditingController(text: context.s.email);
  late final phone = TextEditingController(text: context.s.phone);
  late final tz = TextEditingController(text: context.s.tz);

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    Widget lbl(String x) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Tx(x, size: 13, w: semi));
    Widget lang(String label, bool ar) => Expanded(
        child: InkWell(
            onTap: () {
              s.ar = ar;
              s.changed();
            },
            child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: s.ar == ar ? Pal.green : p.card2, borderRadius: BorderRadius.circular(14)),
                child: Text(label, style: TextStyle(fontWeight: bold, color: s.ar == ar ? Colors.white : p.text)))));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الإعدادات', 'Settings'), sub: t('تخصيص الملف الشخصي، الأمان ورمز PIN، العملة الأساسية، وسجل التدقيق والامتثال', 'Customise profile, security & PIN, base currency, and the audit & compliance log')),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.person_outline, color: Pal.green), const SizedBox(width: 10), Tx(t('الملف الشخصي والتفضيلات', 'Profile & preferences'), size: 17, w: bold)]),
        const Divider(height: 26),
        lbl(t('اسم المستخدم', 'Username')),
        TextField(controller: name),
        lbl(t('البريد الإلكتروني', 'Email')),
        TextField(controller: mail, keyboardType: TextInputType.emailAddress),
        lbl(t('رقم الهاتف', 'Phone')),
        TextField(controller: phone, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr),
        lbl(t('المنطقة الزمنية', 'Time zone')),
        TextField(controller: tz),
        lbl(t('لغة التطبيق', 'App language')),
        Row(children: [lang('العربية (RTL)', true), const SizedBox(width: 10), lang('English (LTR)', false)]),
        lbl(t('العملة الأساسية', 'Base currency')),
        Pick(
            value: s.base,
            opts: {'USD': '(\$) USD - US Dollar', 'SAR': '(ر.س) SAR - Saudi Riyal'},
            onChanged: (v) {
              s.base = v;
              s.changed();
            }),
        const Divider(height: 30),
        Row(children: [
          Checkbox(
              value: s.pinOn,
              onChanged: (v) async {
                if (v == true) {
                  final r = await askForm(context, t('تعيين رمز PIN (4 أرقام)', 'Set a 4-digit PIN'), [F('pin', 'PIN', kind: 'num')]);
                  if (r == null || r['pin']!.length < 4) return;
                  s.pin = r['pin']!;
                  s.pinOn = true;
                } else {
                  s.pinOn = false;
                }
                s.changed();
              }),
          const SizedBox(width: 6),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('قفل برمز PIN', 'PIN lock'), w: bold), Tx(t('تفعيل قفل التطبيق برمز حماية خاص', 'Lock the app with a private PIN when it goes to background'), size: 12, muted: true)])),
        ]),
        const SizedBox(height: 14),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: Btn(t('حفظ', 'Save'), onTap: () {
              s.uname = name.text;
              s.email = mail.text;
              s.phone = phone.text;
              s.tz = tz.text;
              s.changed();
              toast(context, t('تم حفظ الإعدادات', 'Settings saved'));
            })),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('المظهر', 'Appearance'), size: 17, w: bold),
        const SizedBox(height: 12),
        InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              s.dark = !s.dark;
              s.changed();
            },
            child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(s.dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined, color: Pal.amber), const SizedBox(width: 10), Tx(s.dark ? t('الوضع الفاتح', 'Light mode') : t('الوضع الداكن', 'Dark mode'), w: bold)]))),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('إعادة ضبط البيانات', 'Reset data'), size: 17, w: bold),
        const SizedBox(height: 6),
        Tx(t('استعادة البيانات التجريبية الشاملة وحذف السجلات المحلية.', 'Restore the full demo data and delete local records.'), size: 12.5, muted: true),
        const SizedBox(height: 12),
        InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              if (await confirmBox(context, t('سيتم حذف كل التعديلات واستعادة البيانات التجريبية. متابعة؟', 'All changes will be discarded and demo data restored. Continue?'))) s.reset();
            },
            child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(color: tint(Pal.red, .08), border: Border.all(color: Pal.red), borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.restart_alt, color: Pal.red), const SizedBox(width: 10), Tx(t('استعادة البيانات التجريبية', 'Restore demo data'), w: bold, color: Pal.red)]))),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconBox(Icons.description_outlined, Pal.green, size: 38),
          const SizedBox(width: 12),
          Expanded(child: Tx('${t('سجل التدقيق والامتثال المحاسبي', 'Accounting audit & compliance log')} (${s.dg('${s.audit.length}')})', size: 16, w: bold)),
        ]),
        const SizedBox(height: 6),
        Tx(t('سجل محاسبي غير قابل للتعديل', 'Immutable accounting log'), size: 12, muted: true),
        const Divider(height: 24),
        for (final a in s.audit.take(30)) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Tx(s.dg(a), size: 11.5, mono: true, muted: true)),
      ])),
      const AppFooter(),
    ]);
  }
}
