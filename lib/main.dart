import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';
import 'integrations.dart';
import 'settings.dart';
import 'ai.dart';
import 'screens1.dart';
import 'screens2.dart';
import 'screens3.dart';

void main() => runApp(const MizanApp());

ThemeData _theme(bool dark) {
  final p = Pal(dark);
  final b = dark ? Brightness.dark : Brightness.light;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.card,
    dividerColor: p.border,
    colorScheme: ColorScheme.fromSeed(seedColor: Pal.green, brightness: b),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
  );
}

class MizanApp extends StatefulWidget {
  const MizanApp({super.key});
  @override
  State<MizanApp> createState() => _MizanAppState();
}

class _MizanAppState extends State<MizanApp> {
  final state = AppState();

  @override
  Widget build(BuildContext context) => AppScope(
      state: state,
      child: Builder(builder: (c) {
        final s = AppScope.of(c);
        return MaterialApp(
          title: 'ميزان · Mizan',
          debugShowCheckedModeBanner: false,
          theme: _theme(s.dark),
          // Real Arabic locale: RTL layout + Arabic system widgets (date picker, menus, tooltips).
          locale: Locale(s.ar ? 'ar' : 'en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          // App-wide font size (Settings -> Font size) on top of the phone's own text size.
          builder: (ctx, child) {
            final mq = MediaQuery.of(ctx);
            return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(1.0) * s.fontScale)), child: child!);
          },
          home: const Shell(),
        );
      }));
}

// ───────────── screen registry (index = tab number used by s.go) ─────────────
// 0 dashboard, 1 accounts, 2 transactions, 3 budgets, 4 goals, 5 debts, 6 bills, 7 assets,
// 8 family, 9 calendar, 10 backup & reports, 11 cash, 12 AI advisor, 13 settings
final screens = <Widget Function()>[
  () => const DashboardScreen(),
  () => const AccountsScreen(),
  () => const TransactionsScreen(),
  () => const BudgetsScreen(),
  () => const GoalsScreen(),
  () => const DebtsScreen(),
  () => const BillsScreen(),
  () => const AssetsScreen(),
  () => const FamilyScreen(),
  () => const CalendarScreen(),
  () => const BackupScreen(),
  () => const CashScreen(),
  () => const AiPage(),
  () => const SettingsPage(),
];

class Shell extends StatelessWidget {
  const Shell({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (s.locked) return const LockScreen();
    return Scaffold(
      body: SafeArea(
          bottom: false,
          child: Column(children: [
            const _Header(),
            const _CountryBar(),
            Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: KeyedSubtree(key: ValueKey(s.tab), child: screens[s.tab]()))),
          ])),
      bottomNavigationBar: const _BottomBar(),
    );
  }
}

