import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';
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

class _MizanAppState extends State<MizanApp> with WidgetsBindingObserver {
  final state = AppState();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState l) {
    if (l == AppLifecycleState.paused && state.pinOn) {
      state.locked = true;
      state.changed();
    }
  }

  @override
  Widget build(BuildContext context) => AppScope(
      state: state,
      child: Builder(builder: (c) {
        final s = AppScope.of(c);
        return MaterialApp(
          title: 'Mizan',
          debugShowCheckedModeBanner: false,
          theme: _theme(s.dark),
          locale: const Locale('en'),
          builder: (ctx, child) => Directionality(textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr, child: child!),
          home: const Shell(),
        );
      }));
}

// ───────────── tab registry (index order = RTL screenshot order) ─────────────
class TabDef {
  final String ar, en;
  final IconData icon;
  final Widget Function() build;
  const TabDef(this.ar, this.en, this.icon, this.build);
}

final tabs = <TabDef>[
  TabDef('لوحة التحكم', 'Dashboard', Icons.dashboard_outlined, () => const DashboardScreen()),
  TabDef('الحسابات المالية', 'Accounts', Icons.apartment, () => const AccountsScreen()),
  TabDef('المعاملات', 'Transactions', Icons.swap_horiz, () => const TransactionsScreen()),
  TabDef('الميزانيات والحدود', 'Budgets', Icons.pie_chart_outline, () => const BudgetsScreen()),
  TabDef('أهداف الادخار', 'Goals', Icons.savings_outlined, () => const GoalsScreen()),
  TabDef('الديون والقروض', 'Debts', Icons.layers_outlined, () => const DebtsScreen()),
  TabDef('الفواتير والاشتراكات', 'Bills', Icons.account_balance_wallet_outlined, () => const BillsScreen()),
  TabDef('الأصول وصافي الثروة', 'Assets', Icons.business_outlined, () => const AssetsScreen()),
  TabDef('المصاريف الأسرية والمشاركة', 'Family', Icons.groups_outlined, () => const FamilyScreen()),
  TabDef('التقويم المالي', 'Calendar', Icons.calendar_month_outlined, () => const CalendarScreen()),
  TabDef('النسخ والتقارير', 'Backup & reports', Icons.storage_outlined, () => const BackupScreen()),
  TabDef('إدارة النقدية (الكاش)', 'Cash', Icons.payments_outlined, () => const CashScreen()),
  TabDef('المستشار الذكي والمحادثة', 'AI advisor', Icons.auto_awesome, () => const AiScreen()),
  TabDef('الإعدادات', 'Settings', Icons.settings_outlined, () => const SettingsScreen()),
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
            const _TabsBar(),
            Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: KeyedSubtree(key: ValueKey(s.tab), child: tabs[s.tab].build()))),
          ])),
      bottomNavigationBar: const _BottomBar(),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p, t = context.t;
    final hasAlerts = s.debts.isNotEmpty || s.shared.any((e) => !e.settled);
    return Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(color: p.card, border: Border(bottom: BorderSide(color: p.border))),
        child: Row(children: [
          Expanded(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: InkWell(
                      onTap: () => s.go(13),
                      child: Row(children: [
                        Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: Pal.green, borderRadius: BorderRadius.circular(12)), child: const Text('M', style: TextStyle(color: Colors.white, fontWeight: bold, fontSize: 20))),
                        const SizedBox(width: 10),
                        Text('MIZAN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: p.text, letterSpacing: .5)),
                        const SizedBox(width: 8),
                        const Text('ميزان', style: TextStyle(color: Pal.green, fontSize: 17, fontWeight: semi)),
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
        ]));
  }

  void _search(BuildContext c) {
    final s = c.s, p = c.p;
    var q = '';
    showDialog(
        context: c,
        builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
              final l = q.toLowerCase();
              final txs = l.isEmpty ? <Txn>[] : s.txns.where((x) => x.title.toLowerCase().contains(l) || x.category.toLowerCase().contains(l) || x.party.toLowerCase().contains(l)).toList();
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
                                subtitle: Tx('${x.date} · ${x.category}', size: 11, muted: true),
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
      items.add((Icons.layers_outlined, Pal.amber, '${t('قسط', 'Instalment')} ${d.name}: ${s.sar(d.installment)} · ${t('اليوم', 'day')} ${s.dg('${d.payDay}')}'));
    }
    for (final b in s.bills.where((b) => b.active)) {
      final days = DateTime.parse(b.due).difference(kToday).inDays;
      if (days >= 0 && days <= 30) items.add((Icons.receipt_long_outlined, Pal.red, '${b.name}: ${s.sar(b.amount)} · ${s.dg(b.due)}'));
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

class _TabsBar extends StatefulWidget {
  const _TabsBar();
  @override
  State<_TabsBar> createState() => _TabsBarState();
}

class _TabsBarState extends State<_TabsBar> {
  final keys = List.generate(tabs.length, (_) => GlobalKey());
  int last = -1;
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p;
    if (last != s.tab) {
      last = s.tab;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final k = keys[s.tab].currentContext;
        if (k != null) Scrollable.ensureVisible(k, duration: const Duration(milliseconds: 250), alignment: .5);
      });
    }
    return Container(
        height: 58,
        decoration: BoxDecoration(color: p.card, border: Border(bottom: BorderSide(color: p.border))),
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                    key: keys[i],
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => s.go(i),
                        child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: s.tab == i ? Pal.green : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                            child: Row(children: [
                              Icon(tabs[i].icon, size: 17, color: s.tab == i ? Colors.white : p.muted),
                              const SizedBox(width: 7),
                              Text(s.ar ? tabs[i].ar : tabs[i].en, style: TextStyle(fontWeight: bold, fontSize: 13, color: s.tab == i ? Colors.white : p.muted)),
                            ])))),
            ])));
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar();
  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.p;
    return Container(
        decoration: BoxDecoration(color: p.card, border: Border(top: BorderSide(color: p.border))),
        child: SafeArea(
            top: false,
            child: SizedBox(
                height: 54,
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  IconBtn(Icons.chat_bubble_outline, () => s.go(12), color: s.tab == 12 ? Pal.green : null, size: 24),
                  IconBtn(s.hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, () {
                    s.hide = !s.hide;
                    s.changed();
                  }, size: 24),
                  IconBtn(Icons.folder_open_outlined, () => s.go(10), color: s.tab == 10 ? Pal.green : null, size: 24),
                  IconBtn(Icons.bar_chart, () => s.go(3), color: s.tab == 3 ? Pal.green : null, size: 24),
                ]))));
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockState();
}

class _LockState extends State<LockScreen> {
  final ctrl = TextEditingController();
  bool bad = false;
  void _try(AppState s) {
    if (ctrl.text == s.pin) {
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
            child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const IconBox(Icons.lock_outline, Pal.green, size: 72),
                  const SizedBox(height: 18),
                  Tx('MIZAN · ميزان', size: 22, w: bold),
                  const SizedBox(height: 6),
                  Tx(t('أدخل رمز PIN لفتح التطبيق', 'Enter your PIN to unlock'), muted: true),
                  const SizedBox(height: 20),
                  TextField(controller: ctrl, obscureText: true, keyboardType: TextInputType.number, textAlign: TextAlign.center, onSubmitted: (_) => _try(s), decoration: InputDecoration(hintText: '••••', errorText: bad ? t('رمز غير صحيح', 'Wrong PIN') : null)),
                  const SizedBox(height: 14),
                  Btn(t('فتح', 'Unlock'), full: true, onTap: () => _try(s)),
                ]))));
  }
}
