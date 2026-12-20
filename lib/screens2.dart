import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';

String dmy(String iso) => iso.split('-').reversed.join('-');

// ═══════════════════════════ BUDGETS ═══════════════════════════
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _form(BuildContext c) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, t('ميزانية جديدة', 'New budget'), [
      F('name', t('اسم الميزانية', 'Budget name')),
      F('cat', t('التصنيف', 'Category'), opts: {'total': t('الميزانية الكلية العامة', 'Overall household budget'), ...catOpts}),
      F('cap', t('السقف المحدد', 'Spending cap'), kind: 'num'),
      F('roll', t('تدوير الفائض', 'Rollover surplus'), opts: {'no': t('لا', 'No'), 'yes': t('نعم', 'Yes')}),
    ]);
    if (r == null || r['name']!.isEmpty || parseNum(r['cap']) <= 0) return;
    s.budgets.add(Budget(s.uid(), r['name']!, r['cat'] == 'total' ? null : r['cat'], parseNum(r['cap']), rollover: r['roll'] == 'yes'));
    s.changed();
  }

  Future<void> _edit(BuildContext c, Budget b) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, b.name, [F('cap', t('السقف المحدد', 'Spending cap'), kind: 'num', init: b.cap.toString())]);
    if (r == null || parseNum(r['cap']) <= 0) return;
    b.cap = parseNum(r['cap']);
    s.changed();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الميزانيات والحدود', 'Budgets & limits'),
          sub: t('ضبط حدود الإنفاق ومراقبة الاستهلاك مع تنبيهات ذكية عند 50% و٥٧% و٩٠% و100%', 'Set spending limits and get smart alerts at 50%, 75%, 90% and 100%'),
          icon: Icons.pie_chart_outline,
          actions: [Btn(t('ميزانية جديدة', 'New budget'), icon: Icons.add, onTap: () => _form(context))]),
      for (final b in s.budgets)
        Builder(builder: (_) {
          final spent = s.budgetSpent(b);
          final pct = b.cap > 0 ? spent / b.cap : 0.0;
          final color = pct >= 1 ? Pal.red : pct >= .75 ? Pal.amber : Pal.green;
          return Card2(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx(b.name, size: 17, w: bold),
                Tx('${b.category ?? t('الميزانية الكلية العامة', 'Overall household budget')} · monthly', size: 12, muted: true, mono: true),
              ])),
              IconBtn(Icons.edit_outlined, () => _edit(context, b)),
              IconBtn(Icons.delete_outline, () async {
                if (await confirmBox(context, t('حذف هذه الميزانية؟', 'Delete this budget?'))) {
                  s.budgets.remove(b);
                  s.changed();
                }
              }),
            ]),
            const Divider(height: 26),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              kv(context, t('السقف المحدد', 'Cap'), s.fmt(b.cap)),
              kv(context, t('المنصرف الفعلي', 'Actual spend'), s.fmt(spent)),
              kv(context, t('المتبقي', 'Remaining'), s.fmt(b.cap - spent), vc: Pal.green),
            ]),
            const Divider(height: 26),
            Row(children: [
              Expanded(child: Tx('${s.pc(pct * 100)} ${t('مستهلك', 'used')}', size: 13, w: bold, color: color)),
              Tx('${t('المتوقع لنهاية الشهر:', 'Projected month-end:')} ${s.fmt(s.projected(spent))}', size: 12, muted: true),
            ]),
            const SizedBox(height: 8),
            Meter(pct, color, h: 11),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Tx(b.rollover ? t('تدوير الفائض مفعّل', 'Rollover enabled') : '', size: 12, color: Pal.blue)),
              Icon(Icons.notifications_none, size: 16, color: Pal.green),
              const SizedBox(width: 4),
              Tx('${t('تنبيهات عند:', 'Alerts at:')} ${s.dg('50%')} · ${s.dg('75%')} · ${s.dg('90%')} · ${s.dg('100%')}', size: 11.5, color: Pal.green),
            ]),
          ]));
        }),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ GOALS ═══════════════════════════
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _form(BuildContext c, {Goal? edit}) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, edit == null ? t('هدف ادخار جديد', 'New savings goal') : t('تعديل الهدف', 'Edit goal'), [
      F('name', t('اسم الهدف', 'Goal name'), init: edit?.name ?? ''),
      F('desc', t('وصف', 'Description'), init: edit?.desc ?? ''),
      F('target', t('المبلغ المطلوب (ر.س)', 'Target (SAR)'), kind: 'num', init: edit?.target.toString() ?? ''),
      F('saved', t('المدخر حالياً (ر.س)', 'Saved so far (SAR)'), kind: 'num', init: edit?.saved.toString() ?? '0'),
      F('due', t('الموعد المستهدف (yyyy-MM-dd)', 'Target date (yyyy-MM-dd)'), init: edit?.due ?? '${kToday.year + 1}-12-31'),
    ]);
    if (r == null || r['name']!.isEmpty || parseNum(r['target']) <= 0 || DateTime.tryParse(r['due']!) == null) return;
    if (edit != null) {
      edit
        ..name = r['name']!
        ..desc = r['desc']!
        ..target = parseNum(r['target'])
        ..saved = parseNum(r['saved'])
        ..due = r['due']!;
    } else {
      s.goals.add(Goal(s.uid(), r['name']!, r['desc']!, parseNum(r['target']), parseNum(r['saved']), r['due']!));
    }
    s.changed();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final saved = s.goals.fold(0.0, (a, g) => a + g.saved), target = s.goals.fold(0.0, (a, g) => a + g.target);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('أهداف الادخار', 'Savings goals'),
          sub: t('خطط لأهدافك الكبرى وتابع تقدمك الشهري', 'Plan your big goals and track monthly progress'),
          icon: Icons.savings_outlined,
          actions: [Btn(t('هدف ادخار جديد', 'New savings goal'), icon: Icons.add, onTap: () => _form(context))]),
      Notice(t('مبدأ محاسبي: المساهمات الادخارية ليست مصروفاً', 'Accounting principle: savings contributions are not expenses'),
          t('تحويل الأموال من حساب الراتب إلى صندوق الادخار هو نقل للأصول داخل محفظتك لحفظ القيمة، وليس استهلاكاً للمال.', 'Moving money from your salary account to a savings fund is an asset transfer inside your portfolio that preserves value; it is not consumption.')),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Tx(t('إجمالي المحقق في جميع الأهداف', 'Total achieved across goals'), w: bold)), Tx('${s.fmt(saved)} / ${s.fmt(target)}', size: 12, color: Pal.green, w: bold)]),
        const SizedBox(height: 4),
        Align(alignment: AlignmentDirectional.centerStart, child: Tx('(${s.pc(target > 0 ? saved / target * 100 : 0)})', color: Pal.green, w: bold)),
        const SizedBox(height: 10),
        Meter(target > 0 ? saved / target : 0, Pal.green, h: 12),
      ])),
      for (final g in s.goals)
        Builder(builder: (_) {
          final rem = (g.target - g.saved).clamp(0, double.infinity).toDouble();
          final m = monthsLeft(g.due);
          return Card2(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const IconBox(Icons.track_changes, Pal.green),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(g.name, w: bold, size: 16), Tx('${t('الموعد المستهدف:', 'Target date:')} ${s.dg(dmy(g.due))}', size: 12, muted: true, mono: true)])),
              IconBtn(Icons.edit_outlined, () => _form(context, edit: g)),
              IconBtn(Icons.delete_outline, () async {
                if (await confirmBox(context, t('حذف هذا الهدف؟', 'Delete this goal?'))) {
                  s.goals.remove(g);
                  s.changed();
                }
              }),
            ]),
            const SizedBox(height: 10),
            Tx(g.desc, size: 13, muted: true),
            const Divider(height: 26),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              kv(context, t('المدخر حالياً', 'Saved so far'), s.sar(g.saved), vc: Pal.green),
              kv(context, t('الهدف المطلوب', 'Target'), s.sar(g.target)),
            ]),
            const SizedBox(height: 14),
            Row(children: [Expanded(child: Tx('${t('المتبقي:', 'Remaining:')} ${s.sar(rem)}', size: 12, muted: true)), Tx(s.pc(g.saved / g.target * 100), w: bold)]),
            const SizedBox(height: 6),
            Meter(g.saved / g.target, Pal.green),
            const SizedBox(height: 14),
            Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Expanded(child: Tx(t('الوفر الشهري المطلوب:', 'Required monthly saving:'), size: 12.5, muted: true)),
                  Tx('${s.sar(rem / m)} (${s.dg('$m')} ${t('أشهر', 'months')})', size: 12.5, color: Pal.green, w: bold),
                ])),
            const SizedBox(height: 14),
            Btn(t('إيداع مساهمة في الهدف', 'Contribute to goal'), icon: Icons.add, full: true, onTap: () async {
              final r = await askForm(context, g.name, [F('amt', t('مبلغ المساهمة (ر.س)', 'Contribution (SAR)'), kind: 'num')]);
              if (r == null || parseNum(r['amt']) <= 0) return;
              g.saved += parseNum(r['amt']);
              s.changed();
            }),
          ]));
        }),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ DEBTS ═══════════════════════════