// ───────────── header ─────────────
class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p;
    final hasAlerts = s.debts.isNotEmpty || s.shared.any((e) => !e.settled) || s.bills.any((b) => b.active && DateTime.parse(b.due).difference(kToday).inDays <= 30);
    return Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
        decoration: BoxDecoration(color: p.card),
        child: Row(children: [
          Expanded(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: InkWell(
                      onTap: () => s.go(0),
                      child: Row(children: [
                        Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: Pal.green, borderRadius: BorderRadius.circular(12)), child: Text(s.ar ? 'م' : 'M', style: const TextStyle(color: Colors.white, fontWeight: bold, fontSize: 20))),
                        const SizedBox(width: 10),
                        Text(s.ar ? 'ميزان' : 'MIZAN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: p.text)),
                      ])))),
          IconBtn(Icons.search, () => _search(context)),
          Stack(children: [
            IconBtn(Icons.notifications_none, () => _alerts(context)),
            if (hasAlerts) PositionedDirectional(top: 6, end: 6, child: Container(width: 9, height: 9, decoration: const BoxDecoration(color: Pal.red, shape: BoxShape.circle))),
          ]),
          IconBtn(s.hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, () {
            s.hide = !s.hide;
            s.changed();
          }),
          InkWell(
              onTap: () {
                s.ar = !s.ar;
                s.changed();
              },
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8), child: Text(s.ar ? 'EN' : 'ع', style: TextStyle(fontWeight: bold, color: p.text)))),
          IconBtn(Icons.wb_sunny_outlined, () {
            s.dark = !s.dark;
            s.changed();
          }, color: Pal.amber),
          IconBtn(Icons.settings_outlined, () => s.go(13), color: s.tab == 13 ? Pal.green : null),
        ]));
  }

  void _search(BuildContext c) {
    final s = c.s, p = c.p;
    var q = '';
    showDialog(
        context: c,
        builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
              final l = q.toLowerCase();
              final txs = l.isEmpty ? <Txn>[] : s.txns.where((x) => x.title.toLowerCase().contains(l) || s.catName(x.category).toLowerCase().contains(l) || x.party.toLowerCase().contains(l)).toList();
              final accs = l.isEmpty ? <Account>[] : s.accounts.where((a) => a.name.toLowerCase().contains(l)).toList();
              return AlertDialog(
                  backgroundColor: p.card,
                  content: SizedBox(
                      width: double.maxFinite,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        TextField(autofocus: true, onChanged: (v) => set(() => q = v), decoration: InputDecoration(hintText: c.t('بحث في الحسابات والمعاملات...', 'Search accounts & transactions...'), prefixIcon: const Icon(Icons.search))),
                        const SizedBox(height: 10),
                        Flexible(
                            child: ListView(shrinkWrap: true, children: [
                          for (final a in accs)
                            ListTile(
                                leading: Icon(accIcon(a.type), color: accColor(a.type)),
                                title: Tx(a.name, size: 13, w: semi),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  s.go(1);
                                }),
                          for (final x in txs)
                            ListTile(
                                leading: const Icon(Icons.receipt_long_outlined),
                                title: Tx(x.title, size: 13, w: semi),
                                subtitle: Tx('${s.dg(x.date)} · ${s.catName(x.category)}', size: 11, muted: true),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  s.go(2);
                                }),
                        ])),
                      ])));
            }));
  }

  void _alerts(BuildContext c) {
    final s = c.s, t = c.t;
    final items = <(IconData, Color, String)>[];
    for (final d in s.debts) {
      items.add((Icons.layers_outlined, Pal.amber, '${t('قسط', 'Instalment')} ${d.name}: ${s.nat(d.installment)} · ${t('يوم', 'day')} ${s.dg('${d.payDay}')}'));
    }
    for (final b in s.bills.where((b) => b.active)) {
      final days = DateTime.parse(b.due).difference(kToday).inDays;
      if (days <= 30) items.add((Icons.receipt_long_outlined, days < 0 ? Pal.red : Pal.amber, '${b.name}: ${s.nat(b.amount)} · ${s.dg(b.due)}${days < 0 ? ' (${t('متأخرة', 'overdue')})' : ''}'));
    }
    for (final e in s.shared.where((e) => !e.settled)) {
      items.add((Icons.groups_outlined, Pal.blue, '${t('تسوية معلقة:', 'Pending settlement:')} ${e.title}'));
    }
    showModalBottomSheet(
        context: c,
        backgroundColor: c.p.card,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
              Tx(t('التنبيهات', 'Notifications'), size: 18, w: bold),
              const SizedBox(height: 10),
              if (items.isEmpty) Tx(t('لا توجد تنبيهات', 'No notifications'), muted: true),
              for (final i in items) ListTile(contentPadding: EdgeInsets.zero, leading: IconBox(i.$1, i.$2, size: 38), title: Tx(i.$3, size: 13, w: semi)),
            ]));
  }
}

// ───────────── country bar (under the header) ─────────────
class _CountryBar extends StatefulWidget {
  const _CountryBar();
  @override
  State<_CountryBar> createState() => _CountryBarState();
}

class _CountryBarState extends State<_CountryBar> {
  @override
  void initState() {
    super.initState();
    // First launch with an empty ledger: ask for the country once.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      final s = context.s;
      if (!s.countryChosen && s.isEmptyLedger && !s.locked) {
        s.countryChosen = true;
        s.changed();
        showCountrySheet(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final co = s.countryObj;
    return Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 14, 8),
        decoration: BoxDecoration(color: p.card, border: Border(bottom: BorderSide(color: p.border))),
        child: Row(children: [
          Flexible(
              child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => showCountrySheet(context),
                  child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.border)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(co.flag, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Flexible(child: Tx(s.countryName(co), w: semi, size: 13, lines: 1)),
                        Icon(Icons.keyboard_arrow_down, size: 20, color: p.muted),
                      ])))),
          const SizedBox(width: 8),
          Tag('${t('العملة المحلية', 'Local')}: ${s.sym(s.localCur)} ${s.localCur}', Pal.green),
        ]));
  }
}

// ───────────── bottom bar: dashboard · accounts · (+) · transactions · more ─────────────
class _BottomBar extends StatelessWidget {
  const _BottomBar();

