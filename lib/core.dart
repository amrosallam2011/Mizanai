import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const double kRate = 3.75; // SAR per 1 USD (pegged)
final DateTime kToday = _today();
DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String ds(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
double r2(double v) => (v * 100).round() / 100;
double _d(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
double parseNum(String? s) {
  if (s == null) return 0;
  const a = '٠١٢٣٤٥٦٧٨٩';
  var o = s.replaceAll(',', '').replaceAll('٬', '').replaceAll('،', '').replaceAll('٫', '.');
  for (var i = 0; i < 10; i++) {
    o = o.replaceAll(a[i], '$i');
  }
  return double.tryParse(o) ?? 0;
}

int monthsLeft(String due) {
  final d = DateTime.parse(due);
  final m = (d.year - kToday.year) * 12 + d.month - kToday.month;
  return m < 1 ? 1 : m;
}

/// Splits one CSV line, honouring double-quoted fields ("a,b", "he said ""hi""").
List<String> csvLine(String l) {
  final out = <String>[];
  final b = StringBuffer();
  var q = false;
  for (var i = 0; i < l.length; i++) {
    final c = l[i];
    if (q) {
      if (c == '"') {
        if (i + 1 < l.length && l[i + 1] == '"') {
          b.write('"');
          i++;
        } else {
          q = false;
        }
      } else {
        b.write(c);
      }
    } else if (c == '"') {
      q = true;
    } else if (c == ',') {
      out.add(b.toString());
      b.clear();
    } else {
      b.write(c);
    }
  }
  out.add(b.toString());
  return out;
}

String csvQ(String v) => '"${v.replaceAll('"', '""')}"';

const monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
const monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const daysAr = ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const daysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

// ───────────────────────── Theme palette ─────────────────────────
class Pal {
  final bool d;
  const Pal(this.d);
  Color get bg => d ? const Color(0xFF030814) : const Color(0xFFF2F5FA);
  Color get card => d ? const Color(0xFF0D1526) : Colors.white;
  Color get card2 => d ? const Color(0xFF16203A) : const Color(0xFFE9EFF7);
  Color get border => d ? const Color(0xFF1C2842) : const Color(0xFFDBE3EF);
  Color get text => d ? Colors.white : const Color(0xFF0B1220);
  Color get muted => d ? const Color(0xFF8793AB) : const Color(0xFF5B6880);
  static const green = Color(0xFF00A86B);
  static const red = Color(0xFFF43F5E);
  static const amber = Color(0xFFE67300);
  static const blue = Color(0xFF2563EB);
  static const violet = Color(0xFF6D5EF5);
  static const teal = Color(0xFF14B8A6);
}

const _palette = [Pal.green, Pal.blue, Pal.amber, Pal.violet, Pal.teal, Pal.red];
int _ci(dynamic v) {
  final i = (v as num?)?.toInt() ?? 0;
  return i < 0 || i >= _palette.length ? 0 : i;
}

Color tint(Color c, [double o = .14]) => c.withAlpha((o * 255).round());

// ───────────────────────── Models ─────────────────────────
enum TType { income, expense, transfer }

enum AccType { checking, savings, cash, wallet, credit, investment }

IconData accIcon(AccType t) => switch (t) {
      AccType.checking => Icons.apartment,
      AccType.savings => Icons.shield_outlined,
      AccType.cash => Icons.account_balance_wallet_outlined,
      AccType.wallet => Icons.smartphone,
      AccType.credit => Icons.credit_card,
      AccType.investment => Icons.trending_up,
    };
Color accColor(AccType t) => switch (t) {
      AccType.checking => Pal.green,
      AccType.savings => Pal.teal,
      AccType.cash => Pal.amber,
      AccType.wallet => Pal.violet,
      AccType.credit => Pal.red,
      AccType.investment => Pal.blue,
    };

class Account {
  String id, name, owner, desc;
  AccType type;
  double bal; // SAR
  bool active = true, reconciled = false;
  Account(this.id, this.name, this.owner, this.type, this.bal, this.desc);
}

class Txn {
  String id, title, date, account, category, party, member;
  String? to;
  TType type;
  double amount; // SAR
  bool family;
  Txn(this.id, this.title, this.date, this.type, this.amount, this.account, this.category,
      {this.to, this.party = '', this.member = 'Amro', this.family = false});
}

class Budget {
  String id, name;
  String? category; // null = total household budget
  double cap;
  bool rollover;
  Budget(this.id, this.name, this.category, this.cap, {this.rollover = false});
}

class Goal {
  String id, name, desc, due;
  double target, saved;
  Goal(this.id, this.name, this.desc, this.target, this.saved, this.due);
}

class Bill {
  String id, name, cat, freq, due, vendor;
  double amount;
  bool active = true;
  Bill(this.id, this.name, this.cat, this.freq, this.amount, this.due, this.vendor);
}

class Debt {
  String id, name, desc, due;
  double rate, original, remaining, installment;
  int payDay;
  Debt(this.id, this.name, this.desc, this.due, this.rate, this.original, this.remaining, this.installment, {this.payDay = 28});
}

class Asset {
  String id, name, kind, date, desc;
  double cost, value;
  Asset(this.id, this.name, this.kind, this.date, this.desc, this.cost, this.value);
}

class Member {
  String key, label, badge, roleAr, roleEn;
  Color color;
  double unsettled, allowance, spent;
  Member(this.key, this.label, this.badge, this.roleAr, this.roleEn, this.color, this.unsettled, {this.allowance = 0, this.spent = 0});
}

class Share {
  String who;
  double amount;
  bool paid;
  Share(this.who, this.amount, this.paid);
}

class SharedExp {
  String id, title, payer, date, cat;
  double amount;
  List<Share> shares;
  SharedExp(this.id, this.title, this.payer, this.date, this.cat, this.amount, this.shares);
  bool get settled => shares.every((s) => s.paid);
  bool get partial => !settled && shares.any((s) => s.paid);
}

class ChatMsg {
  final bool user;
  final String text;
  ChatMsg(this.user, this.text);
}

class Ev {
  final String title, kind; // income | loan | bill
  final DateTime date;
  final double amount;
  final bool income;
  final Object? ref;
  Ev(this.title, this.kind, this.date, this.amount, this.income, [this.ref]);
}

// ───────────────────────── Scope ─────────────────────────
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension Ctx on BuildContext {
  AppState get s => AppScope.of(this);
  Pal get p => Pal(Theme.of(this).brightness == Brightness.dark);
  String t(String ar, String en) => s.ar ? ar : en;
}

// ───────────────────────── App state / engine ─────────────────────────
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  bool ar = true, dark = true, hide = false, pinOn = false, locked = false, aiShare = true;
  String pin = '', base = 'USD', period = 'month', member = 'all';
  String uname = 'Amro Sallam', email = 'amrosallam888@gmail.com', phone = '+966 50 123 4567', tz = 'Asia/Riyadh';
  String apiKey = '', model = 'gemini-2.5-flash';
  int tab = 0, _n = 100;
  double receivable = 0;
  late List<Account> accounts;
  late List<Txn> txns;
  late List<Budget> budgets;
  late List<Goal> goals;
  late List<Bill> bills;
  late List<Debt> debts;
  late List<Asset> assets;
  late List<Member> members;
  late List<SharedExp> shared;
  late List<ChatMsg> chat;
  late List<String> audit;

  SharedPreferences? _prefs;
  Timer? _timer;
  bool _loaded = false;

  AppState() {
    blank();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  // ── persistence ──
  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString('mizan_state');
      if (raw == null) {
        seed(); // first launch: demo family
      } else {
        try {
          loadMap(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {
          await _prefs!.setString('mizan_state_corrupt', raw); // never lose the original
          seed();
        }
      }
    } catch (_) {
      seed();
    }
    _loaded = true;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), _save);
  }

  void _save() {
    final p = _prefs;
    if (p == null || !_loaded) return;
    p.setString('mizan_state', jsonEncode(toMap(secrets: true)));
  }

  void flush() {
    _timer?.cancel();
    _save();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st != AppLifecycleState.resumed) flush();
  }

  String uid() => 'x${_n++}';
  void changed() => notifyListeners();
  void go(int i) {
    tab = i;
    notifyListeners();
  }

  /// Empty but valid state (one account, you + shared household).
  void blank() {
    accounts = [Account('a1', 'Main Account', 'Amro', AccType.checking, 0, '')];
    txns = [];
    budgets = [];
    goals = [];
    bills = [];
    debts = [];
    assets = [];
    members = [
      Member('Amro', '$uname (Primary)', 'PRIMARY', 'رب الأسرة (مالك)', 'Head of household (Owner)', Pal.green, 0),
      Member('Shared', 'Shared Household', 'OTHER', 'حساب مشترك', 'Shared account', Pal.violet, 0),
    ];
    shared = [];
    chat = [];
    audit = [];
    receivable = 0;
  }

  void seed() {
    receivable = 2500;
    accounts = [
      Account('a1', 'Al Rajhi Bank – Primary Salary', 'Amro', AccType.checking, 46855, 'Main payroll and household checking account'),
      Account('a2', 'SNB Emergency & Hajj Reserve', 'Amro & Sara', AccType.savings, 50000, 'High-yield Shariah-compliant reserve fund'),
      Account('a3', 'Personal Pocket Cash Wallet', 'Amro', AccType.cash, 1965, 'Physical cash on hand for tips, local markets, and small bills'),
      Account('a4', 'STC Pay & Apple Pay Wallet', 'Amro · (Apple Pay / STC)', AccType.wallet, 878, 'Digital payments and fast family splits'),
      Account('a5', 'Alinma Visa Infinite Cashback', 'Amro', AccType.credit, -1020, 'cashback card for groceries & travel, paid in full 2% monthly'),
      Account('a6', 'Derayah Tadawul & Sukuk Portfolio', 'Amro', AccType.investment, 86250, 'Long-term diversified equity and government sukuk holdings'),
    ];
    txns = [
      Txn('t1', 'Monthly Salary – December 2026', '2026-12-01', TType.income, 24000, 'a1', 'Salary', party: 'Employer'),
      Txn('t2', 'Monthly Savings Allocation', '2026-12-06', TType.transfer, 10000, 'a1', 'Internal Transfer', to: 'a2'),
      Txn('t3', 'ATM Withdrawal – King Fahd Branch', '2026-12-07', TType.transfer, 1500, 'a1', 'Cash Withdrawal (ATM)', to: 'a3'),
      Txn('t4', 'Weekly organic vegetables and dates', '2026-12-08', TType.expense, 185, 'a3', 'Food & Groceries', party: 'Fresh Produce Souq'),
      Txn('t5', 'Freelance Consulting Retainer', '2026-12-09', TType.income, 4500, 'a1', 'Freelancing', party: 'Client'),
      Txn('t6', 'Monthly Household essentials', '2026-12-10', TType.expense, 640, 'a5', 'Food & Groceries', party: 'Panda Hypermarket'),
      Txn('t7', 'Home Internet Subscription', '2026-12-11', TType.expense, 322, 'a4', 'Internet & Telephone', party: 'STC'),
      Txn('t8', 'Premium 95 Gasoline', '2026-12-12', TType.expense, 145, 'a1', 'Fuel & Petrol', party: 'Aramco Station'),
      Txn('t9', 'Family dinner – Najd Village', '2026-12-14', TType.expense, 380, 'a5', 'Restaurants & Cafes', party: 'Najd Village Traditional Cuisine', family: true, member: 'Shared'),
      Txn('t10', 'Sukuk Coupon Distribution', '2026-12-15', TType.income, 1250, 'a6', 'Investments & Dividends', party: 'Saudi Government Sukuk SAR-2030'),
    ];
    budgets = [
      Budget('b1', 'Food & Groceries Budget', 'Food & Groceries', 3500),
      Budget('b2', 'Dining Out Budget', 'Restaurants & Cafes', 1500),
      Budget('b3', 'Fuel & Commute Budget', 'Fuel & Petrol', 600, rollover: true),
      Budget('b4', 'Total Household Master Spending Budget', null, 14000),
    ];
    goals = [
      Goal('g1', 'Hajj Pilgrimage Reserve 2027', 'VIP Hajj package reserve for Amro & Sara', 35000, 18500, '2027-05-15'),
      Goal('g2', 'Family Electric SUV Down Payment', 'Upgrading family vehicle to clean EV with fast charging', 120000, 45000, '2027-12-31'),
      Goal('g3', '6-Month Emergency Living Reserve', 'Guarantees household living expenses for 6 months without income', 90000, 65000, '2027-06-30'),
    ];
    bills = [
      Bill('i1', 'STC 500Mbps Fiber Broadband', 'Internet & Telephone', 'monthly', 322, '2027-01-11', 'STC Telecom'),
      Bill('i2', 'Semi-Annual Villa Rent Installment', 'Housing & Rent', 'custom', 28000, '2027-03-01', 'Ejar / Landlord'),
      Bill('i3', 'Shahid VIP & Netflix 4K Bundle', 'Subscriptions & Memberships', 'monthly', 89, '2027-01-05', 'Shahid / Netflix'),
      Bill('i4', 'Tawuniya Comprehensive Vehicle Insurance', 'Insurance', 'yearly', 2400, '2027-06-15', 'Tawuniya Insurance'),
    ];
    debts = [
      Debt('d1', 'Alinma Bank Auto Finance', 'Shariah-compliant Auto Murabaha financing, paid via direct salary debit on 28th of each month', '2027-11-28', 3.2, 85000, 32500, 1850),
    ];
    assets = [
      Asset('s1', 'Modern 4-Bedroom Family Villa – Al Malqa, Riyadh', 'Real Estate', '2021-04-10', '380 sqm villa in prime north Riyadh neighborhood, freehold title deed', 1850000, 2450000),
      Asset('s2', 'Lexus RX 350 Luxury SUV (2024)', 'Vehicle', '2024-02-15', 'Family primary transport vehicle, Abdul Latif Jameel warranty', 245000, 195000),
      Asset('s3', '24K Swiss PAMP Gold Bullion Bars (250g)', 'Gold Metals', '2023-08-20', 'Physical allocated pure gold stored in home certified fireproof safe', 65000, 88500),
    ];
    members = [
      Member('Amro', 'Amro (Primary)', 'PRIMARY', 'رب الأسرة (مالك)', 'Head of household (Owner)', Pal.green, 330),
      Member('Sara', 'Sara (Spouse)', 'SPOUSE', 'شريك الحياة (مشرف)', 'Life partner (Supervisor)', Pal.blue, 0),
      Member('Faris', 'Faris (Son)', 'CHILD', 'ابن / ابنة (مصروف محدد)', 'Child (fixed allowance)', Pal.amber, 0, allowance: 500, spent: 0),
      Member('Shared', 'Shared Household', 'OTHER', 'حساب مشترك', 'Shared account', Pal.violet, 1242),
    ];
    shared = [
      SharedExp('e1', 'Family Weekend Chalet Gathering & BBQ', 'Amro', '2026-12-14', 'Entertainment & Outings', 1200,
          [Share('Amro', 400, true), Share('Sara', 400, true), Share('Faris', 400, false)]),
    ];
    chat = [];
    audit = [];
  }

  void reset() {
    seed();
    notifyListeners();
  }

  void clearAll() {
    blank();
    log('clear all data');
    notifyListeners();
  }

  void log(String m) => audit.insert(0, '${ds(kToday)} · $m');

  // ── formatting ──
  String dg(String x) {
    if (!ar) return x;
    const a = '٠١٢٣٤٥٦٧٨٩';
    return x.replaceAllMapped(RegExp(r'\d'), (m) => a[int.parse(m[0]!)]);
  }

  String n(double v, {int d = 2}) {
    final parts = v.abs().toStringAsFixed(d).split('.');
    final ip = parts[0];
    final b = StringBuffer();
    for (var i = 0; i < ip.length; i++) {
      if (i > 0 && (ip.length - i) % 3 == 0) b.write(ar ? '،' : ',');
      b.write(ip[i]);
    }
    if (d > 0) b.write((ar ? ',' : '.') + parts[1]);
    return dg(b.toString());
  }

  String cur(double v, String code, {int d = 2, bool sign = false}) {
    if (hide) return '••••••';
    final sg = v < 0 ? '-' : (sign ? '+' : '');
    final txt = n(v, d: d);
    if (code == 'USD') return '$sg\$ $txt';
    return ar ? '${sg}ر.س $txt' : '${sg}SAR $txt';
  }

  double conv(double sar) => base == 'USD' ? sar / kRate : sar;
  String fmt(double baseValue, {bool sign = false}) => cur(baseValue, base, sign: sign); // already in display currency
  String money(double sar, {bool sign = false}) => cur(conv(sar), base, sign: sign); // SAR -> display currency
  String sar(double v, {bool sign = false}) => cur(v, 'SAR', sign: sign); // native SAR
  String pc(num v) => dg('${v.round()}%');

  String typeName(AccType t) => switch (t) {
        AccType.checking => ar ? 'حساب بنكي جاري' : 'Checking account',
        AccType.savings => ar ? 'حساب ادخاري' : 'Savings account',
        AccType.cash => ar ? 'محفظة نقدية (كاش)' : 'Cash wallet',
        AccType.wallet => ar ? 'محفظة رقمية' : 'Digital wallet',
        AccType.credit => ar ? 'بطاقة ائتمانية' : 'Credit card',
        AccType.investment => ar ? 'حساب استثماري / أسهم' : 'Investment / equities',
      };

  // ── lookups ──
  Account? acc(String? id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  Account get mainChecking {
    for (final a in accounts) {
      if (a.type == AccType.checking && a.active) return a;
    }
    return accounts.first;
  }

  double _sum(Iterable<double> it) => it.fold(0.0, (p, e) => p + e);
  int opsOf(Account a) => txns.where((x) => x.account == a.id || x.to == a.id).length;

  // ── wealth equation ──
  double get liquidSar => _sum(accounts.where((a) => a.active && a.type != AccType.credit).map((a) => a.bal));
  double get availSar => _sum(accounts.where((a) => a.active && (a.type == AccType.checking || a.type == AccType.cash || a.type == AccType.wallet)).map((a) => a.bal));
  double get physSar => _sum(assets.map((a) => a.value));
  double get creditDue => _sum(accounts.where((a) => a.type == AccType.credit && a.bal < 0).map((a) => -a.bal));
  double get debtSar => _sum(debts.map((d) => d.remaining)) + creditDue;
  double get assetsBase => r2(r2(conv(liquidSar)) + r2(conv(physSar)));
  double get debtsBase => r2(conv(debtSar));
  double get netWorth => r2(assetsBase - debtsBase);

  // ── period analytics ──
  DateTime get periodStart => switch (period) {
        'day' => kToday,
        'week' => DateTime(kToday.year, kToday.month, kToday.day - 6),
        'quarter' => DateTime(kToday.year, ((kToday.month - 1) ~/ 3) * 3 + 1, 1),
        'year' => DateTime(kToday.year, 1, 1),
        _ => DateTime(kToday.year, kToday.month, 1),
      };
  List<Txn> get periodTx => txns.where((x) {
        final d = DateTime.parse(x.date);
        return !d.isBefore(periodStart) && !d.isAfter(kToday) && (member == 'all' || x.member == member);
      }).toList();
  double get incomeSar => _sum(periodTx.where((x) => x.type == TType.income).map((x) => x.amount));
  double get expenseSar => _sum(periodTx.where((x) => x.type == TType.expense).map((x) => x.amount));
  List<MapEntry<String, double>> get catBreakdown {
    final m = <String, double>{};
    for (final x in periodTx.where((x) => x.type == TType.expense)) {
      m[x.category] = (m[x.category] ?? 0) + x.amount;
    }
    return m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<(DateTime, double, double)> flow14() {
    final out = <(DateTime, double, double)>[];
    for (var i = 13; i >= 0; i--) {
      final d = DateTime(kToday.year, kToday.month, kToday.day - i);
      final k = ds(d);
      double inc = 0, exp = 0;
      for (final x in txns) {
        if (x.date == k) {
          if (x.type == TType.income) inc += x.amount;
          if (x.type == TType.expense) exp += x.amount;
        }
      }
      out.add((d, inc, exp));
    }
    return out;
  }

  double budgetSpent(Budget b) => _sum(txns
      .where((x) => x.type == TType.expense && (b.category == null || x.category == b.category) && x.date.startsWith('${kToday.year}-${kToday.month.toString().padLeft(2, '0')}'))
      .map((x) => x.amount));
  double projected(double spent) => spent / kToday.day * DateTime(kToday.year, kToday.month + 1, 0).day;

  double get monthlyBills => _sum(bills.where((b) => b.active).map((b) => b.freq == 'yearly' ? b.amount / 12 : b.amount));

  // ── ledger mutations (double entry: every txn moves balances) ──
  void _apply(Txn x, int dir) {
    final a = acc(x.account);
    final amt = x.amount * dir;
    switch (x.type) {
      case TType.income:
        a?.bal += amt;
      case TType.expense:
        a?.bal -= amt;
      case TType.transfer:
        a?.bal -= amt;
        acc(x.to)?.bal += amt;
    }
  }

  void addTxn(Txn x) {
    _apply(x, 1);
    txns.add(x);
    log('+ ${x.title}');
    notifyListeners();
  }

  void deleteTxn(Txn x) {
    _apply(x, -1);
    txns.removeWhere((e) => e.id == x.id);
    log('− ${x.title}');
    notifyListeners();
  }

  void reconcile(Account a, double counted) {
    a.bal = counted;
    a.reconciled = true;
    log('reconcile ${a.name}');
    notifyListeners();
  }

  void payBill(Bill b) {
    addTxn(Txn(uid(), b.name, ds(kToday), TType.expense, b.amount, mainChecking.id, b.cat, party: b.vendor));
    final d = DateTime.parse(b.due);
    b.due = ds(switch (b.freq) {
      'yearly' => DateTime(d.year + 1, d.month, d.day),
      'custom' => DateTime(d.year, d.month + 6, d.day),
      _ => DateTime(d.year, d.month + 1, d.day),
    });
    notifyListeners();
  }

  void payInstallment(Debt d) {
    final amt = d.installment > d.remaining ? d.remaining : d.installment;
    d.remaining -= amt;
    addTxn(Txn(uid(), '${d.name} – installment', ds(kToday), TType.expense, amt, mainChecking.id, 'Debts & Installments', party: d.name));
  }

  void settle(SharedExp e) {
    for (final s in e.shares) {
      s.paid = true;
    }
    for (final m in members) {
      if (m.key == 'Faris') m.unsettled = 0;
    }
    log('settle ${e.title}');
    notifyListeners();
  }

  // ── calendar ──
  List<Ev> get events {
    final out = <Ev>[];
    final sal = txns.where((x) => x.type == TType.income && x.category == 'Salary').toList()..sort((a, b) => a.date.compareTo(b.date));
    if (sal.isNotEmpty) {
      final last = sal.last;
      final day = DateTime.parse(last.date).day;
      for (var m = -1; m <= 3; m++) {
        out.add(Ev(ar ? 'إيداع الراتب' : 'Salary deposit', 'income', DateTime(kToday.year, kToday.month + m, day), last.amount, true));
      }
    }
    for (final d in debts) {
      final end = DateTime.parse(d.due);
      for (var m = -1; m < 36; m++) {
        final dt = DateTime(kToday.year, kToday.month + m, d.payDay);
        if (dt.isAfter(end)) break;
        out.add(Ev(d.name, 'loan', dt, d.installment, false, d));
      }
    }
    for (final b in bills.where((b) => b.active)) {
      out.add(Ev(b.name, 'bill', DateTime.parse(b.due), b.amount, false, b));
    }
    return out;
  }

  // ── serialization (persistence + file backup) ──
  Map<String, dynamic> toMap({bool secrets = false}) => {
        'app': 'mizan',
        'version': 2,
        'savedAt': DateTime.now().toIso8601String(),
        'idn': _n,
        'accounts': [for (final a in accounts) {'id': a.id, 'name': a.name, 'owner': a.owner, 'type': a.type.name, 'bal': a.bal, 'desc': a.desc, 'active': a.active, 'rec': a.reconciled}],
        'txns': [
          for (final x in txns)
            {'id': x.id, 'title': x.title, 'date': x.date, 'type': x.type.name, 'amount': x.amount, 'account': x.account, 'to': x.to, 'category': x.category, 'party': x.party, 'member': x.member, 'family': x.family}
        ],
        'budgets': [for (final b in budgets) {'id': b.id, 'name': b.name, 'category': b.category, 'cap': b.cap, 'rollover': b.rollover}],
        'goals': [for (final g in goals) {'id': g.id, 'name': g.name, 'desc': g.desc, 'target': g.target, 'saved': g.saved, 'due': g.due}],
        'bills': [for (final b in bills) {'id': b.id, 'name': b.name, 'cat': b.cat, 'freq': b.freq, 'amount': b.amount, 'due': b.due, 'vendor': b.vendor, 'active': b.active}],
        'debts': [
          for (final d in debts)
            {'id': d.id, 'name': d.name, 'desc': d.desc, 'due': d.due, 'rate': d.rate, 'original': d.original, 'remaining': d.remaining, 'installment': d.installment, 'payDay': d.payDay}
        ],
        'assets': [for (final a in assets) {'id': a.id, 'name': a.name, 'kind': a.kind, 'date': a.date, 'desc': a.desc, 'cost': a.cost, 'value': a.value}],
        'members': [
          for (final m in members)
            {'key': m.key, 'label': m.label, 'badge': m.badge, 'roleAr': m.roleAr, 'roleEn': m.roleEn, 'color': _ci(_palette.indexOf(m.color)), 'unsettled': m.unsettled, 'allowance': m.allowance, 'spent': m.spent}
        ],
        'shared': [
          for (final e in shared)
            {
              'id': e.id,
              'title': e.title,
              'payer': e.payer,
              'date': e.date,
              'cat': e.cat,
              'amount': e.amount,
              'shares': [for (final sh in e.shares) {'who': sh.who, 'amount': sh.amount, 'paid': sh.paid}]
            }
        ],
        'receivable': receivable,
        'audit': audit.take(200).toList(),
        'chat': [for (final m in (chat.length > 40 ? chat.sublist(chat.length - 40) : chat)) {'u': m.user, 't': m.text}],
        'settings': {
          'ar': ar,
          'dark': dark,
          'hide': hide,
          'base': base,
          'period': period,
          'uname': uname,
          'email': email,
          'phone': phone,
          'tz': tz,
          'model': model,
          'aiShare': aiShare,
          if (secrets) ...{'pinOn': pinOn, 'pin': pin, 'apiKey': apiKey},
        },
      };

  void loadMap(Map<String, dynamic> m) {
    List<dynamic> l(String k) => (m[k] as List?) ?? const [];
    accounts = l('accounts').map<Account>((e) {
      final a = Account(e['id'], e['name'], e['owner'] ?? '', AccType.values.byName(e['type']), _d(e['bal'] ?? e['balance']), e['desc'] ?? '');
      a.active = e['active'] ?? true;
      a.reconciled = e['rec'] ?? false;
      return a;
    }).toList();
    final rawTx = m['txns'] != null ? l('txns') : l('transactions');
    txns = rawTx
        .map<Txn>((e) => Txn(e['id'], e['title'], e['date'], TType.values.byName(e['type']), _d(e['amount']), e['account'], e['category'],
            to: e['to'], party: e['party'] ?? '', member: e['member'] ?? 'Amro', family: e['family'] ?? false))
        .toList();
    budgets = l('budgets').map<Budget>((e) => Budget(e['id'], e['name'], e['category'], _d(e['cap']), rollover: e['rollover'] ?? false)).toList();
    goals = l('goals').map<Goal>((e) => Goal(e['id'], e['name'], e['desc'] ?? '', _d(e['target']), _d(e['saved']), e['due'])).toList();
    bills = l('bills').map<Bill>((e) {
      final b = Bill(e['id'], e['name'], e['cat'], e['freq'], _d(e['amount']), e['due'], e['vendor'] ?? '');
      b.active = e['active'] ?? true;
      return b;
    }).toList();
    debts = l('debts')
        .map<Debt>((e) => Debt(e['id'], e['name'], e['desc'] ?? '', e['due'] ?? ds(kToday), _d(e['rate']), _d(e['original']), _d(e['remaining']), _d(e['installment']), payDay: e['payDay'] ?? 28))
        .toList();
    assets = l('assets').map<Asset>((e) => Asset(e['id'], e['name'], e['kind'], e['date'] ?? '', e['desc'] ?? '', _d(e['cost']), _d(e['value']))).toList();
    members = l('members')
        .map<Member>((e) => Member(e['key'], e['label'], e['badge'], e['roleAr'] ?? '', e['roleEn'] ?? '', _palette[_ci(e['color'])], _d(e['unsettled']), allowance: _d(e['allowance']), spent: _d(e['spent'])))
        .toList();
    shared = l('shared')
        .map<SharedExp>((e) => SharedExp(e['id'], e['title'], e['payer'], e['date'], e['cat'], _d(e['amount']),
            [for (final sh in (e['shares'] as List)) Share(sh['who'], _d(sh['amount']), sh['paid'] ?? false)]))
        .toList();
    receivable = _d(m['receivable']);
    audit = [for (final a in l('audit')) a.toString()];
    chat = l('chat').map<ChatMsg>((e) => ChatMsg(e['u'] ?? false, (e['t'] ?? '').toString())).toList();
    _n = (m['idn'] as num?)?.toInt() ?? _n;
    final st = (m['settings'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    ar = st['ar'] ?? ar;
    dark = st['dark'] ?? dark;
    hide = st['hide'] ?? hide;
    base = st['base'] ?? base;
    period = st['period'] ?? period;
    uname = st['uname'] ?? uname;
    email = st['email'] ?? email;
    phone = st['phone'] ?? phone;
    tz = st['tz'] ?? tz;
    model = st['model'] ?? model;
    aiShare = st['aiShare'] ?? aiShare;
    if (st.containsKey('pin')) {
      pin = st['pin'] ?? '';
      pinOn = st['pinOn'] ?? false;
    }
    if (st.containsKey('apiKey')) apiKey = st['apiKey'] ?? '';
    if (accounts.isEmpty) accounts = [Account('a1', 'Main Account', 'Amro', AccType.checking, 0, '')];
    if (members.isEmpty) blankMembers();
  }

  void blankMembers() {
    members = [
      Member('Amro', '$uname (Primary)', 'PRIMARY', 'رب الأسرة (مالك)', 'Head of household (Owner)', Pal.green, 0),
      Member('Shared', 'Shared Household', 'OTHER', 'حساب مشترك', 'Shared account', Pal.violet, 0),
    ];
  }

  /// Full JSON backup (never contains the PIN or API key).
  String exportJson() => JsonEncoder.withIndent('  ').convert(toMap());

  /// Restores everything from a Mizan backup. Returns an error string or null.
  String? restore(String src) {
    try {
      final m = jsonDecode(src) as Map<String, dynamic>;
      if (m['app'] != 'mizan') return 'Not a Mizan backup';
      loadMap(m);
      log('restore backup');
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  String exportCsv() {
    final b = StringBuffer('date,title,type,amount,account,category,party,member\n');
    for (final x in txns) {
      b.writeln([x.date, csvQ(x.title), x.type.name, x.amount, csvQ(acc(x.account)?.name ?? ''), csvQ(x.category), csvQ(x.party), x.member].join(','));
    }
    return b.toString();
  }

  /// Imports transactions from CSV (own export or a bank statement with date/description/amount columns).
  ({int added, int skipped}) importCsv(String input) {
    final src = input.replaceAll('\uFEFF', '').replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = src.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.length < 2) return (added: 0, skipped: 0);
    final head = csvLine(lines.first).map((h) => h.trim().toLowerCase()).toList();
    int col(List<String> names) {
      for (var i = 0; i < head.length; i++) {
        if (names.contains(head[i])) return i;
      }
      return -1;
    }

    final iDate = col(['date', 'transaction date', 'booking date', 'التاريخ', 'تاريخ']);
    final iTitle = col(['title', 'description', 'details', 'memo', 'narration', 'الوصف', 'وصف', 'البيان']);
    final iType = col(['type', 'النوع']);
    final iAmt = col(['amount', 'value', 'المبلغ']);
    final iAcc = col(['account', 'الحساب']);
    final iCat = col(['category', 'التصنيف']);
    final iParty = col(['party', 'merchant', 'payee']);
    if (iDate < 0 || iAmt < 0) return (added: 0, skipped: lines.length - 1);
    var added = 0, skipped = 0;
    for (final line in lines.skip(1)) {
      final c = csvLine(line);
      String cell(int i) => i >= 0 && i < c.length ? c[i].trim() : '';
      var date = DateTime.tryParse(cell(iDate));
      if (date == null) {
        final mm = RegExp(r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})$').firstMatch(cell(iDate));
        if (mm != null) date = DateTime(int.parse(mm.group(3)!), int.parse(mm.group(2)!), int.parse(mm.group(1)!));
      }
      final amt = parseNum(cell(iAmt));
      if (date == null || amt == 0) {
        skipped++;
        continue;
      }
      final typeName = cell(iType).toLowerCase();
      final type = TType.values.where((t) => t.name == typeName).firstOrNull ?? (amt < 0 ? TType.expense : TType.income);
      Account? target;
      final accName = cell(iAcc).toLowerCase();
      for (final a in accounts) {
        if (accName.isNotEmpty && a.name.toLowerCase() == accName) target = a;
      }
      target ??= mainChecking;
      final x = Txn(uid(), cell(iTitle).isEmpty ? 'Imported' : cell(iTitle), ds(date), type, amt.abs(), target.id, cell(iCat).isEmpty ? 'Other' : cell(iCat), party: cell(iParty));
      if (type == TType.transfer) {
        skipped++;
        continue;
      }
      _apply(x, 1);
      txns.add(x);
      added++;
    }
    log('import csv: $added rows');
    notifyListeners();
    return (added: added, skipped: skipped);
  }

  // ── context for the AI advisor (no name, email, phone, PIN or key) ──
  String ledgerSummary() {
    double r(double v) => (v * 100).round() / 100;
    final b = StringBuffer();
    b.writeln('Date: ${ds(kToday)}. Amounts in SAR (1 USD = $kRate SAR).');
    b.writeln('Net worth: ${r(liquidSar + physSar - debtSar)}; liquid assets (banks, cash, wallets, investments): ${r(liquidSar)}; physical assets: ${r(physSar)}; debts incl. cards: ${r(debtSar)}.');
    b.writeln('Overall savings rate: $_rate%.');
    b.writeln('Accounts:');
    for (final a in accounts.where((a) => a.active)) {
      b.writeln('- ${a.name} [${a.type.name}] ${r(a.bal)}');
    }
    final mStart = DateTime(kToday.year, kToday.month, 1);
    final mt = txns.where((x) {
      final d = DateTime.parse(x.date);
      return !d.isBefore(mStart) && !d.isAfter(kToday);
    }).toList();
    final inc = _sum(mt.where((x) => x.type == TType.income).map((x) => x.amount));
    final exp = _sum(mt.where((x) => x.type == TType.expense).map((x) => x.amount));
    b.writeln('This month: income ${r(inc)}, expenses ${r(exp)}.');
    final cat = <String, double>{};
    for (final x in mt.where((x) => x.type == TType.expense)) {
      cat[x.category] = (cat[x.category] ?? 0) + x.amount;
    }
    if (cat.isNotEmpty) b.writeln('Spending by category this month: ${cat.entries.map((e) => '${e.key} ${r(e.value)}').join(', ')}.');
    if (budgets.isNotEmpty) {
      b.writeln('Budgets (spent/cap):');
      for (final x in budgets) {
        b.writeln('- ${x.name}: ${r(budgetSpent(x))}/${r(x.cap)}');
      }
    }
    if (goals.isNotEmpty) {
      b.writeln('Savings goals (saved/target, due):');
      for (final g in goals) {
        b.writeln('- ${g.name}: ${r(g.saved)}/${r(g.target)}, due ${g.due}');
      }
    }
    if (debts.isNotEmpty) {
      b.writeln('Debts:');
      for (final d in debts) {
        b.writeln('- ${d.name}: remaining ${r(d.remaining)} of ${r(d.original)}, instalment ${r(d.installment)}, rate ${d.rate}%, due ${d.due}');
      }
    }
    if (bills.isNotEmpty) {
      b.writeln('Recurring bills:');
      for (final x in bills.where((x) => x.active)) {
        b.writeln('- ${x.name}: ${r(x.amount)} ${x.freq}, next due ${x.due}');
      }
    }
    if (assets.isNotEmpty) {
      b.writeln('Physical assets (value, cost):');
      for (final a in assets) {
        b.writeln('- ${a.name} [${a.kind}]: ${r(a.value)}, bought for ${r(a.cost)}');
      }
    }
    final recent = (List<Txn>.from(txns)..sort((a, b) => b.date.compareTo(a.date))).take(25);
    b.writeln('Recent transactions:');
    for (final x in recent) {
      b.writeln('- ${x.date} ${x.title} [${x.type.name}] ${r(x.amount)} ${x.category}');
    }
    return b.toString();
  }

  // ── offline fallback advisor (used when no Gemini key is set or the call fails) ──
  String get greeting => ar
      ? 'أهلاً بك في المستشار المالي لميزان. أنا مطلع بشكل مباشر على دفتر أستاذك المحاسبي المتوازن.\n\nصافي ثروتك الحالي هو **${fmt(netWorth)}**، ومعدل ادخارك الشهري **${pc(_rate)}**.\n\nكيف يمكنني مساعدتك اليوم في التخطيط المالي، حساب الزكاة، مراجعة الميزانيات، أو تسريع أهدافك؟'
      : 'Welcome to Mizan Financial Advisor. I read your balanced double-entry ledger directly.\n\nYour net worth is **${fmt(netWorth)}** and your monthly savings rate is **${pc(_rate)}**.\n\nHow can I help with planning, zakat, budgets or accelerating your goals?';

  int get _rate {
    final i = _sum(txns.where((x) => x.type == TType.income).map((x) => x.amount));
    final e = _sum(txns.where((x) => x.type == TType.expense).map((x) => x.amount));
    return i > 0 ? ((i - e) / i * 100).round() : 0;
  }

  String advise(String q) {
    final l = q.toLowerCase();
    bool has(List<String> k) => k.any(l.contains);
    final totalExp = _sum(txns.where((x) => x.type == TType.expense).map((x) => x.amount));
    if (has(['زكاة', 'zakat'])) {
      var gold = 0.0;
      for (final a in assets) {
        if (a.kind == 'Gold Metals') gold += a.value;
      }
      final double pool = liquidSar + gold - creditDue;
      final double nisab = 85 * (gold > 0 ? gold / 250 : 350.0);
      final double z = pool >= nisab ? pool * 0.025 : 0.0;
      return ar
          ? 'الوعاء الزكوي التقريبي = النقد والحسابات والاستثمارات (${sar(liquidSar)}) + الذهب (${sar(gold)}) − المستحق على البطاقات (${sar(creditDue)}) = **${sar(pool)}**.\nالنصاب (85 غرام ذهب) ≈ ${sar(nisab)}.\nالزكاة المستحقة (2.5%) ≈ **${sar(z)}**.\n\nهذا تقدير آلي؛ يُنصح بمراجعة جهة شرعية لحالتك.'
          : 'Zakatable pool ≈ cash & investments (${sar(liquidSar)}) + gold (${sar(gold)}) − card dues (${sar(creditDue)}) = **${sar(pool)}**.\nNisab (85 g gold) ≈ ${sar(nisab)}.\nZakat due (2.5%) ≈ **${sar(z)}**.\n\nThis is an automated estimate – please confirm with a scholar.';
    }
    if (has(['مطاعم', 'ترفيه', '30', 'restaurant', 'dining', 'save more'])) {
      final top = catBreakdown.isNotEmpty ? catBreakdown.first : null;
      final double topVal = top?.value ?? 0.0;
      return ar
          ? 'إجمالي مصروفاتك هذا الشهر ${sar(totalExp)}. أكبر بند: **${top?.key ?? '-'}** (${sar(topVal)}).\nلرفع الادخار إلى 30%: خفّض المطاعم والترفيه بنسبة 25%، وثبّت ميزانية البقالة، وحوّل الفائض تلقائياً إلى صندوق الطوارئ عند نزول الراتب.'
          : 'Total spending this month is ${sar(totalExp)}; the top category is **${top?.key ?? '-'}** (${sar(topVal)}).\nTo reach a 30% savings rate: cut dining/leisure by ~25%, cap groceries, and auto-transfer the surplus to your emergency fund on payday.';
    }
    if (has(['خطة', 'قسط', 'طوارئ', 'تمويل', 'plan', 'debt', 'emergency', 'loan'])) {
      if (goals.isEmpty) {
        return ar ? 'لا توجد أهداف ادخار مسجلة بعد. أضف هدف صندوق طوارئ ثم اسألني عن خطة السداد.' : 'No savings goals yet. Add an emergency-fund goal and ask me again for a plan.';
      }
      final g = goals.firstWhere((g) => g.name.contains('Emergency'), orElse: () => goals.first);
      final double gap = g.target - g.saved;
      final double inst = debts.isEmpty ? 0.0 : debts.first.installment;
      final double perMonth = gap / monthsLeft(g.due);
      return ar
          ? 'خطة مقترحة:\n١) استمر في سداد قسط ${sar(inst)} شهرياً.\n٢) المتبقي لـ ${g.name} **${sar(gap)}** — بإيداع ${sar(perMonth)} شهرياً تصل للهدف في ${dg('${monthsLeft(g.due)}')} أشهر.\n٣) لا تضف التزامات جديدة قبل اكتمال الصندوق.'
          : 'Suggested plan:\n1) Keep paying the ${sar(inst)} monthly instalment.\n2) ${g.name} still needs **${sar(gap)}** — deposit ${sar(perMonth)}/month to finish in ${monthsLeft(g.due)} months.\n3) Avoid new commitments until the fund is complete.';
    }
    if (has(['فحص', 'ملاءة', 'صحة', 'health', 'check', 'review'])) {
      final double cover = totalExp > 0 ? availSar / totalExp : 0.0;
      return ar
          ? 'فحص الملاءة المالية:\n• صافي الثروة: **${fmt(netWorth)}**\n• معدل الادخار: **${pc(_rate)}**\n• السيولة المتاحة تغطي ≈ **${dg(cover.toStringAsFixed(1))}** أضعاف مصروفات الشهر.\n• ديون ${money(debtSar)} مقابل أصول ${fmt(assetsBase)} — نسبة مديونية منخفضة.\nالتقييم: وضع مالي قوي.'
          : 'Solvency check:\n• Net worth: **${fmt(netWorth)}**\n• Savings rate: **${pc(_rate)}**\n• Available liquidity covers ≈ **${cover.toStringAsFixed(1)}×** this month\'s spending.\n• Debts ${money(debtSar)} vs assets ${fmt(assetsBase)} — low leverage.\nVerdict: strong position.';
    }
    return ar
        ? 'سؤال جيد. بناءً على دفترك: صافي الثروة **${fmt(netWorth)}** ومعدل الادخار **${pc(_rate)}**. جرّب أن تسأل عن: الزكاة، خفض المصروفات، خطة سداد، أو فحص شامل للملاءة المالية.'
        : 'Good question. Based on your ledger: net worth **${fmt(netWorth)}**, savings rate **${pc(_rate)}**. Try asking about zakat, cutting expenses, a repayment plan, or a full solvency check.';
  }
}
