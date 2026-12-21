import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';
import 'integrations.dart';

Widget _avatar(String label, Color color, {double size = 44}) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * .3)),
    child: Text(label.isEmpty ? '?' : label.characters.first, style: const TextStyle(color: Colors.white, fontWeight: bold, fontSize: 18)));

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
    final people = s.members.where((m) => m.key != 'shared').toList();
    final r = await askForm(c, t('تسجيل مصروف مشترك', 'Record shared expense'), [
      F('title', t('الوصف', 'Description')),
      F('amount', '${t('المبلغ الإجمالي', 'Total amount')} (${s.cc})', kind: 'num'),
      F('payer', t('سددها', 'Paid by'), opts: {for (final m in people) m.key: s.memberLabel(m)}),
      F('cat', t('التصنيف', 'Category'), opts: catOpts(s), init: 'Entertainment & Outings'),
      F('date', t('التاريخ', 'Date'), kind: 'date', init: ds(kToday)),
    ]);
    if (r == null || r['title']!.isEmpty || parseNum(r['amount']) <= 0) return;
    final amt = parseNum(r['amount']), each = amt / people.length;
    s.shared.insert(0, SharedExp(s.uid(), r['title']!, r['payer']!, r['date']!, r['cat']!, amt, [for (final m in people) Share(m.key, each, m.key == r['payer'])]));
    s.changed();
  }

  Future<void> _addMember(BuildContext c) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, t('إضافة فرد للأسرة', 'Add family member'), [
      F('name', t('الاسم', 'Name')),
      F('role', t('الدور', 'Role'), opts: {'SPOUSE': t('شريك الحياة', 'Spouse'), 'CHILD': t('ابن / ابنة', 'Child'), 'OTHER': t('آخر', 'Other')}),
      F('allow', '${t('المصروف الشهري (للأبناء)', 'Monthly allowance (children)')} (${s.cc})', kind: 'num', init: '0'),
    ]);
    if (r == null || r['name']!.isEmpty) return;
    final role = r['role']!;
    final color = [Pal.blue, Pal.amber, Pal.violet, Pal.teal][s.members.length % 4];
    s.members.insert(s.members.length - 1,
        Member(s.uid(), r['name']!, role, role == 'CHILD' ? 'ابن / ابنة (مصروف محدد)' : (role == 'SPOUSE' ? 'شريك الحياة' : 'عضو'), role == 'CHILD' ? 'Child (fixed allowance)' : (role == 'SPOUSE' ? 'Life partner' : 'Member'), color, 0,
            allowance: parseNum(r['allow'])));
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
    Member memberOf(String key) => s.members.firstWhere((m) => m.key == key, orElse: () => s.members.first);
    String label(String key) => s.memberLabel(memberOf(key));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(s.uname.trim().isEmpty ? t('مساحة عائلتي المالية', 'My family finance space') : t('مساحة مالية — ${s.uname.trim()}', 'Finance space — ${s.uname.trim()}'), Pal.green),
            const SizedBox(height: 14),
            Tx(t('إدارة ميزانية ونفقات الأسرة', 'Family budget & expenses'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('قسّم المصاريف المشتركة بين أفراد الأسرة، وتابع مصروف الأبناء، وسوِّ المستحقات بينهم بدقة.', 'Split shared expenses between family members, track kids\' allowances and settle balances accurately.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              Btn(t('إضافة فرد للأسرة', 'Add family member'), icon: Icons.person_add_alt, soft: true, color: p.text, onTap: () => _addMember(context)),
              Btn(t('تسجيل مصروف مشترك', 'Record shared expense'), icon: Icons.add, onTap: () => _addExpense(context)),
            ]),
            const Divider(height: 30),
            Row(children: [Expanded(child: kv(context, t('أفراد الأسرة', 'Members'), s.dg('${s.members.where((m) => m.key != 'shared').length}'), size: 24)), Expanded(child: kv(context, t('إجمالي المصاريف المشتركة', 'Total shared expenses'), s.nat(total), size: 20, vc: Pal.green))]),
            const SizedBox(height: 16),
            Row(children: [Expanded(child: kv(context, t('أرصدة بانتظار التسوية', 'Pending settlements'), s.nat(pending), size: 20, vc: Pal.amber)), Expanded(child: kv(context, t('نسبة السداد', 'Settlement progress'), s.pc(closure), size: 24))]),
          ])),
      Sec(t('أفراد العائلة والأدوار والمصروف', 'Members, roles & spending'), icon: Icons.shield_outlined),
      for (final m in s.members)
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _avatar(s.memberLabel(m), m.color),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(s.memberLabel(m), w: bold, size: 16), Tx(t(m.roleAr, m.roleEn), size: 12, muted: true)])),
            Tag(s.badgeName(m.badge), m.badge == 'CHILD' || m.badge == 'OTHER' ? Pal.amber : Pal.green),
            if (m.key != 'me' && m.key != 'shared')
              IconBtn(Icons.delete_outline, () async {
                if (await confirmBox(context, t('حذف هذا الفرد من الأسرة؟', 'Remove this family member?'))) {
                  s.members.remove(m);
                  s.changed();
                }
              }),
          ]),
          const Divider(height: 26),
          if (m.badge == 'CHILD' && m.allowance > 0) ...[
            Row(children: [Expanded(child: Tx(t('المصروف هذا الشهر:', 'Spent this month:'), size: 12.5, muted: true)), Tx(s.nat(m.spent), w: bold)]),
            const SizedBox(height: 8),
            Meter(m.allowance > 0 ? m.spent / m.allowance : 0.0, Pal.amber, h: 7),
            const SizedBox(height: 6),
            Row(children: [Expanded(child: Tx(s.pc(m.allowance > 0 ? m.spent / m.allowance * 100 : 0), size: 12, muted: true)), Tx('${t('المصروف الشهري:', 'Monthly allowance:')} ${s.nat(m.allowance)}', size: 12, muted: true)]),
            const SizedBox(height: 12),
            Btn(t('تحويل المصروف الآن', 'Pay allowance now'), icon: Icons.send_outlined, soft: true, full: true, onTap: () {
              final a = s.mainAccount;
              if (a == null) {
                toast(context, t('أضف حساباً أولاً', 'Add an account first'));
                return;
              }
              s.addTxn(Txn(s.uid(), '${t('مصروف', 'Allowance')} – ${s.memberLabel(m)}', ds(kToday), TType.expense, s.convert(m.allowance, s.cc, a.cur), a.id, 'Other', member: m.key));
              m.spent += m.allowance;
              s.changed();
              toast(context, t('تم تسجيل المصروف', 'Allowance recorded'));
            }),
          ] else
            Row(children: [Expanded(child: Tx(t('المصروفات المنسوبة:', 'Attributed expenses:'), size: 12.5, muted: true)), Tx(s.nat(m.unsettled), w: bold)]),
        ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.swap_horiz, color: Pal.green), const SizedBox(width: 8), Expanded(child: Tx(t('تسوية المستحقات بين الأفراد', 'Settle balances between members'), size: 16, w: bold))]),
        const SizedBox(height: 12),
        if (debts.isEmpty) Tx(t('لا توجد مستحقات معلقة ✓', 'No pending balances ✓'), muted: true),
        for (final d in debts)
          Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                Row(children: [
                  const Icon(Icons.circle, size: 10, color: Pal.amber),
                  const SizedBox(width: 6),
                  Expanded(child: Tx('${label(d.$2.who)} ${t('يدين لـ', 'owes')} ${label(d.$1.payer)}', w: semi, size: 13)),
                  Tx(s.nat(d.$2.amount), w: bold, color: Pal.amber),
                ]),
                const SizedBox(height: 10),
                Btn(t('تسوية وسداد المبلغ', 'Settle & pay'), full: true, onTap: () {
                  d.$2.paid = true;
                  s.log('تسوية ${d.$1.title}', 'settle ${d.$1.title}');
                  s.changed();
                }),
              ])),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.pie_chart_outline, color: Pal.green), const SizedBox(width: 8), Expanded(child: Tx(t('سجل المصاريف المشتركة', 'Shared expenses'), size: 16, w: bold))]),
        const SizedBox(height: 12),
        Seg(opts: {'all': t('الكل', 'All'), 'pending': t('معلقة', 'Pending'), 'settled': t('مسوّاة', 'Settled')}, value: filter, onChanged: (v) => setState(() => filter = v)),
        const SizedBox(height: 10),
        if (list.isEmpty) Empty(Icons.groups_outlined, t('لا توجد مصاريف مشتركة', 'No shared expenses'), ''),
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
                Tx('${t('سددها:', 'Paid by:')} ${label(e.payer)} · ${s.dg(e.date)} · ${s.catName(e.cat)}', size: 12, muted: true),
                const SizedBox(height: 6),
                Tx(s.nat(e.amount), size: 20, w: bold),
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
                              _avatar(label(sh.who), memberOf(sh.who).color, size: 30),
                              const SizedBox(width: 10),
                              Expanded(child: Tx('${label(sh.who)}  ${s.nat(sh.amount)}', size: 13, w: semi)),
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
                Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconBtn(Icons.delete_outline, () async {
                      if (await confirmBox(context, t('حذف هذا المصروف المشترك؟', 'Delete this shared expense?'))) {
                        s.shared.remove(e);
                        s.changed();
                      }
                    })),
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
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(e.title, w: bold, size: 13), Tx(s.dg(ds(e.date)), size: 11, muted: true)])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Tx(s.nat(e.amount), w: bold, size: 13, color: _col(e)),
            if (!e.income && e.ref != null)
              InkWell(
                  onTap: () {
                    if (e.ref is Bill) payBillForm(context, e.ref as Bill);
                    if (e.ref is Debt) payDebtForm(context, e.ref as Debt);
                  },
                  child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(t('سداد فوري', 'Pay now'), style: const TextStyle(color: Pal.green, fontWeight: bold, fontSize: 12)))),
          ]),
        ]));

    final prevIcon = s.ar ? Icons.chevron_right : Icons.chevron_left;
    final nextIcon = s.ar ? Icons.chevron_left : Icons.chevron_right;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(t('التقويم المالي', 'Financial calendar'), Pal.green),
            const SizedBox(height: 14),
            Tx(t('مواعيد الاستحقاقات والتدفقات النقدية', 'Due dates & cash flows'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('رؤية شاملة للفواتير القادمة وأقساط الديون ومواعيد الراتب مع إمكانية السداد الفوري.', 'See upcoming bills, loan instalments and salary dates, with instant payment.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: InkWell(onTap: () => setState(() => cur = DateTime(cur.year, cur.month - 1)), child: Container(height: 44, decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(14)), child: Icon(prevIcon)))),
              const SizedBox(width: 8),
              Expanded(flex: 3, child: Container(height: 44, alignment: Alignment.center, decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(14)), child: Tx('${s.ar ? monthsAr[cur.month - 1] : monthsEn[cur.month - 1]} ${s.dg('${cur.year}')}', w: bold))),
              const SizedBox(width: 8),
              Expanded(child: InkWell(onTap: () => setState(() => cur = DateTime(cur.year, cur.month + 1)), child: Container(height: 44, decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(14)), child: Icon(nextIcon)))),
              const SizedBox(width: 8),
              Btn(t('اليوم', 'Today'), onTap: () => setState(() {
                    cur = DateTime(kToday.year, kToday.month);
                    sel = kToday;
                  })),
            ]),
            const Divider(height: 28),
            Card2(pad: const EdgeInsets.all(14), child: Row(children: [Expanded(child: kv(context, t('التزامات الشهر', 'Obligations this month'), s.nat(oblig), vc: Pal.red, size: 20)), const Icon(Icons.south_east, color: Pal.red)])),
            Card2(pad: const EdgeInsets.all(14), child: Row(children: [Expanded(child: kv(context, t('تدفقات نقدية متوقعة', 'Expected inflows'), s.nat(inflow), vc: Pal.green, size: 20)), const Icon(Icons.north_east, color: Pal.green)])),
            Card2(pad: const EdgeInsets.all(14), child: Row(children: [Expanded(child: kv(context, t('صافي السيولة المتوقع', 'Expected net liquidity'), s.nat(inflow - oblig), size: 20)), const Icon(Icons.trending_up, color: Pal.blue)])),
          ])),
      Seg(opts: {'all': t('الكل', 'All'), 'bill': t('الفواتير', 'Bills'), 'loan': t('أقساط الديون', 'Instalments'), 'income': t('الرواتب', 'Salaries')}, value: filter, onChanged: (v) => setState(() => filter = v)),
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
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx('${t('تفاصيل يوم', 'Details for')} ${s.dg(ds(sel))}', w: bold, size: 16), Tx('${s.dg('${selEvents.length}')} ${t('التزامات مجدولة', 'scheduled items')}', size: 12, muted: true)])),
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

  Future<void> _share(String name, String content, String mime) async {
    final s = context.s;
    try {
      await s.runExternal(() => Files.shareText(name, content, mime: mime));
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final liabilities = s.assets.length + s.debts.length + s.accounts.where((a) => a.type == AccType.credit).length;
    Widget count(String k, int v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Tx(k, muted: true, size: 13)), Tx(s.dg('$v'), w: bold)]));
    final inc = s.incomeL, exp = s.expenseL;
    final report = StringBuffer()
      ..writeln('${t('ميزان – التقرير المالي', 'Mizan – Financial report')} (${ds(kToday)})')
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
            Tx(t('أمان البيانات والتقارير المالية', 'Data safety & financial reports'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('احفظ نسخة كاملة من دفترك كملف، واستورد كشوف الحسابات بصيغة CSV، وشارك التقارير المالية.', 'Save a full backup of your ledger as a file, import CSV statements and share financial reports.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Seg(opts: {'backup': t('النسخ والاستعادة', 'Backup & restore'), 'csv': t('استيراد/تصدير CSV', 'CSV import/export'), 'report': t('التقرير المالي', 'Financial report')}, value: tab, onChanged: (v) => setState(() => tab = v)),
          ])),
      if (tab == 'backup') ...[
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('تصدير نسخة احتياطية كاملة', 'Export full backup'), size: 17, w: bold), Tx(t('ملف JSON يحتوي جميع الحسابات والمعاملات والديون (بدون رمز PIN أو مفتاح Gemini)', 'JSON file with all accounts, transactions and debts (no PIN or Gemini key)'), size: 12, muted: true)])),
            const IconBox(Icons.download, Pal.green),
          ]),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                count(t('الحسابات المالية:', 'Financial accounts:'), s.accounts.length),
                count(t('المعاملات:', 'Transactions:'), s.txns.length),
                count(t('الميزانيات وأهداف الادخار:', 'Budgets & savings goals:'), s.budgets.length + s.goals.length),
                count(t('الأصول والالتزامات:', 'Assets & liabilities:'), liabilities),
              ])),
          const SizedBox(height: 14),
          Btn(t('حفظ / مشاركة ملف النسخة الاحتياطية (JSON)', 'Save / share backup file (JSON)'), icon: Icons.download, full: true, onTap: () => _share('mizan-backup-${ds(kToday)}.json', s.exportJson(), 'application/json')),
        ])),
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('استعادة من نسخة احتياطية', 'Restore from backup'), size: 17, w: bold), Tx(t('يستبدل البيانات الحالية بمحتوى الملف الذي تختاره', 'Replaces current data with the file you choose'), size: 12, muted: true)])),
            const IconBox(Icons.upload, Pal.amber),
          ]),
          const SizedBox(height: 14),
          InkWell(
              onTap: () async {
                try {
                  final src = await s.runExternal(() => Files.pickText());
                  if (src == null || !mounted) return;
                  final ok = await confirmBox(context, t('سيتم استبدال البيانات الحالية بمحتوى الملف. متابعة؟', 'Current data will be replaced by the file. Continue?'));
                  if (!ok || !mounted) return;
                  final err = s.restore(src);
                  if (mounted) toast(context, err == null ? t('تمت الاستعادة بنجاح', 'Restore completed') : '${t('ملف غير صالح', 'Invalid file')}: $err');
                } catch (e) {
                  if (mounted) toast(context, '$e');
                }
              },
              child: DashedBox(color: p.muted, child: SizedBox(height: 140, width: double.infinity, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.upload_file_outlined, size: 44, color: p.muted), const SizedBox(height: 10), Tx(t('اختر ملف النسخة الاحتياطية (.json)', 'Choose backup file (.json)'), w: semi)])))),
        ])),
      ],
      if (tab == 'csv')
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(t('استيراد / تصدير CSV', 'CSV import / export'), size: 17, w: bold),
          const SizedBox(height: 6),
          Tx(t('أعمدة مدعومة: date, description/title, amount, type, currency, account, category. المبالغ السالبة تُعتبر مصروفات إن لم يكن هناك عمود نوع.', 'Supported columns: date, description/title, amount, type, currency, account, category. Negative amounts are treated as expenses when there is no type column.'), size: 12, muted: true),
          const SizedBox(height: 14),
          Btn(t('تصدير المعاملات (CSV)', 'Export transactions (CSV)'), icon: Icons.download, full: true, onTap: () => _share('mizan-transactions-${ds(kToday)}.csv', '\uFEFF${s.exportCsv()}', 'text/csv')),
          const SizedBox(height: 10),
          Btn(t('استيراد كشف حساب (CSV)', 'Import statement (CSV)'), icon: Icons.upload_file_outlined, soft: true, color: Pal.amber, full: true, onTap: () async {
            if (s.accounts.where((a) => a.active).isEmpty) {
              toast(context, t('أضف حساباً أولاً', 'Add an account first'));
              return;
            }
            try {
              final src = await s.runExternal(() => Files.pickText());
              if (src == null || !mounted) return;
              final r = s.importCsv(src);
              if (mounted) toast(context, '${t('تم استيراد', 'Imported')} ${s.dg('${r.added}')} ${t('معاملة', 'rows')}${r.skipped > 0 ? ' · ${t('تم تجاهل', 'skipped')} ${s.dg('${r.skipped}')}' : ''}');
            } catch (e) {
              if (mounted) toast(context, '$e');
            }
          }),
        ])),
      if (tab == 'report')
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(t('التقرير المالي', 'Financial report'), size: 17, w: bold),
          const SizedBox(height: 4),
          Tx('${t('بتاريخ', 'As of')} ${s.dg(ds(kToday))}', size: 12, muted: true),
          const Divider(height: 26),
          Tx(t('قائمة المركز المالي', 'Statement of financial position'), size: 13, color: Pal.green, w: bold),
          const SizedBox(height: 8),
          kv(context, t('السيولة', 'Liquidity'), s.money(s.liquid)),
          const SizedBox(height: 10),
          kv(context, t('الأصول المادية', 'Physical assets'), s.money(s.phys)),
          const SizedBox(height: 10),
          kv(context, t('الالتزامات', 'Liabilities'), s.money(s.debtL), vc: Pal.red),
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
          Btn(t('مشاركة التقرير (ملف نصي)', 'Share report (text file)'), icon: Icons.share_outlined, full: true, onTap: () => _share('mizan-report-${ds(kToday)}.txt', report.toString(), 'text/plain')),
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
    final total = wallets.fold(0.0, (a, w) => a + s.inLedger(w.bal, w.cur));
    final withdrawals = s.txns.where((x) => x.type == TType.transfer && ids.contains(x.to)).fold(0.0, (a, x) => a + s.tv(x));
    final spent = s.txns.where((x) => x.type == TType.expense && ids.contains(x.account)).fold(0.0, (a, x) => a + s.tv(x));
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
            Tx(t('تتبّع النقد الفعلي معك، والمسحوبات من البنوك والصرافات، مع جرد الدرج دون ازدواج محاسبي', 'Track the physical cash you hold, bank withdrawals and drawer counts without double counting'), size: 13, muted: true),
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
                    Tx(t('قاعدة محاسبية: فصل السحب عن المصروف', 'Rule: separate withdrawals from spending'), w: bold, color: Pal.amber, size: 13),
                    const SizedBox(height: 6),
                    Tx(t('سحب المال من البنك إلى المحفظة النقدية هو «تحويل داخلي» بين أصولك؛ لا ينقص ثروتك ولا يُسجَّل كمصروف. يُسجَّل المصروف فقط عند دفع النقد للمتاجر أو الأشخاص.', 'Withdrawing money from the bank into the cash wallet is an internal transfer between your assets; it does not reduce wealth and is not an expense. Spending is recorded only when cash is paid to shops or people.'), size: 12.5, muted: true),
                  ])),
                ])),
          ])),
      Card2(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('إجمالي النقدية في اليد', 'Total cash in hand'), size: 13, muted: true), const SizedBox(height: 8), FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Tx(s.money(total), size: 30, w: bold)), const SizedBox(height: 4), Tx('${t('موزعة على', 'Across')} ${s.dg('${wallets.length}')} ${t('محفظة نقدية', 'cash wallets')}', size: 12, muted: true)])),
      Card2(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('المسحوبات النقدية المسجلة (تحويلات)', 'Recorded cash withdrawals (transfers)'), size: 13, muted: true), const SizedBox(height: 8), FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Tx(s.money(withdrawals), size: 30, w: bold, color: Pal.green)), const SizedBox(height: 4), Row(children: [const Icon(Icons.check, size: 16, color: Pal.green), const SizedBox(width: 4), Tx(t('لا تؤثر على إجمالي المصروفات', 'Does not affect total expenses'), size: 12, color: Pal.green)])])),
      Card2(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(t('المصروفات النقدية الفعلية', 'Actual cash expenses'), size: 13, muted: true), const SizedBox(height: 8), FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Tx(s.money(spent), size: 30, w: bold, color: Pal.red)), const SizedBox(height: 4), Tx(t('مدفوعات مباشرة تمت من الكاش', 'Payments made directly in cash'), size: 12, muted: true)])),
      Sec(t('المحافظ النقدية', 'Cash wallets'), action: '+ ${t('إضافة محفظة', 'Add wallet')}', onAction: () => cashWalletForm(context)),
      if (wallets.isEmpty) Empty(Icons.account_balance_wallet_outlined, t('لا توجد محافظ نقدية', 'No cash wallets'), t('أضف محفظة لكل عملة تحملها نقداً', 'Add a wallet for each currency you hold in cash')),
      for (final w in wallets)
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconBox(Icons.account_balance_wallet_outlined, Pal.amber, size: 50),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(w.name, w: bold, size: 16), if (w.owner.isNotEmpty) Tx(w.owner, size: 12, color: Pal.amber)])),
            Tag(w.cur, Pal.amber),
          ]),
          const SizedBox(height: 16),
          Tx(t('الرصيد الحالي', 'Current balance'), size: 12, muted: true),
          const SizedBox(height: 4),
          Tx(s.accFmt(w, w.bal), size: 28, w: bold),
          const Divider(height: 28),
          Wrap(spacing: 10, runSpacing: 10, children: [
            Btn(t('جرد ومطابقة النقدية', 'Count & reconcile'), icon: Icons.balance_outlined, soft: true, onTap: () => reconcileForm(context, w)),
            Btn('+ ${t('سحب كاش', 'Withdraw')}', soft: true, color: p.muted, onTap: () => cashWithdrawForm(context)),
          ]),
        ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('سجل حركة النقدية', 'Cash movement log'), size: 17, w: bold),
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
  bool ocr = false, typing = false, scanning = false;
  final ctrl = TextEditingController();

  Future<void> _send(String q) async {
    if (q.trim().isEmpty || typing) return;
    final s = context.s, t = context.t;
    s.chat.add(ChatMsg(true, q.trim()));
    ctrl.clear();
    setState(() => typing = true);
    s.changed();
    String reply;
    try {
      reply = await Gemini.ask(s, s.chat);
    } on NoKey {
      reply = '${s.advise(q)}\n\n${t('(رد محلي — أضف مفتاح Gemini من الإعدادات للحصول على مستشار ذكي كامل)', '(Local reply — add a Gemini key in Settings for the full AI advisor)')}';
    } catch (e) {
      reply = '${t('تعذّر الاتصال بـ Gemini', 'Could not reach Gemini')}: $e\n\n${s.advise(q)}';
    }
    s.chat.add(ChatMsg(false, reply));
    if (mounted) setState(() => typing = false);
    s.changed();
  }

  Future<void> _scan(ImageSource src) async {
    final s = context.s, t = context.t;
    if (s.accounts.where((a) => a.active).isEmpty) {
      toast(context, t('أضف حساباً أولاً', 'Add an account first'));
      return;
    }
    setState(() => scanning = true);
    Receipt? r;
    try {
      r = await s.runExternal(() => ReceiptScanner.scan(src));
    } catch (e) {
      if (mounted) toast(context, '${t('تعذّر مسح الإيصال', 'Could not scan the receipt')}: $e');
    }
    if (!mounted) return;
    setState(() => scanning = false);
    if (r == null) return;
    final main = s.mainAccount!;
    final f = await askForm(context, t('نتيجة المسح — راجع وأكّد', 'Scanned receipt — review & confirm'), [
      F('title', t('التاجر / الوصف', 'Merchant / description'), init: r.merchant),
      F('amount', t('الإجمالي (بعملة الحساب)', 'Total (account currency)'), kind: 'num', init: r.total.toStringAsFixed(2)),
      F('account', t('الدفع من حساب', 'Paid from'), opts: accOpts(s), init: main.id),
      F('category', t('التصنيف', 'Category'), opts: catOpts(s), init: r.category),
      F('date', t('التاريخ', 'Date'), kind: 'date', init: r.date),
    ], ok: t('حفظ كمصروف', 'Save as expense'));
    if (f == null || parseNum(f['amount']) <= 0 || f['title']!.isEmpty) return;
    s.addTxn(Txn(s.uid(), f['title']!, f['date']!, TType.expense, parseNum(f['amount']), f['account']!, f['category']!, party: f['title']!));
    if (mounted) toast(context, t('تم حفظ المصروف من الإيصال', 'Expense saved from receipt'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final hasKey = Gemini.hasKey(s);
    final suggestions = [
      t('أجرِ فحصاً شاملاً لوضعي المالي ومعدل ادخاري ومصروفاتي', 'Run a full health check of my finances, savings rate and spending'),
      t('احسب الزكاة المستحقة على أموالي وذهبي', 'Calculate the zakat due on my cash and gold'),
      t('كيف أخفّض مصاريفي لرفع معدل الادخار إلى 30٪؟', 'How can I cut spending to raise my savings rate to 30%?'),
      t('اكتب لي خطة لسداد الأقساط وبناء صندوق طوارئ يكفي 6 أشهر', 'Write me a plan to repay my instalments and build a 6-month emergency fund'),
    ];
    final msgs = [ChatMsg(false, s.greeting), ...s.chat];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      Card2(
          pad: const EdgeInsets.all(20),
          grad: LinearGradient(colors: p.d ? [const Color(0xFF042A1F), p.card] : [const Color(0xFFD9F5E8), Colors.white]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Tag(hasKey ? t('متصل بـ Gemini ✓', 'Gemini connected ✓') : t('الوضع المحلي (بدون مفتاح)', 'Local mode (no key)'), hasKey ? Pal.green : Pal.amber),
              if (!hasKey) TextButton(onPressed: () => s.go(13), child: Text(t('أضف مفتاح Gemini', 'Add Gemini key'), style: const TextStyle(color: Pal.green, fontWeight: bold))),
            ]),
            const SizedBox(height: 10),
            Tx(t('المستشار المالي وماسح الإيصالات', 'Financial advisor & receipt scanner'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('استشارات مالية مبنية على دفترك الفعلي، وحساب الزكاة، وتحويل صورة الإيصال إلى قيد محاسبي.', 'Advice grounded in your real ledger, zakat estimates, and turning receipt photos into ledger entries.'), size: 13, muted: true),
            const SizedBox(height: 16),
            Seg(opts: {'chat': t('المستشار الذكي', 'Smart advisor'), 'ocr': t('ماسح الإيصالات', 'Receipt scanner')}, value: ocr ? 'ocr' : 'chat', onChanged: (v) => setState(() => ocr = v == 'ocr')),
          ])),
      if (ocr)
        Card2(
            child: Column(children: [
          const IconBox(Icons.photo_camera_outlined, Pal.green, size: 60),
          const SizedBox(height: 14),
          Tx(t('ماسح الإيصالات', 'Receipt scanner'), size: 17, w: bold),
          const SizedBox(height: 6),
          Tx(t('صوّر الإيصال أو اختره من المعرض لاستخراج التاجر والمبلغ والتاريخ ثم راجع النتيجة قبل الحفظ. (يقرأ النص اللاتيني والأرقام بشكل أفضل من العربي)', 'Photograph a receipt or pick one from the gallery to extract merchant, total and date, then review before saving. (Reads Latin text and digits best.)'), size: 13, muted: true, align: TextAlign.center),
          const SizedBox(height: 16),
          if (scanning)
            const CircularProgressIndicator()
          else
            Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
              Btn(t('الكاميرا', 'Camera'), icon: Icons.photo_camera_outlined, onTap: () => _scan(ImageSource.camera)),
              Btn(t('المعرض', 'Gallery'), icon: Icons.photo_library_outlined, soft: true, onTap: () => _scan(ImageSource.gallery)),
            ]),
        ]))
      else ...[
        Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.auto_awesome, color: Pal.green, size: 20), const SizedBox(width: 8), Tx(t('أسئلة مقترحة', 'Suggested questions'), w: bold)]),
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
          Row(children: [Expanded(child: Tx(t('السيولة النقدية:', 'Cash liquidity:'), muted: true)), Tx(s.money(s.avail), w: bold, color: Pal.green)]),
          const SizedBox(height: 6),
          Row(children: [Expanded(child: Tx(t('معدل الادخار:', 'Savings rate:'), muted: true)), Tx(s.pc(s.incomeL > 0 ? (s.incomeL - s.expenseL) / s.incomeL * 100 : 0), w: bold)]),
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
          if (s.chat.isNotEmpty)
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                    onPressed: () {
                      s.chat.clear();
                      s.changed();
                    },
                    child: Text(t('مسح المحادثة', 'Clear chat')))),
          const SizedBox(height: 4),
          Row(children: [
            InkWell(
                onTap: () => _send(ctrl.text),
                child: Container(width: 50, height: 50, decoration: BoxDecoration(color: Pal.green, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.send, color: Colors.white))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: ctrl, onSubmitted: _send, decoration: InputDecoration(hintText: t('اكتب سؤالك المالي هنا...', 'Ask your financial question...')))),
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
  late final keyC = TextEditingController(text: context.s.apiKey);
  late final modelC = TextEditingController(text: context.s.model);
  late final yerC = TextEditingController(text: '${context.s.rate('YER')}');
  late final sarC = TextEditingController(text: '${context.s.rate('SAR')}');
  bool showKey = false, testing = false;

  Future<void> _test(AppState s) async {
    final t = context.t;
    s.apiKey = keyC.text.trim();
    s.model = modelC.text.trim().isEmpty ? 'gemini-2.5-flash' : modelC.text.trim();
    s.changed();
    setState(() => testing = true);
    String msg;
    try {
      final r = await Gemini.ask(s, [ChatMsg(true, 'Reply with the single word: OK')]);
      msg = '✓ ${t('الاتصال ناجح', 'Connection OK')}: ${r.length > 40 ? r.substring(0, 40) : r}';
    } on NoKey {
      msg = t('أدخل مفتاح Gemini أولاً', 'Enter a Gemini key first');
    } catch (e) {
      msg = '✗ $e';
    }
    if (!mounted) return;
    setState(() => testing = false);
    toast(context, msg);
  }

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
    Widget head(IconData i, String title) => Row(children: [Icon(i, color: Pal.green), const SizedBox(width: 10), Tx(title, size: 17, w: bold)]);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الإعدادات', 'Settings'), sub: t('الملف الشخصي، العملات وأسعار الصرف، الأمان، الذكاء الاصطناعي والبيانات', 'Profile, currencies & exchange rates, security, AI and data')),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.person_outline, t('الملف الشخصي واللغة', 'Profile & language')),
        const Divider(height: 26),
        lbl(t('الاسم', 'Name')),
        TextField(controller: name),
        lbl(t('البريد الإلكتروني (اختياري)', 'Email (optional)')),
        TextField(controller: mail, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr),
        lbl(t('رقم الهاتف (اختياري)', 'Phone (optional)')),
        TextField(controller: phone, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr),
        lbl(t('لغة التطبيق', 'App language')),
        Row(children: [lang('العربية', true), const SizedBox(width: 10), lang('English', false)]),
        const SizedBox(height: 14),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: Btn(t('حفظ', 'Save'), onTap: () {
              s.uname = name.text.trim();
              s.email = mail.text.trim();
              s.phone = phone.text.trim();
              s.changed();
              toast(context, t('تم حفظ الملف الشخصي', 'Profile saved'));
            })),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.currency_exchange, t('العملات وأسعار الصرف', 'Currencies & exchange rates')),
        const Divider(height: 26),
        lbl(t('عملة الدفتر (للميزانيات والأهداف والديون والأصول)', 'Ledger currency (budgets, goals, debts, assets)')),
        Pick(
            value: s.cc,
            opts: curOpts(s),
            onChanged: (v) async {
              if (v == s.cc) return;
              final ok = await confirmBox(context, t('سيتم تحويل مبالغ الميزانيات والأهداف والديون والفواتير والأصول إلى ${s.curName(v)} حسب أسعار الصرف الحالية. أرصدة الحسابات تبقى بعملاتها. متابعة؟', 'Budgets, goals, debts, bills and assets will be converted to ${s.curName(v)} using the current rates. Account balances keep their own currencies. Continue?'));
              if (ok) s.changeLedgerCurrency(v);
            }),
        lbl(t('عملة العرض في لوحة التحكم', 'Dashboard display currency')),
        Pick(
            value: s.base,
            opts: curOpts(s),
            onChanged: (v) {
              s.base = v;
              s.changed();
            }),
        lbl(t('أسعار الصرف (كم وحدة لكل 1 دولار أمريكي)', 'Exchange rates (units per 1 US dollar)')),
        Row(children: [
          Expanded(child: TextField(controller: yerC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: t('ريال يمني', 'Yemeni rial')))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: sarC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: t('ريال سعودي', 'Saudi riyal')))),
        ]),
        const SizedBox(height: 8),
        Tx(t('أسعار الصرف في اليمن تختلف بين عدن وصنعاء وتتغير باستمرار — أدخل السعر الذي تتعامل به فعلياً.', 'Exchange rates in Yemen differ between Aden and Sana\'a and change often — enter the rate you actually use.'), size: 12, muted: true),
        const SizedBox(height: 12),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: Btn(t('حفظ الأسعار', 'Save rates'), onTap: () {
              final y = parseNum(yerC.text), r = parseNum(sarC.text);
              if (y <= 0 || r <= 0) {
                toast(context, t('أدخل أسعاراً صحيحة أكبر من صفر', 'Enter valid rates above zero'));
                return;
              }
              s.rates['YER'] = y;
              s.rates['SAR'] = r;
              s.rates['USD'] = 1.0;
              s.changed();
              toast(context, t('تم حفظ أسعار الصرف', 'Rates saved'));
            })),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.lock_outline, t('الأمان وقفل التطبيق', 'Security & app lock')),
        const Divider(height: 26),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: s.bioOn,
            title: Tx(t('الدخول بالبصمة / الوجه', 'Biometric login'), w: bold),
            subtitle: Tx(t('بصمة أو وجه، وإن تعذّر فرمز قفل الهاتف. يُطلب عند فتح التطبيق وبعد العودة من الخلفية.', 'Fingerprint or face, falling back to the phone lock. Required on launch and when returning from the background.'), size: 12, muted: true),
            onChanged: (v) async {
              if (v) {
                final reason = t('أكّد هويتك لتفعيل الدخول البيومتري', 'Confirm your identity to enable biometric login');
                final ok = await s.runExternal<bool?>(() async {
                  if (!await Bio.available()) return null;
                  return Bio.authenticate(reason);
                });
                if (ok == null) {
                  if (mounted) toast(context, t('البصمة غير متاحة على هذا الجهاز — فعّل قفل الشاشة أو أضف بصمة من إعدادات الهاتف', 'Biometrics unavailable — set a screen lock or add a fingerprint in phone settings'));
                  return;
                }
                if (ok != true) return;
                s.bioOn = true;
              } else {
                s.bioOn = false;
              }
              s.changed();
            }),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: s.pinOn,
            title: Tx(t('رمز PIN داخل التطبيق', 'In-app PIN'), w: bold),
            subtitle: Tx(t('رمز من 4 أرقام على الأقل', 'At least 4 digits'), size: 12, muted: true),
            onChanged: (v) async {
              if (v) {
                final r = await askForm(context, t('تعيين رمز PIN', 'Set a PIN'), [F('pin', t('الرمز (4 أرقام أو أكثر)', 'PIN (4+ digits)'), kind: 'num')]);
                final pin = (r?['pin'] ?? '').replaceAll(RegExp(r'[^0-9٠-٩]'), '');
                if (pin.length < 4) return;
                s.pin = parseNum(pin).toStringAsFixed(0).padLeft(pin.length, '0');
                s.pinOn = true;
              } else {
                s.pinOn = false;
              }
              s.changed();
            }),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.auto_awesome, t('المستشار الذكي (Gemini)', 'AI advisor (Gemini)')),
        const Divider(height: 26),
        lbl(t('مفتاح Gemini API', 'Gemini API key')),
        TextField(
            controller: keyC,
            obscureText: !showKey,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(hintText: 'AIza...', suffixIcon: IconButton(icon: Icon(showKey ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => showKey = !showKey)))),
        const SizedBox(height: 6),
        Tx(t('احصل على مفتاح مجاني من aistudio.google.com/apikey. يُحفظ على جهازك فقط ولا يدخل في النسخ الاحتياطية.', 'Get a free key at aistudio.google.com/apikey. It is stored only on this device and is not included in backups.'), size: 12, muted: true),
        lbl(t('اسم النموذج', 'Model name')),
        TextField(controller: modelC, textDirection: TextDirection.ltr),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: s.aiShare,
            title: Tx(t('مشاركة ملخص دفتري مع المستشار', 'Share a ledger summary with the advisor'), w: bold, size: 13),
            subtitle: Tx(t('يُرسل أرصدة ومعاملات حديثة فقط — بدون اسمك أو بريدك أو هاتفك أو رمزك.', 'Sends balances and recent transactions only — never your name, email, phone or PIN.'), size: 12, muted: true),
            onChanged: (v) {
              s.aiShare = v;
              s.changed();
            }),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 10, children: [
          Btn(t('حفظ', 'Save'), onTap: () {
            s.apiKey = keyC.text.trim();
            s.model = modelC.text.trim().isEmpty ? 'gemini-2.5-flash' : modelC.text.trim();
            s.changed();
            toast(context, t('تم حفظ إعدادات الذكاء الاصطناعي', 'AI settings saved'));
          }),
          Btn(testing ? t('جارٍ الاختبار...', 'Testing...') : t('اختبار الاتصال', 'Test connection'), soft: true, onTap: testing ? null : () => _test(s)),
        ]),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.dark_mode_outlined, t('المظهر', 'Appearance')),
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
        head(Icons.delete_sweep_outlined, t('مسح البيانات', 'Erase data')),
        const SizedBox(height: 6),
        Tx(t('يحذف كل الحسابات والمعاملات والميزانيات والأهداف من هذا الجهاز. احفظ نسخة احتياطية أولاً إن أردت.', 'Deletes all accounts, transactions, budgets and goals from this device. Save a backup first if you want one.'), size: 12.5, muted: true),
        const SizedBox(height: 12),
        InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              if (await confirmBox(context, t('هل أنت متأكد من مسح كل البيانات؟ لا يمكن التراجع.', 'Erase ALL data? This cannot be undone.'))) s.clearAll();
            },
            child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(color: tint(Pal.red, .08), border: Border.all(color: Pal.red), borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.restart_alt, color: Pal.red), const SizedBox(width: 10), Tx(t('مسح كل البيانات', 'Erase all data'), w: bold, color: Pal.red)]))),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconBox(Icons.description_outlined, Pal.green, size: 38),
          const SizedBox(width: 12),
          Expanded(child: Tx('${t('سجل النشاط', 'Activity log')} (${s.dg('${s.audit.length}')})', size: 16, w: bold)),
        ]),
        const SizedBox(height: 6),
        Tx(t('آخر العمليات التي أجريتها', 'Your most recent operations'), size: 12, muted: true),
        const Divider(height: 24),
        for (final a in s.audit.take(30)) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Tx(s.dg(a), size: 11.5, muted: true)),
      ])),
      const AppFooter(),
    ]);
  }
}