  Widget _item(BuildContext c, IconData icon, String label, bool on, VoidCallback tap) {
    final p = c.p;
    final color = on ? Pal.green : p.muted;
    return Expanded(
        child: InkWell(
            onTap: tap,
            child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 27, color: color),
                  const SizedBox(height: 5),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: bold, color: color)),
                ]))));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final moreOn = s.tab > 2;
    return Container(
        decoration: BoxDecoration(color: p.card, border: Border(top: BorderSide(color: p.border))),
        child: SafeArea(
            top: false,
            child: SizedBox(
                height: 66,
                child: Row(children: [
                  _item(context, Icons.dashboard_outlined, t('لوحة التحكم', 'Dashboard'), s.tab == 0, () => s.go(0)),
                  _item(context, Icons.apartment, t('الحسابات المالية', 'Accounts'), s.tab == 1, () => s.go(1)),
                  Expanded(
                      child: Transform.translate(
                          offset: const Offset(0, -18),
                          child: Center(
                              child: GestureDetector(
                                  onTap: () => showQuickAdd(context),
                                  child: Container(
                                      width: 62,
                                      height: 62,
                                      decoration: BoxDecoration(
                                          color: Pal.green,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: p.card, width: 4),
                                          boxShadow: [BoxShadow(color: tint(Pal.green, .45), blurRadius: 18, spreadRadius: 1)]),
                                      child: const Icon(Icons.add, color: Colors.white, size: 34)))))),
                  _item(context, Icons.swap_horiz, t('المعاملات', 'Transactions'), s.tab == 2, () => s.go(2)),
                  _item(context, Icons.apps_rounded, t('المزيد', 'More'), moreOn, () => showMore(context)),
                ]))));
  }
}

/// The "+" button: quick actions.
void showQuickAdd(BuildContext c) {
  final s = c.s, p = c.p, t = c.t;
  final acts = <(IconData, Color, String, VoidCallback)>[
    (Icons.north_east, Pal.red, t('تسجيل مصروف', 'Record expense'), () => txnForm(c)),
    (Icons.south_west, Pal.green, t('تسجيل دخل', 'Record income'), () => txnForm(c, type: 'income')),
    (Icons.swap_horiz, Pal.blue, t('تحويل بين حساباتي', 'Transfer between my accounts'), () => transferForm(c)),
    (Icons.account_balance_wallet_outlined, Pal.amber, t('تسجيل سحب كاش', 'Record cash withdrawal'), () => cashWithdrawForm(c)),
    (Icons.document_scanner_outlined, Pal.violet, t('مسح إيصال', 'Scan a receipt'), () => s.go(12)),
    (Icons.add_business_outlined, Pal.teal, t('إضافة حساب جديد', 'Add a new account'), () => accountForm(c)),
  ];
  showModalBottomSheet(
      context: c,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 48, height: 5, decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 14),
                Align(alignment: AlignmentDirectional.centerStart, child: Tx(t('إضافة سريعة', 'Quick add'), size: 18, w: bold)),
                const SizedBox(height: 8),
                for (final a in acts)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: IconBox(a.$1, a.$2, size: 42),
                      title: Tx(a.$3, w: semi),
                      onTap: () {
                        Navigator.pop(ctx);
                        a.$4();
                      }),
              ]))));
}