class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  Future<void> _form(BuildContext c) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, t('تسجيل دين علي', 'Register a debt'), [
      F('name', t('اسم الدين / الجهة', 'Debt / lender name')),
      F('desc', t('وصف', 'Description')),
      F('orig', t('المبلغ الأصلي (ر.س)', 'Original amount (SAR)'), kind: 'num'),
      F('rem', t('المتبقي (ر.س)', 'Remaining (SAR)'), kind: 'num'),
      F('rate', t('معدل الفائدة / الربح %', 'Interest / profit rate %'), kind: 'num', init: '0'),
      F('inst', t('القسط الشهري (ر.س)', 'Monthly instalment (SAR)'), kind: 'num'),
      F('due', t('تاريخ الاستحقاق (yyyy-MM-dd)', 'Due date (yyyy-MM-dd)'), init: '${kToday.year + 1}-12-28'),
    ]);
    if (r == null || r['name']!.isEmpty || parseNum(r['rem']) <= 0 || DateTime.tryParse(r['due']!) == null) return;
    s.debts.add(Debt(s.uid(), r['name']!, r['desc']!, r['due']!, parseNum(r['rate']), parseNum(r['orig']), parseNum(r['rem']), parseNum(r['inst'])));
    s.changed();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final owed = s.debts.fold(0.0, (a, d) => a + d.remaining);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الديون والقروض', 'Debts & loans'),
          sub: t('إدارة الالتزامات والتمويلات القائمة ومستحقاتك لدى الآخرين مع فصل الفائدة عن أصل الدين', 'Manage outstanding obligations and money owed to you, separating interest from principal'),
          icon: Icons.credit_card,
          color: Pal.red,
          actions: [Btn(t('تسجيل دين علي', 'Register a debt'), icon: Icons.add, onTap: () => _form(context))]),
      Card2(
          bg: tint(Pal.red, .07),
          bd: Pal.red,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx(t('ديون والتزامات علي (مطلوبات)', 'Debts & obligations I owe'), size: 13, muted: true),
              const SizedBox(height: 8),
              Tx(s.fmt(owed), size: 30, w: bold, color: Pal.red),
              const SizedBox(height: 6),
              Tx(t('تمويلات بنكية، أقساط، وبطاقات ائتمانية', 'Bank financing, instalments and credit cards'), size: 12, muted: true),
            ])),
            const IconBox(Icons.north_east, Pal.red),
          ])),
      Card2(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(t('أموال مستحقة لي لدى الغير', 'Money owed to me'), size: 13, muted: true),
          const SizedBox(height: 8),
          Tx(s.fmt(s.receivable), size: 30, w: bold, color: Pal.green),
          const SizedBox(height: 6),
          Tx(t('قروض وسلفيات شخصية لأصدقاء أو عملاء', 'Personal loans and advances to friends or clients'), size: 12, muted: true),
        ])),
        const IconBox(Icons.south_west, Pal.green),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('قائمة الديون والالتزامات المسجلة', 'Registered debts & obligations'), size: 17, w: bold),
        const SizedBox(height: 14),
        if (s.debts.isEmpty) Tx(t('لا توجد ديون مسجلة', 'No registered debts'), muted: true),
        for (final d in s.debts) ...[
          Tx(d.name, size: 16, w: bold),
          const SizedBox(height: 4),
          Tx('${t('تاريخ الاستحقاق:', 'Due:')} ${s.dg(dmy(d.due))} · ${t('معدل الفائدة/الربح:', 'Rate:')} ${s.dg('${d.rate}%')}', size: 12, muted: true, mono: true),
          const SizedBox(height: 8),
          Tx(d.desc, size: 13, muted: true),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: kv(context, t('المتبقي / الأصلي', 'Remaining / original'), '${s.sar(d.remaining)} / ${s.sar(d.original)}', size: 14)),
            IconBtn(Icons.delete_outline, () async {
              if (await confirmBox(context, t('حذف هذا الدين؟', 'Delete this debt?'))) {
                s.debts.remove(d);
                s.changed();
              }
            }),
          ]),
          const SizedBox(height: 8),
          Meter(d.original > 0 ? 1 - d.remaining / d.original : 0, Pal.green, h: 7),
          const SizedBox(height: 12),
          Btn(t('تسجيل سداد قسط', 'Record instalment payment'), full: true, onTap: d.remaining <= 0 ? null : () => s.payInstallment(d)),
        ],
      ])),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ BILLS ═══════════════════════════
