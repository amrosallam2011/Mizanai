import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'world.dart';

export 'world.dart';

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

/// Splits one CSV line, honouring double-quoted fields.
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

const kCats = [
  'Salary', 'Freelancing', 'Business Income', 'Investments & Dividends', 'Food & Groceries', 'Restaurants & Cafes', 'Utilities',
  'Internet & Telephone', 'Fuel & Petrol', 'Transport', 'Housing & Rent', 'Entertainment & Outings', 'Subscriptions & Memberships',
  'Insurance', 'Health', 'Education', 'Shopping', 'Zakat & Charity', 'Remittances', 'Debts & Installments', 'Internal Transfer',
  'Cash Withdrawal (ATM)', 'Other'
];
const _catAr = {
  'Salary': 'الراتب',
  'Freelancing': 'عمل حر',
  'Business Income': 'دخل تجاري',
  'Investments & Dividends': 'استثمارات وأرباح',
  'Food & Groceries': 'بقالة وغذاء',
  'Restaurants & Cafes': 'مطاعم ومقاهي',
  'Utilities': 'كهرباء ومياه وطاقة',
  'Internet & Telephone': 'إنترنت واتصالات',
  'Fuel & Petrol': 'وقود وبنزين',
  'Transport': 'مواصلات',
  'Housing & Rent': 'سكن وإيجار',
  'Entertainment & Outings': 'ترفيه ونزهات',
  'Subscriptions & Memberships': 'اشتراكات وعضويات',
  'Insurance': 'تأمين',
  'Health': 'صحة',
  'Education': 'تعليم',
  'Shopping': 'تسوق',
  'Zakat & Charity': 'زكاة وصدقات',
  'Remittances': 'حوالات',
  'Debts & Installments': 'ديون وأقساط',
  'Internal Transfer': 'تحويل داخلي',
  'Cash Withdrawal (ATM)': 'سحب نقدي (صراف)',
  'Other': 'أخرى',
};

// ───────────── Theme palette ─────────────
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

// ───────────── Models ─────────────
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
  String id, name, owner, desc, cur, bank;
  AccType type;
  double bal; // in the account's own currency (cur)
  bool active = true, reconciled = false;
  Account(this.id, this.name, this.owner, this.type, this.bal, this.desc, {this.cur = 'USD', this.bank = ''});
}

class Txn {
  String id, title, date, account, category, party, member;
  String? to;
  TType type;
  double amount; // in the currency of `account`
  double? toAmount; // transfers: amount received in the currency of `to`
  bool family;
  /// Repeat rule like 'month:1' (every month) or 'week:2' (every 2 weeks); empty = one-off.
  String recur = '';
  /// Date of the next automatic entry for a repeating transaction.
  String next = '';
  /// True for entries generated automatically by a repeat rule.
  bool auto = false;
  Txn(this.id, this.title, this.date, this.type, this.amount, this.account, this.category,
      {this.to, this.toAmount, this.party = '', this.member = 'me', this.family = false});
}

class Budget {
  String id, name;
  String? category; // null = total household budget
  double cap; // ledger currency
  bool rollover;
  Budget(this.id, this.name, this.category, this.cap, {this.rollover = false});
}

class Goal {
  String id, name, desc, due;
  double target, saved; // ledger currency
  Goal(this.id, this.name, this.desc, this.target, this.saved, this.due);
}

class Bill {
  String id, name, cat, freq, due, vendor;
  double amount; // ledger currency
  bool active = true;
  Bill(this.id, this.name, this.cat, this.freq, this.amount, this.due, this.vendor);
}

class Debt {
  String id, name, desc, due;
  double rate, original, remaining, installment; // ledger currency
  int payDay;
  Debt(this.id, this.name, this.desc, this.due, this.rate, this.original, this.remaining, this.installment, {this.payDay = 28});
}

class Asset {
  String id, name, kind, date, desc;
  double cost, value; // ledger currency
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
  final double amount; // ledger currency
  final bool income;
  final Object? ref;
  Ev(this.title, this.kind, this.date, this.amount, this.income, [this.ref]);
}

// ───────────── Scope ─────────────
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension Ctx on BuildContext {
  AppState get s => AppScope.of(this);
  Pal get p => Pal(Theme.of(this).brightness == Brightness.dark);
  String t(String ar, String en) => s.ar ? ar : en;
}