/// "More": every section of the app in a grid.
void showMore(BuildContext c) {
  final s = c.s, p = c.p, t = c.t;
  // (icon, tab index, title ar, title en, subtitle ar, subtitle en) — order: right column first in Arabic.
  final items = <(IconData, int, String, String, String, String)>[
    (Icons.pie_chart_outline, 3, 'الميزانيات والحدود', 'Budgets & limits', 'تتبع سقف المصروفات', 'Track spending caps'),
    (Icons.savings_outlined, 4, 'أهداف الادخار', 'Savings goals', 'حصالة الأهداف المالية', 'Your financial goals'),
    (Icons.layers_outlined, 5, 'الديون والقروض', 'Debts & loans', 'سجل الديون والالتزامات', 'Debts & obligations'),
    (Icons.account_balance_wallet_outlined, 6, 'الفواتير والاشتراكات', 'Bills & subscriptions', 'الفواتير المتكررة', 'Recurring bills'),
    (Icons.apartment, 7, 'الأصول وصافي الثروة', 'Assets & net worth', 'المقتنيات والأصول', 'Property & assets'),
    (Icons.groups_outlined, 8, 'المصاريف الأسرية', 'Family expenses', 'إدارة ميزانية الأسرة', 'Family budget'),
    (Icons.calendar_month_outlined, 9, 'التقويم المالي', 'Financial calendar', 'جدول التدفقات والمواعيد', 'Cash flows & due dates'),
    (Icons.payments_outlined, 11, 'إدارة النقدية (الكاش)', 'Cash management', 'النقدية والخزائن', 'Cash & wallets'),
    (Icons.storage_outlined, 10, 'النسخ والتقارير', 'Backup & reports', 'تصدير واستيراد البيانات', 'Export & import data'),
    (Icons.auto_awesome, 12, 'المستشار الذكي والمحادثة', 'AI advisor & chat', 'المستشار المالي الذكي', 'Smart financial advisor'),
    (Icons.settings_outlined, 13, 'الإعدادات', 'Settings', 'إعدادات النظام والعملة', 'System & currency settings'),
  ];
  showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 48, height: 5, decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.circle, size: 10, color: Pal.green),
                      const SizedBox(width: 8),
                      Expanded(child: Tx(t('أقسام وتطبيقات ميزان', 'Mizan sections & tools'), size: 20, w: bold)),
                    ]),
                    const SizedBox(height: 4),
                    Tx(t('الوصول السريع لجميع الأدوات المالية', 'Quick access to all financial tools'), size: 13, muted: true),
                  ])),
                  IconBtn(Icons.close, () => Navigator.pop(ctx), size: 26),
                ]),
                const Divider(height: 28),
                GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.15,
                    children: [
                      for (final it in items)
                        InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              Navigator.pop(ctx);
                              s.go(it.$2);
                            },
                            child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                    color: s.tab == it.$2 ? tint(Pal.green, .08) : p.card,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: s.tab == it.$2 ? Pal.green : p.border)),
                                child: Row(children: [
                                  Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
                                      child: Icon(it.$1, size: 22, color: p.text)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Tx(t(it.$3, it.$4), size: 13, w: bold, lines: 1),
                                    const SizedBox(height: 2),
                                    Tx(t(it.$5, it.$6), size: 11, muted: true, lines: 1),
                                  ])),
                                ]))),
                    ]),
                const SizedBox(height: 16),
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: p.border)),
                    child: Row(children: [
                      const Icon(Icons.verified_user_outlined, color: Pal.green),
                      const SizedBox(width: 10),
                      Expanded(child: Tx(t('نظام مالي محلي وآمن', 'Local & secure finance system'), w: semi, size: 13)),
                      TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            s.go(13);
                          },
                          child: Text(t('الإعدادات', 'Settings'), style: const TextStyle(color: Pal.green, fontWeight: bold))),
                    ])),
              ]))));
}

// ───────────── App lock: biometric first, PIN as an option ─────────────
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockState();
}

class _LockState extends State<LockScreen> {
  final ctrl = TextEditingController();
  bool bad = false, busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
  }

  Future<void> _bio() async {
    if (!mounted || busy) return;
    final s = context.s;
    if (!s.bioOn) return;
    final reason = context.t('افتح ميزان', 'Unlock Mizan');
    busy = true;
    final ok = await s.runExternal<bool>(() async {
      if (!await Bio.available()) {
        // The phone has no usable lock any more. Without an app PIN, do not lock the owner out.
        if (!s.pinOn) {
          s.bioOn = false;
          return true;
        }
        return false;
      }
      return Bio.authenticate(reason);
    });
    busy = false;
    if (ok && mounted) {
      s.locked = false;
      s.changed();
    }
  }

  void _tryPin(AppState s) {
    final entered = parseNum(ctrl.text).toStringAsFixed(0).padLeft(ctrl.text.trim().length, '0');
    if (entered == s.pin) {
      s.locked = false;
      s.changed();
    } else {
      setState(() => bad = true);
      ctrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, t = context.t;
    return Scaffold(
        body: Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const IconBox(Icons.lock_outline, Pal.green, size: 72),
                  const SizedBox(height: 18),
                  Tx(s.ar ? 'ميزان' : 'MIZAN', size: 24, w: bold),
                  const SizedBox(height: 6),
                  Tx(s.bioOn ? t('استخدم البصمة أو الوجه لفتح التطبيق', 'Use your fingerprint or face to unlock') : t('أدخل رمز PIN لفتح التطبيق', 'Enter your PIN to unlock'), muted: true, align: TextAlign.center),
                  const SizedBox(height: 22),
                  if (s.bioOn) Btn(t('فتح بالبصمة / الوجه', 'Unlock with biometrics'), icon: Icons.fingerprint, full: true, onTap: _bio),
                  if (s.bioOn && s.pinOn) const SizedBox(height: 18),
                  if (s.pinOn) ...[
                    TextField(
                        controller: ctrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        onSubmitted: (_) => _tryPin(s),
                        decoration: InputDecoration(hintText: '••••', errorText: bad ? t('رمز غير صحيح', 'Wrong PIN') : null)),
                    const SizedBox(height: 14),
                    Btn(t('فتح', 'Unlock'), full: true, soft: s.bioOn, onTap: () => _tryPin(s)),
                  ],
                ]))));
  }
}