class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  Future<void> _form(BuildContext c) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, t('إضافة فاتورة / اشتراك', 'Add bill / subscription'), [
      F('name', t('الاسم', 'Name')),
      F('cat', t('التصنيف', 'Category'), opts: catOpts, init: 'Subscriptions & Memberships'),
      F('freq', t('التكرار', 'Frequency'), opts: {'monthly': t('شهري', 'Monthly'), 'yearly': t('سنوي', 'Yearly'), 'custom': t('مخصص', 'Custom')}),
      F('amount', t('القيمة (ر.س)', 'Amount (SAR)'), kind: 'num'),
      F('due', t('تاريخ الاستحقاق (yyyy-MM-dd)', 'Due date (yyyy-MM-dd)'), init: ds(DateTime(kToday.year, kToday.month + 1, 1))),
      F('vendor', t('المتجر / المزود', 'Vendor / provider')),
    ]);
    if (r == null || r['name']!.isEmpty || parseNum(r['amount']) <= 0 || DateTime.tryParse(r['due']!) == null) return;
    s.bills.add(Bill(s.uid(), r['name']!, r['cat']!, r['freq']!, parseNum(r['amount']), r['due']!, r['vendor']!));
    s.changed();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final active = s.bills.where((b) => b.active).toList();
    final upcoming = (List<Bill>.from(active)..sort((a, b) => a.due.compareTo(b.due))).take(3).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الفواتير والاشتراكات', 'Bills & subscriptions'),
          sub: t('تتبع الفواتير المتكررة، الاشتراكات الشهرية، مواعيد الاستحقاق، والإيقاف المؤقت', 'Track recurring bills, monthly subscriptions, due dates and pausing'),
          icon: Icons.calendar_today_outlined,
          color: Pal.blue,
          actions: [Btn(t('إضافة فاتورة / اشتراك', 'Add bill / subscription'), icon: Icons.add, color: Pal.blue, onTap: () => _form(context))]),
      Notice(t('أمان الدفع وتأكيد العمليات', 'Payment safety & confirmation'),
          t('ميزان لا يقوم بخصم الأموال تلقائياً من حساباتك المصرفية الحقيقية إلا بعد تأكيد صريح منك لحماية أمنك المالي.', 'Mizan never debits your real bank accounts automatically; payments are recorded only after your explicit confirmation.'),
          color: Pal.blue),
      Card2(
          pad: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx(t('التكلفة الشهرية التقديرية للاشتراكات', 'Estimated monthly subscription cost'), size: 13, muted: true),
            const SizedBox(height: 8),
            Tx(s.fmt(s.monthlyBills), size: 30, w: bold),
            const SizedBox(height: 6),
            Tx('${t('موزعة على', 'Across')} ${s.dg('${active.length}')} ${t('اشتراكات نشطة', 'active subscriptions')}', size: 12, muted: true),
          ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx(t('أقرب الفواتير المستحقة قريباً', 'Next bills due'), size: 14, muted: true),
        const SizedBox(height: 10),
        for (final b in upcoming)
          Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
              child: Row(children: [
                const Icon(Icons.schedule, size: 18, color: Pal.amber),
                const SizedBox(width: 10),
                Expanded(child: Tx(b.name, w: bold, size: 13)),
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Tx(s.sar(b.amount), size: 12, muted: true), Tx(s.dg(b.due), size: 12, color: Pal.amber, mono: true)]),
              ])),
      ])),
      for (final b in s.bills)
        Opacity(
            opacity: b.active ? 1 : .55,
            child: Card2(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(b.name, size: 16, w: bold), Tx('${b.cat} · ${b.freq}', size: 12, muted: true, mono: true)])),
                IconBtn(b.active ? Icons.pause_outlined : Icons.play_arrow_outlined, () {
                  b.active = !b.active;
                  s.changed();
                }),
                IconBtn(Icons.delete_outline, () async {
                  if (await confirmBox(context, t('حذف هذه الفاتورة؟', 'Delete this bill?'))) {
                    s.bills.remove(b);
                    s.changed();
                  }
                }),
              ]),
              const Divider(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                kv(context, t('تاريخ الاستحقاق', 'Due date'), s.dg(b.due), vc: Pal.amber),
                kv(context, t('قيمة الاشتراك', 'Amount'), s.sar(b.amount)),
              ]),
              const Divider(height: 24),
              Tx('${t('المتجر / المزود:', 'Vendor:')} ${b.vendor}', size: 12.5, muted: true),
              const SizedBox(height: 12),
              Btn(b.active ? t('تسجيل سداد الفاتورة', 'Record bill payment') : t('موقوف مؤقتاً', 'Paused'), icon: Icons.check_circle_outline, color: Pal.blue, full: true, onTap: b.active ? () => s.payBill(b) : null),
            ]))),
      const AppFooter(),
    ]);
  }
}