// ───────────── App state / engine ─────────────
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  bool ar = true, dark = true, hide = false, pinOn = false, bioOn = false, locked = false, aiShare = true, aiShareFree = false, countryChosen = false;
  String pin = '', cc = 'YER', base = 'YER', period = 'month', member = 'all', country = 'YE';
  String uname = '', email = '', phone = '', tz = '';
  String apiKey = '', model = 'gemini-2.5-flash', ratesDate = '';
  // AI advisor: 'free' (no key), 'gemini' (own key) or 'openai' (OpenAI or any OpenAI-compatible service, own key).
  String aiProvider = 'free', oaiKey = '', oaiBase = 'https://api.openai.com/v1', oaiModel = 'gpt-4o-mini';
  double fontScale = 1.0; // app-wide text size multiplier (Settings)
  List<String> customPeriods = []; // user-added repeat periods, e.g. 'week:2'
  // Units of each currency per 1 USD. Defaults are rough placeholders: update online or edit them in Settings.
  Map<String, double> rates = {for (final c in kCurList) c.code: c.rate};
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
  bool _loaded = false, external = false;
  DateTime? _pausedAt, _grace;

  AppState() {
    blank();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  bool get lockOn => pinOn || bioOn;

  // ── country / currency helpers ──
  Country get countryObj => countryByCode(country);
  String get localCur => countryObj.cur;
  String countryName(Country c) => ar ? c.ar : c.en;

  /// Local currency first, then the international ones (USD, EUR, GBP, SAR, AED), then all the others.
  List<String> get currencyOrder {
    final out = <String>[localCur];
    for (final c in kIntl) {
      if (!out.contains(c)) out.add(c);
    }
    for (final c in kCurList) {
      if (!out.contains(c.code)) out.add(c.code);
    }
    return out;
  }

  bool get isEmptyLedger => accounts.isEmpty && txns.isEmpty && budgets.isEmpty && goals.isEmpty && bills.isEmpty && debts.isEmpty && assets.isEmpty;

  /// Selects the user's country. While the ledger is still empty the ledger/display currency follows the local currency.
  /// Returns true when the ledger currency was switched.
  bool setCountry(String code) {
    country = code;
    countryChosen = true;
    var switched = false;
    if (isEmptyLedger) {
      cc = localCur;
      base = localCur;
      switched = true;
    }
    log('الدولة: ${countryName(countryObj)}', 'country: ${countryObj.en}');
    notifyListeners();
    return switched;
  }

  /// Applies freshly downloaded exchange rates (units per USD).
  void applyRates(Map<String, double> r) {
    r.forEach((k, v) {
      if (v > 0) rates[k] = v;
    });
    rates['USD'] = 1.0;
    ratesDate = ds(kToday);
    notifyListeners();
  }

  // ── repeating transactions ──
  static const basePeriods = ['day:1', 'week:1', 'month:1', 'year:1'];
  List<String> get periodKeys => [...basePeriods, ...customPeriods.where((k) => !basePeriods.contains(k))];

  /// Human name of a repeat key: '' -> no repeat, 'month:1' -> Monthly, 'week:2' -> every 2 weeks.
  String recurName(String key) {
    if (key.isEmpty) return ar ? 'بدون تكرار' : 'No repeat';
    final p = key.split(':');
    final u = p[0];
    final n = int.tryParse(p.length > 1 ? p[1] : '1') ?? 1;
    if (n == 1) {
      return switch (u) {
        'day' => ar ? 'يومياً' : 'Daily',
        'week' => ar ? 'أسبوعياً' : 'Weekly',
        'month' => ar ? 'شهرياً' : 'Monthly',
        _ => ar ? 'سنوياً' : 'Yearly',
      };
    }
    if (!ar) return 'Every $n ${u}s';
    const dual = {'day': 'يومين', 'week': 'أسبوعين', 'month': 'شهرين', 'year': 'سنتين'};
    const plural = {'day': 'أيام', 'week': 'أسابيع', 'month': 'أشهر', 'year': 'سنوات'};
    const single = {'day': 'يوماً', 'week': 'أسبوعاً', 'month': 'شهراً', 'year': 'سنة'};
    if (n == 2) return 'كل ${dual[u] ?? u}';
    return 'كل ${dg('$n')} ${(n <= 10 ? plural[u] : single[u]) ?? u}';
  }

  DateTime advance(DateTime d, String key) {
    final p = key.split(':');
    final n = int.tryParse(p.length > 1 ? p[1] : '1') ?? 1;
    if (p[0] == 'day') return DateTime(d.year, d.month, d.day + n);
    if (p[0] == 'week') return DateTime(d.year, d.month, d.day + 7 * n);
    if (p[0] == 'month') {
      final m = d.month + n;
      final last = DateTime(d.year, m + 1, 0).day;
      return DateTime(d.year, m, d.day > last ? last : d.day);
    }
    final last = DateTime(d.year + n, d.month + 1, 0).day;
    return DateTime(d.year + n, d.month, d.day > last ? last : d.day);
  }

  /// Posts every automatic entry that has become due (up to today) for repeating transactions.
  int processRecurring() {
    var made = 0;
    final templates = txns.where((x) => x.recur.isNotEmpty && x.next.isNotEmpty).toList();
    for (final x in templates) {
      final parsed = DateTime.tryParse(x.next);
      if (parsed == null) continue;
      var due = parsed;
      var guard = 0;
      while (!due.isAfter(kToday) && guard++ < 400) {
        final c = Txn(uid(), x.title, ds(due), x.type, x.amount, x.account, x.category, to: x.to, toAmount: x.toAmount, party: x.party, member: x.member, family: x.family);
        c.auto = true;
        _apply(c, 1);
        txns.add(c);
        made++;
        due = advance(due, x.recur);
        x.next = ds(due);
      }
    }
    if (made > 0) {
      log('تم تسجيل $made معاملة متكررة تلقائياً', '$made repeating transaction(s) posted automatically');
      notifyListeners();
    }
    return made;
  }

  // ── persistence ──
  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      await _prefs!.remove('mizan_state'); // v1.x demo data is discarded
      await _prefs!.remove('mizan_state_corrupt');
      final raw = _prefs!.getString('mizan_v3');
      if (raw != null) {
        try {
          loadMap(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {
          await _prefs!.setString('mizan_v3_corrupt', raw); // never lose the original
          blank();
        }
      }
    } catch (_) {}
    if (!countryChosen && (accounts.isNotEmpty || txns.isNotEmpty)) countryChosen = true; // existing users keep their setup
    if (lockOn) locked = true;
    _loaded = true;
    processRecurring();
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
    p.setString('mizan_v3', jsonEncode(toMap(secrets: true)));
  }

  void flush() {
    _timer?.cancel();
    _save();
  }

  /// Run camera / file picker / share sheet / biometric prompt without triggering the app lock.
  Future<T> runExternal<T>(Future<T> Function() f) async {
    external = true;
    try {
      return await f();
    } finally {
      external = false;
      _grace = DateTime.now().add(const Duration(seconds: 3));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) {
      final away = _pausedAt == null ? 0 : DateTime.now().difference(_pausedAt!).inSeconds;
      final inGrace = _grace != null && DateTime.now().isBefore(_grace!);
      if (lockOn && !external && !inGrace && away >= 5) {
        locked = true;
        notifyListeners();
      }
      _pausedAt = null;
      if (_loaded) processRecurring();
    } else {
      _pausedAt ??= DateTime.now();
      flush();
    }
  }

  String uid() => 'x${_n++}';
  void changed() => notifyListeners();
  void go(int i) {
    tab = i;
    notifyListeners();
  }

  /// Empty but valid state: no accounts, you + shared household.
  void blank() {
    accounts = [];
    txns = [];
    budgets = [];
    goals = [];
    bills = [];
    debts = [];
    assets = [];
    shared = [];
    chat = [];
    audit = [];
    receivable = 0;
    blankMembers();
  }

  void blankMembers() {
    members = [
      Member('me', '', 'PRIMARY', 'رب الأسرة (مالك)', 'Head of household (Owner)', Pal.green, 0),
      Member('shared', '', 'OTHER', 'حساب مشترك', 'Shared account', Pal.violet, 0),
    ];
  }

  void clearAll() {
    blank();
    log('مسح كل البيانات', 'clear all data');
    notifyListeners();
  }

  void log(String a, [String? e]) => audit.insert(0, '${ds(kToday)} · ${ar ? a : (e ?? a)}');

  // ── currencies & formatting ──
  double rate(String code) => rates[code] ?? 1.0;
  double convert(double v, String from, String to) => from == to ? v : v / rate(from) * rate(to);
  double conv(double ledgerValue) => convert(ledgerValue, cc, base); // ledger -> display currency
  double inLedger(double v, String from) => convert(v, from, cc);
  double tv(Txn x) => inLedger(x.amount, acc(x.account)?.cur ?? cc); // transaction value in ledger currency

  String sym(String code) {
    final c = curInfo(code);
    if (c == null) return code;
    if (code == 'USD' || code == 'EUR' || code == 'GBP') return c.sym;
    return ar ? c.sym : code;
  }

  String curName(String code) {
    final c = curInfo(code);
    return c == null ? code : '${ar ? c.ar : c.en} ($code)';
  }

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

  /// Formats [v] as an amount in currency [code] (decimals follow the currency).
  String cur(double v, String code, {bool sign = false}) {
    if (hide) return '••••••';
    final sg = v < 0 ? '-' : (sign ? '+' : '');
    final txt = n(v, d: curInfo(code)?.dec ?? 2);
    if (code == 'USD' || code == 'EUR' || code == 'GBP') return '$sg${sym(code)} $txt';
    return ar ? '$sg${sym(code)} $txt' : '$sg$code $txt';
  }

  String fmt(double baseValue, {bool sign = false}) => cur(baseValue, base, sign: sign); // value already in display currency
  String money(double ledgerValue, {bool sign = false}) => cur(conv(ledgerValue), base, sign: sign); // ledger -> display
  String nat(double ledgerValue, {bool sign = false}) => cur(ledgerValue, cc, sign: sign); // ledger currency
  String accFmt(Account? a, double v, {bool sign = false}) => cur(v, a?.cur ?? cc, sign: sign); // account currency
  String pc(num v) => dg('${v.round()}%');

  // ── localized labels (so the whole UI follows the language) ──
  String typeName(AccType t) => switch (t) {
        AccType.checking => ar ? 'حساب جاري' : 'Current account',
        AccType.savings => ar ? 'حساب توفير' : 'Savings account',
        AccType.cash => ar ? 'محفظة نقدية (كاش)' : 'Cash wallet',
        AccType.wallet => ar ? 'محفظة إلكترونية' : 'E-wallet',
        AccType.credit => ar ? 'بطاقة ائتمانية' : 'Credit card',
        AccType.investment => ar ? 'حساب استثماري' : 'Investment account',
      };
  String typeLabel(TType t) => switch (t) {
        TType.income => ar ? 'دخل' : 'Income',
        TType.expense => ar ? 'مصروف' : 'Expense',
        TType.transfer => ar ? 'تحويل' : 'Transfer',
      };
  String catName(String k) => ar ? (_catAr[k] ?? k) : k;
  String freqName(String f) => switch (f) {
        'monthly' => ar ? 'شهري' : 'Monthly',
        'yearly' => ar ? 'سنوي' : 'Yearly',
        _ => ar ? 'مخصص' : 'Custom',
      };
  String kindName(String k) => switch (k) {
        'Real Estate' => ar ? 'عقار' : 'Real estate',
        'Vehicle' => ar ? 'مركبة' : 'Vehicle',
        'Gold Metals' => ar ? 'ذهب ومعادن' : 'Gold & metals',
        'Other' => ar ? 'أخرى' : 'Other',
        _ => k,
      };
  String bankName(String key) {
    final b = findBank(key);
    return b == null ? '' : (ar ? b.ar : b.en);
  }

  String memberLabel(Member m) {
    if (m.key == 'me') return uname.trim().isEmpty ? (ar ? 'أنا' : 'Me') : uname.trim();
    if (m.key == 'shared') return ar ? 'الحساب المشترك' : 'Shared household';
    return m.label;
  }

  String badgeName(String b) => switch (b) {
        'PRIMARY' => ar ? 'الرئيسي' : 'Primary',
        'SPOUSE' => ar ? 'الزوج/الزوجة' : 'Spouse',
        'CHILD' => ar ? 'ابن/ابنة' : 'Child',
        _ => ar ? 'آخر' : 'Other',
      };

  // ── lookups ──
  Account? acc(String? id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Default account for automatic entries (bill payments, allowance, receipts).
  Account? get mainAccount {
    for (final a in accounts) {
      if (a.active && a.type == AccType.checking) return a;
    }
    for (final a in accounts) {
      if (a.active && a.type != AccType.credit && a.type != AccType.investment) return a;
    }
    for (final a in accounts) {
      if (a.active) return a;
    }
    return null;
  }

  double _sum(Iterable<double> it) => it.fold(0.0, (p, e) => p + e);
  int opsOf(Account a) => txns.where((x) => x.account == a.id || x.to == a.id).length;

  // ── wealth equation (all in ledger currency) ──
  double get liquid => _sum(accounts.where((a) => a.active && a.type != AccType.credit).map((a) => inLedger(a.bal, a.cur)));
  double get avail => _sum(accounts.where((a) => a.active && (a.type == AccType.checking || a.type == AccType.cash || a.type == AccType.wallet)).map((a) => inLedger(a.bal, a.cur)));
  double get phys => _sum(assets.map((a) => a.value));
  double get creditDue => _sum(accounts.where((a) => a.type == AccType.credit && a.bal < 0).map((a) => inLedger(-a.bal, a.cur)));
  double get debtL => _sum(debts.map((d) => d.remaining)) + creditDue;
  double get assetsBase => r2(r2(conv(liquid)) + r2(conv(phys)));
  double get debtsBase => r2(conv(debtL));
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
  double get incomeL => _sum(periodTx.where((x) => x.type == TType.income).map(tv));
  double get expenseL => _sum(periodTx.where((x) => x.type == TType.expense).map(tv));
  List<MapEntry<String, double>> get catBreakdown {
    final m = <String, double>{};
    for (final x in periodTx.where((x) => x.type == TType.expense)) {
      m[x.category] = (m[x.category] ?? 0) + tv(x);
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
          if (x.type == TType.income) inc += tv(x);
          if (x.type == TType.expense) exp += tv(x);
        }
      }
      out.add((d, inc, exp));
    }
    return out;
  }

  double budgetSpent(Budget b) => _sum(txns
      .where((x) => x.type == TType.expense && (b.category == null || x.category == b.category) && x.date.startsWith('${kToday.year}-${kToday.month.toString().padLeft(2, '0')}'))
      .map(tv));
  double projected(double spent) => spent / kToday.day * DateTime(kToday.year, kToday.month + 1, 0).day;

  double get monthlyBills => _sum(bills.where((b) => b.active).map((b) => b.freq == 'yearly' ? b.amount / 12 : (b.freq == 'custom' ? b.amount / 6 : b.amount)));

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
        final t = acc(x.to);
        if (t != null) t.bal += (x.toAmount ?? convert(x.amount, a?.cur ?? cc, t.cur)) * dir;
    }
  }

  void addTxn(Txn x) {
    if (x.type == TType.transfer && x.toAmount == null) {
      final f = acc(x.account), t = acc(x.to);
      if (f != null && t != null) x.toAmount = convert(x.amount, f.cur, t.cur);
    }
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
    log('مطابقة ${a.name}', 'reconcile ${a.name}');
    notifyListeners();
  }

  /// Pays [b] from account [a]; [amtAcc] is in the account's currency.
  void payBill(Bill b, Account a, double amtAcc) {
    addTxn(Txn(uid(), b.name, ds(kToday), TType.expense, amtAcc, a.id, b.cat, party: b.vendor));
    final d = DateTime.parse(b.due);
    b.due = ds(switch (b.freq) {
      'yearly' => DateTime(d.year + 1, d.month, d.day),
      'custom' => DateTime(d.year, d.month + 6, d.day),
      _ => DateTime(d.year, d.month + 1, d.day),
    });
    notifyListeners();
  }

  void payInstallment(Debt d, Account a, double amtAcc) {
    final led = inLedger(amtAcc, a.cur);
    d.remaining = (d.remaining - led) < 0 ? 0 : d.remaining - led;
    addTxn(Txn(uid(), '${d.name} – ${ar ? 'قسط' : 'instalment'}', ds(kToday), TType.expense, amtAcc, a.id, 'Debts & Installments', party: d.name));
  }

  void settle(SharedExp e) {
    for (final s in e.shares) {
      s.paid = true;
    }
    log('تسوية ${e.title}', 'settle ${e.title}');
    notifyListeners();
  }

  /// Changes the ledger currency and converts every ledger-currency amount (budgets, goals, bills, debts, assets...).
  void changeLedgerCurrency(String nc) {
    if (nc == cc) return;
    double c(double v) => convert(v, cc, nc);
    for (final b in budgets) {
      b.cap = c(b.cap);
    }
    for (final g in goals) {
      g.target = c(g.target);
      g.saved = c(g.saved);
    }
    for (final b in bills) {
      b.amount = c(b.amount);
    }
    for (final d in debts) {
      d.original = c(d.original);
      d.remaining = c(d.remaining);
      d.installment = c(d.installment);
    }
    for (final a in assets) {
      a.cost = c(a.cost);
      a.value = c(a.value);
    }
    for (final m in members) {
      m.unsettled = c(m.unsettled);
      m.allowance = c(m.allowance);
      m.spent = c(m.spent);
    }
    for (final e in shared) {
      e.amount = c(e.amount);
      for (final s in e.shares) {
        s.amount = c(s.amount);
      }
    }
    receivable = c(receivable);
    log('تغيير عملة الدفتر إلى $nc', 'ledger currency changed to $nc');
    cc = nc;
    notifyListeners();
  }

  // ── calendar ──
  List<Ev> get events {
    final out = <Ev>[];
    final sal = txns.where((x) => x.type == TType.income && x.category == 'Salary').toList()..sort((a, b) => a.date.compareTo(b.date));
    if (sal.isNotEmpty) {
      final last = sal.last;
      final day = DateTime.parse(last.date).day;
      final amt = inLedger(last.amount, acc(last.account)?.cur ?? cc);
      for (var m = -1; m <= 3; m++) {
        out.add(Ev(ar ? 'إيداع الراتب' : 'Salary deposit', 'income', DateTime(kToday.year, kToday.month + m, day), amt, true));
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
        'version': 3,
        'savedAt': DateTime.now().toIso8601String(),
        'idn': _n,
        'accounts': [
          for (final a in accounts)
            {'id': a.id, 'name': a.name, 'owner': a.owner, 'type': a.type.name, 'bal': a.bal, 'desc': a.desc, 'cur': a.cur, 'bank': a.bank, 'active': a.active, 'rec': a.reconciled}
        ],
        'txns': [
          for (final x in txns)
            {
              'id': x.id,
              'title': x.title,
              'date': x.date,
              'type': x.type.name,
              'amount': x.amount,
              'toAmount': x.toAmount,
              'account': x.account,
              'to': x.to,
              'category': x.category,
              'party': x.party,
              'member': x.member,
              'family': x.family,
              'recur': x.recur,
              'next': x.next,
              'auto': x.auto
            }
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
          'cc': cc,
          'base': base,
          'country': country,
          'countryChosen': countryChosen,
          'period': period,
          'rates': rates,
          'ratesDate': ratesDate,
          'fontScale': fontScale,
          'customPeriods': customPeriods,
          'uname': uname,
          'email': email,
          'phone': phone,
          'tz': tz,
          'model': model,
          'aiShare': aiShare,
          'aiShareFree': aiShareFree,
          'aiProvider': aiProvider,
          'oaiBase': oaiBase,
          'oaiModel': oaiModel,
          if (secrets) ...{'pinOn': pinOn, 'bioOn': bioOn, 'pin': pin, 'apiKey': apiKey, 'oaiKey': oaiKey},
        },
      };

  void loadMap(Map<String, dynamic> m) {
    List<dynamic> l(String k) => (m[k] as List?) ?? const [];
    final st = (m['settings'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    ar = st['ar'] ?? ar;
    dark = st['dark'] ?? dark;
    hide = st['hide'] ?? hide;
    cc = st['cc'] ?? cc;
    base = st['base'] ?? base;
    country = st['country'] ?? country;
    countryChosen = st['countryChosen'] ?? countryChosen;
    period = st['period'] ?? period;
    uname = st['uname'] ?? uname;
    email = st['email'] ?? email;
    phone = st['phone'] ?? phone;
    tz = st['tz'] ?? tz;
    model = st['model'] ?? model;
    aiShare = st['aiShare'] ?? aiShare;
    aiShareFree = st['aiShareFree'] ?? aiShareFree;
    aiProvider = st['aiProvider'] ?? aiProvider;
    oaiBase = st['oaiBase'] ?? oaiBase;
    oaiModel = st['oaiModel'] ?? oaiModel;
    ratesDate = st['ratesDate'] ?? ratesDate;
    final fs = _d(st['fontScale']);
    if (fs >= 0.7 && fs <= 2.0) fontScale = fs;
    final cp = st['customPeriods'];
    if (cp is List) customPeriods = [for (final k in cp) k.toString()];
    final rt = st['rates'];
    if (rt is Map) {
      rt.forEach((k, v) {
        final x = _d(v);
        if (x > 0) rates[k.toString()] = x;
      });
    }
    rates['USD'] = 1.0;
    if (st.containsKey('pin')) {
      pin = st['pin'] ?? '';
      pinOn = st['pinOn'] ?? false;
      bioOn = st['bioOn'] ?? false;
    }
    if (st.containsKey('apiKey')) apiKey = st['apiKey'] ?? '';
    if (st.containsKey('oaiKey')) oaiKey = st['oaiKey'] ?? '';

    accounts = l('accounts').map<Account>((e) {
      final a = Account(e['id'], e['name'], e['owner'] ?? '', AccType.values.byName(e['type']), _d(e['bal']), e['desc'] ?? '', cur: e['cur'] ?? cc, bank: e['bank'] ?? '');
      a.active = e['active'] ?? true;
      a.reconciled = e['rec'] ?? false;
      return a;
    }).toList();
    txns = l('txns').map<Txn>((e) {
      final x = Txn(e['id'], e['title'], e['date'], TType.values.byName(e['type']), _d(e['amount']), e['account'], e['category'],
          to: e['to'], toAmount: (e['toAmount'] as num?)?.toDouble(), party: e['party'] ?? '', member: e['member'] ?? 'me', family: e['family'] ?? false);
      x.recur = (e['recur'] ?? '').toString();
      x.next = (e['next'] ?? '').toString();
      x.auto = e['auto'] ?? false;
      return x;
    }).toList();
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
        .map<Member>((e) => Member(e['key'], e['label'] ?? '', e['badge'], e['roleAr'] ?? '', e['roleEn'] ?? '', _palette[_ci(e['color'])], _d(e['unsettled']), allowance: _d(e['allowance']), spent: _d(e['spent'])))
        .toList();
    shared = l('shared')
        .map<SharedExp>((e) => SharedExp(e['id'], e['title'], e['payer'], e['date'], e['cat'], _d(e['amount']),
            [for (final sh in (e['shares'] as List)) Share(sh['who'], _d(sh['amount']), sh['paid'] ?? false)]))
        .toList();
    receivable = _d(m['receivable']);
    audit = [for (final a in l('audit')) a.toString()];
    chat = l('chat').map<ChatMsg>((e) => ChatMsg(e['u'] ?? false, (e['t'] ?? '').toString())).toList();
    _n = (m['idn'] as num?)?.toInt() ?? _n;
    if (members.isEmpty) blankMembers();
  }

  /// Full JSON backup (never contains the PIN, biometric flag or API keys).
  String exportJson() => JsonEncoder.withIndent('  ').convert(toMap());

  /// Restores everything from a Mizan backup. Returns an error string or null.
  String? restore(String src) {
    try {
      final m = jsonDecode(src) as Map<String, dynamic>;
      if (m['app'] != 'mizan') return ar ? 'هذا ليس ملف نسخة من ميزان' : 'Not a Mizan backup';
      loadMap(m);
      log('استعادة نسخة احتياطية', 'restore backup');
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  String exportCsv() {
    final b = StringBuffer('date,title,type,amount,currency,account,category,party,member\n');
    for (final x in txns) {
      final a = acc(x.account);
      b.writeln([x.date, csvQ(x.title), x.type.name, x.amount, a?.cur ?? cc, csvQ(a?.name ?? ''), csvQ(x.category), csvQ(x.party), x.member].join(','));
    }
    return b.toString();
  }

  /// Imports transactions from CSV (own export or a bank statement with date/description/amount columns).
  ({int added, int skipped}) importCsv(String input) {
    final src = input.replaceAll('\uFEFF', '').replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = src.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final fallback = mainAccount;
    if (lines.length < 2 || fallback == null) return (added: 0, skipped: lines.length > 1 ? lines.length - 1 : 0);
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
    final iCur = col(['currency', 'العملة']);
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
      var amt = parseNum(cell(iAmt));
      if (date == null || amt == 0) {
        skipped++;
        continue;
      }
      final typeName = cell(iType).toLowerCase();
      final type = TType.values.where((t) => t.name == typeName).firstOrNull ?? (amt < 0 ? TType.expense : TType.income);
      if (type == TType.transfer) {
        skipped++;
        continue;
      }
      Account target = fallback;
      final accName = cell(iAcc).toLowerCase();
      for (final a in accounts) {
        if (accName.isNotEmpty && a.name.toLowerCase() == accName) target = a;
      }
      final csvCur = cell(iCur).toUpperCase();
      amt = amt.abs();
      if (curInfo(csvCur) != null && csvCur != target.cur) amt = convert(amt, csvCur, target.cur);
      final x = Txn(uid(), cell(iTitle).isEmpty ? (ar ? 'مستورد' : 'Imported') : cell(iTitle), ds(date), type, amt, target.id, cell(iCat).isEmpty ? 'Other' : cell(iCat), party: cell(iParty));
      _apply(x, 1);
      txns.add(x);
      added++;
    }
    log('استيراد CSV: $added', 'import csv: $added rows');
    notifyListeners();
    return (added: added, skipped: skipped);
  }

  // ── context for the AI advisor (no name, email, phone, PIN or key) ──
  String ledgerSummary() {
    double r(double v) => (v * 100).round() / 100;
    final b = StringBuffer();
    b.writeln('Date: ${ds(kToday)}. User country: ${countryObj.en}. Ledger currency: $cc. Exchange rates per 1 USD: ${rates.entries.where((e) => e.key == cc || e.key == 'USD' || accounts.any((a) => a.cur == e.key)).map((e) => '${e.key}=${e.value}').join(', ')}.');
    b.writeln('Net worth: ${r(liquid + phys - debtL)} $cc; liquid assets (banks, cash, wallets, investments): ${r(liquid)}; physical assets: ${r(phys)}; debts incl. cards: ${r(debtL)}.');
    b.writeln('Overall savings rate: $_rate%.');
    b.writeln('Accounts (balance in the account currency):');
    for (final a in accounts.where((a) => a.active)) {
      b.writeln('- ${a.name} [${a.type.name}] ${r(a.bal)} ${a.cur}');
    }
    final mStart = DateTime(kToday.year, kToday.month, 1);
    final mt = txns.where((x) {
      final d = DateTime.parse(x.date);
      return !d.isBefore(mStart) && !d.isAfter(kToday);
    }).toList();
    final inc = _sum(mt.where((x) => x.type == TType.income).map(tv));
    final exp = _sum(mt.where((x) => x.type == TType.expense).map(tv));
    b.writeln('This month ($cc): income ${r(inc)}, expenses ${r(exp)}.');
    final cat = <String, double>{};
    for (final x in mt.where((x) => x.type == TType.expense)) {
      cat[x.category] = (cat[x.category] ?? 0) + tv(x);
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
    b.writeln('Recent transactions (amount in the account currency):');
    for (final x in recent) {
      b.writeln('- ${x.date} ${x.title} [${x.type.name}] ${r(x.amount)} ${acc(x.account)?.cur ?? cc} ${x.category}');
    }
    return b.toString();
  }

  // ── offline fallback advisor (used when the online AI is unavailable) ──
  String get greeting {
    if (accounts.isEmpty || txns.isEmpty) {
      return ar
          ? 'أهلاً بك في مستشار ميزان المالي.\n\nأضف حساباتك ومعاملاتك أولاً لأقدّم لك نصائح مبنية على أرقامك الحقيقية، أو اسألني عن أساسيات التخطيط المالي والزكاة.'
          : 'Welcome to Mizan Financial Advisor.\n\nAdd your accounts and transactions first so my advice is based on your real numbers — or ask me about budgeting basics and zakat.';
    }
    return ar
        ? 'أهلاً بك في مستشار ميزان المالي. أنا مطلع على دفترك المحاسبي.\n\nصافي ثروتك الحالي هو **${fmt(netWorth)}**، ومعدل ادخارك **${pc(_rate)}**.\n\nكيف يمكنني مساعدتك اليوم؟'
        : 'Welcome to Mizan Financial Advisor. I can see your ledger.\n\nYour net worth is **${fmt(netWorth)}** and your savings rate is **${pc(_rate)}**.\n\nHow can I help today?';
  }

  int get _rate {
    final i = _sum(txns.where((x) => x.type == TType.income).map(tv));
    final e = _sum(txns.where((x) => x.type == TType.expense).map(tv));
    return i > 0 ? ((i - e) / i * 100).round() : 0;
  }

  String advise(String q) {
    final l = q.toLowerCase();
    bool has(List<String> k) => k.any(l.contains);
    final totalExp = _sum(txns.where((x) => x.type == TType.expense).map(tv));
    if (has(['زكاة', 'zakat'])) {
      var gold = 0.0;
      for (final a in assets) {
        if (a.kind == 'Gold Metals') gold += a.value;
      }
      final double pool = liquid + gold - creditDue;
      final double nisab = 85 * convert(350.0, 'SAR', cc); // rough 85 g gold at ~350 SAR/g; verify the current gold price
      final double z = pool >= nisab ? pool * 0.025 : 0.0;
      return ar
          ? 'الوعاء الزكوي التقريبي = النقد والحسابات والاستثمارات (${nat(liquid)}) + الذهب (${nat(gold)}) − المستحق على البطاقات (${nat(creditDue)}) = **${nat(pool)}**.\nالنصاب (85 غرام ذهب) ≈ ${nat(nisab)} (تقدير تقريبي، تحقق من سعر الذهب الحالي).\nالزكاة المستحقة (2.5%) ≈ **${nat(z)}**.\n\nهذا تقدير آلي؛ يُنصح بمراجعة عالم شرعي لحالتك.'
          : 'Zakatable pool ≈ cash & investments (${nat(liquid)}) + gold (${nat(gold)}) − card dues (${nat(creditDue)}) = **${nat(pool)}**.\nNisab (85 g gold) ≈ ${nat(nisab)} (rough; check today\'s gold price).\nZakat due (2.5%) ≈ **${nat(z)}**.\n\nThis is an automated estimate – please confirm with a scholar.';
    }
    if (has(['مطاعم', 'ترفيه', '30', 'restaurant', 'dining', 'save more'])) {
      final top = catBreakdown.isNotEmpty ? catBreakdown.first : null;
      final double topVal = top?.value ?? 0.0;
      final topName = top == null ? '-' : catName(top.key);
      return ar
          ? 'إجمالي مصروفاتك ${nat(totalExp)}. أكبر بند هذا الشهر: **$topName** (${nat(topVal)}).\nلرفع الادخار إلى 30%: خفّض المطاعم والترفيه بنسبة 25%، وثبّت ميزانية البقالة، وحوّل الفائض إلى صندوق الطوارئ عند نزول الراتب.'
          : 'Total spending is ${nat(totalExp)}; the top category this month is **$topName** (${nat(topVal)}).\nTo reach a 30% savings rate: cut dining/leisure by ~25%, cap groceries, and move the surplus to your emergency fund on payday.';
    }
    if (has(['خطة', 'قسط', 'طوارئ', 'تمويل', 'plan', 'debt', 'emergency', 'loan'])) {
      if (goals.isEmpty) {
        return ar ? 'لا توجد أهداف ادخار مسجلة بعد. أضف هدف صندوق طوارئ ثم اسألني عن خطة السداد.' : 'No savings goals yet. Add an emergency-fund goal and ask me again for a plan.';
      }
      final g = goals.firstWhere((g) => g.name.contains('Emergency') || g.name.contains('طوارئ'), orElse: () => goals.first);
      final double gap = g.target - g.saved;
      final double inst = debts.isEmpty ? 0.0 : debts.first.installment;
      final double perMonth = gap / monthsLeft(g.due);
      return ar
          ? 'خطة مقترحة:\n١) استمر في سداد الأقساط (${nat(inst)} شهرياً).\n٢) المتبقي لهدف «${g.name}» **${nat(gap)}** — بإيداع ${nat(perMonth)} شهرياً تصل للهدف في ${dg('${monthsLeft(g.due)}')} أشهر.\n٣) لا تضف التزامات جديدة قبل اكتمال الهدف.'
          : 'Suggested plan:\n1) Keep paying instalments (${nat(inst)} per month).\n2) "${g.name}" still needs **${nat(gap)}** — deposit ${nat(perMonth)}/month to finish in ${monthsLeft(g.due)} months.\n3) Avoid new commitments until the goal is complete.';
    }
    if (has(['فحص', 'ملاءة', 'صحة', 'health', 'check', 'review'])) {
      final double cover = totalExp > 0 ? avail / totalExp : 0.0;
      return ar
          ? 'فحص الملاءة المالية:\n• صافي الثروة: **${fmt(netWorth)}**\n• معدل الادخار: **${pc(_rate)}**\n• السيولة المتاحة تغطي ≈ **${dg(cover.toStringAsFixed(1))}** من إجمالي مصروفاتك المسجلة.\n• ديون ${money(debtL)} مقابل أصول ${fmt(assetsBase)}.'
          : 'Solvency check:\n• Net worth: **${fmt(netWorth)}**\n• Savings rate: **${pc(_rate)}**\n• Available liquidity covers ≈ **${cover.toStringAsFixed(1)}×** your recorded spending.\n• Debts ${money(debtL)} vs assets ${fmt(assetsBase)}.';
    }
    return ar
        ? 'بناءً على دفترك: صافي الثروة **${fmt(netWorth)}** ومعدل الادخار **${pc(_rate)}**. جرّب أن تسأل عن: الزكاة، خفض المصروفات، خطة سداد، أو فحص شامل للملاءة المالية.'
        : 'Based on your ledger: net worth **${fmt(netWorth)}**, savings rate **${pc(_rate)}**. Try asking about zakat, cutting expenses, a repayment plan, or a full solvency check.';
  }
}