// ═══════════════════════════ ASSETS ═══════════════════════════
class AssetsScreen extends StatelessWidget {
  const AssetsScreen({super.key});

  Future<void> _form(BuildContext c) async {
    final s = c.s, t = c.t;
    final r = await askForm(c, t('تسجيل أصل مادي جديد', 'Register physical asset'), [
      F('name', t('اسم الأصل', 'Asset name')),
      F('kind', t('النوع', 'Kind'), opts: {'Real Estate': t('عقار', 'Real estate'), 'Vehicle': t('مركبة', 'Vehicle'), 'Gold Metals': t('ذهب ومعادن', 'Gold & metals'), 'Other': t('أخرى', 'Other')}),
      F('date', t('تاريخ الشراء (yyyy-MM-dd)', 'Purchase date (yyyy-MM-dd)'), init: ds(kToday)),
      F('desc', t('وصف', 'Description')),
      F('cost', t('سعر الشراء (ر.س)', 'Purchase price (SAR)'), kind: 'num'),
      F('value', t('القيمة التقديرية الحالية (ر.س)', 'Current estimated value (SAR)'), kind: 'num'),
    ]);
    if (r == null || r['name']!.isEmpty || parseNum(r['value']) <= 0) return;
    s.assets.add(Asset(s.uid(), r['name']!, r['kind']!, r['date']!, r['desc']!, parseNum(r['cost']), parseNum(r['value'])));
    s.changed();
  }

  IconData _icon(String k) => switch (k) {
        'Real Estate' => Icons.apartment,
        'Vehicle' => Icons.directions_car_outlined,
        'Gold Metals' => Icons.toll,
        _ => Icons.inventory_2_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الأصول وصافي الثروة', 'Assets & net worth'),
          sub: t('تتبع العقارات، المركبات، الذهب، والمعدات مع تقييم القيمة السوقية وصافي الثروة الشامل', 'Track property, vehicles, gold and equipment with market valuation and total net worth'),
          icon: Icons.apartment,
          color: Pal.violet,
          actions: [Btn(t('تسجيل أصل مادي جديد', 'Register new asset'), icon: Icons.add, color: Pal.violet, onTap: () => _form(context))]),
      Card2(
          grad: LinearGradient(colors: p.d ? [const Color(0xFF14163A), p.card] : [const Color(0xFFE9E7FF), Colors.white]),
          bd: tint(Pal.violet, .5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx(t('معادلة صافي الثروة المعتمدة', 'Net-worth equation'), w: bold, size: 16),
            const SizedBox(height: 4),
            Tx(t('صافي الثروة = إجمالي الأصول − إجمالي الالتزامات', 'Net worth = total assets − total liabilities'), size: 12, color: Pal.green, mono: true),
            const Divider(height: 26),
            kv(context, t('السيولة البنكية والكاش', 'Bank & cash liquidity'), s.money(s.liquidSar)),
            const SizedBox(height: 14),
            kv(context, t('الأصول المادية والعقارية', 'Physical & real-estate assets'), '+ ${s.money(s.physSar)}', vc: Pal.violet),
            const SizedBox(height: 14),
            kv(context, t('إجمالي الديون والبطاقات', 'Total debts & cards'), '- ${s.money(s.debtSar)}', vc: Pal.red),
            const SizedBox(height: 14),
            kv(context, t('صافي الثروة الإجمالي', 'Total net worth'), s.fmt(s.netWorth), vc: Pal.green, size: 26),
          ])),
      for (final a in s.assets)
        Builder(builder: (_) {
          final gain = a.value - a.cost;
          final pct = a.cost > 0 ? gain / a.cost * 100 : 0;
          final gc = gain >= 0 ? Pal.green : Pal.red;
          return Card2(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconBox(_icon(a.kind), Pal.violet),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(a.name, w: bold, size: 15), Tx('${a.kind} · ${s.dg(a.date)}', size: 12, muted: true, mono: true)])),
              IconBtn(Icons.delete_outline, () async {
                if (await confirmBox(context, t('حذف هذا الأصل؟', 'Delete this asset?'))) {
                  s.assets.remove(a);
                  s.changed();
                }
              }),
            ]),
            const SizedBox(height: 10),
            Tx(a.desc, size: 13, muted: true),
            const Divider(height: 26),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              kv(context, t('القيمة التقديرية الحالية', 'Current estimate'), s.sar(a.value), size: 15),
              kv(context, t('سعر الشراء الأساسي', 'Purchase price'), s.sar(a.cost), size: 15),
            ]),
            const Divider(height: 26),
            Row(children: [
              Expanded(child: Tx(t('الفارق الرأسمالي:', 'Capital gain/loss:'), size: 12.5, muted: true)),
              Tx('${s.sar(gain, sign: true)} (${s.pc(pct)})', size: 13, w: bold, color: gc),
            ]),
            const SizedBox(height: 14),
            Btn(t('تحديث التقييم السوقي', 'Update market valuation'), icon: Icons.balance_outlined, soft: true, color: Pal.violet, full: true, onTap: () async {
              final r = await askForm(context, a.name, [F('v', t('القيمة السوقية الجديدة (ر.س)', 'New market value (SAR)'), kind: 'num', init: a.value.toString())]);
              if (r == null || parseNum(r['v']) <= 0) return;
              a.value = parseNum(r['v']);
              s.changed();
            }),
          ]));
        }),
      const AppFooter(),
    ]);
  }
}
