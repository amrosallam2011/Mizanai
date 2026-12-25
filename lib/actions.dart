import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';

Map<String, String> catOpts(AppState s) => {for (final c in kCats) c: s.catName(c)};

/// Currencies for pickers: the country's local currency first, then USD / EUR / GBP / SAR / AED, then the rest.
Map<String, String> curOpts(AppState s) => {for (final c in s.currencyOrder) c: s.curName(c)};

/// Repeat periods for income / expenses: none, daily, weekly, monthly, yearly + the user's own periods.
Map<String, String> recurOpts(AppState s) => {'': s.recurName(''), for (final k in s.periodKeys) k: s.recurName(k)};

/// The "+" next to the period menu: lets the user define any period (every N days / weeks / months / years).
Future<(String, String)?> _addPeriod(BuildContext ctx, AppState s) async {
  final t = ctx.t;
  final r = await askForm(
      ctx,
      t('إضافة فترة تكرار جديدة', 'Add a repeat period'),
      [
        F('n', t('كل كم؟ (رقم)', 'Every how many? (number)'), kind: 'num', init: '2'),
        F('u', t('الوحدة', 'Unit'), opts: {'day': t('يوم', 'Day(s)'), 'week': t('أسبوع', 'Week(s)'), 'month': t('شهر', 'Month(s)'), 'year': t('سنة', 'Year(s)')}, init: 'week'),
      ],
      ok: t('إضافة', 'Add'));
  if (r == null) return null;
  final n = parseNum(r['n']).round();
  if (n < 1 || n > 999) return null;
  final key = '${r['u']}:$n';
  if (!AppState.basePeriods.contains(key) && !s.customPeriods.contains(key)) {
    s.customPeriods.add(key);
    s.changed();
  }
  return (key, s.recurName(key));
}

/// Banks and mobile wallets of the selected country (plus generic options).
Map<String, String> bankOpts(AppState s, {String? keep}) {
  final c = s.countryObj;
  String nm(Bank b) => s.ar ? b.ar : b.en;
  final m = <String, String>{'': s.ar ? '— اختر البنك / المحفظة —' : '— choose bank / wallet —'};
  for (final b in c.banks) {
    m[b.key] = '🏦 ${nm(b)}';
  }
  for (final b in c.wallets) {
    m[b.key] = '📱 ${nm(b)}';
  }
  for (final b in kGenericBanks) {
    m[b.key] = nm(b);
  }
  if (keep != null && keep.isNotEmpty && !m.containsKey(keep)) {
    final b = findBank(keep);
    if (b != null) m[keep] = nm(b);
  }
  return m;
}

Map<String, String> accOpts(AppState s, {bool Function(Account)? only}) {
  final f = only ?? ((Account a) => a.active);
  return {for (final a in s.accounts.where(f)) a.id: '${a.name} (${a.cur})'};
}

bool _noAccounts(BuildContext c) {
  if (c.s.accounts.where((a) => a.active).isEmpty) {
    toast(c, c.t('أضف حساباً أولاً من تبويب «الحسابات المالية»', 'Add an account first (Accounts tab)'));
    return true;
  }
  return false;
}

Future<void> txnForm(BuildContext c, {Txn? edit, String type = 'expense'}) async {
  final s = c.s, t = c.t;
  if (_noAccounts(c)) return;
  final r = await askForm(c, edit == null ? t('إضافة معاملة', 'Add transaction') : t('تعديل معاملة', 'Edit transaction'), [
    F('title', t('الوصف', 'Description'), init: edit?.title ?? ''),
    F('type', t('النوع', 'Type'), opts: {'expense': t('مصروف', 'Expense'), 'income': t('دخل', 'Income'), 'transfer': t('تحويل', 'Transfer')}, init: edit?.type.name ?? type),
    F('amount', t('المبلغ (بعملة الحساب)', 'Amount (in the account currency)'), kind: 'num', init: edit == null ? '' : edit.amount.toString()),
    F('account', t('الحساب', 'Account'), opts: accOpts(s), init: edit?.account ?? ''),
    F('to', t('إلى حساب (للتحويل فقط)', 'To account (transfers only)'), opts: accOpts(s), init: edit?.to ?? ''),
    F('toAmount', t('المبلغ المستلم (للتحويل بين عملتين — اختياري)', 'Received amount (cross-currency transfer — optional)'), kind: 'num', init: edit?.toAmount?.toString() ?? ''),
    F('category', t('التصنيف', 'Category'), opts: catOpts(s), init: edit?.category ?? 'Other'),
    F('party', t('الجهة / المتجر (اختياري)', 'Payee / merchant (optional)'), init: edit?.party ?? ''),
    F('date', t('التاريخ', 'Date'), kind: 'date', init: edit?.date ?? ds(kToday)),
    F('recur', t('التكرار التلقائي — اختر فترة أو اضغط + لإضافة فترة خاصة', 'Automatic repeat — pick a period or tap + to add your own'),
        opts: recurOpts(s), init: edit?.recur ?? '', onAdd: (ctx) => _addPeriod(ctx, s)),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  final tt = TType.values.byName(r['type']!);
  if (amt <= 0 || r['title']!.isEmpty) {
    toast(c, t('أدخل الوصف ومبلغاً أكبر من صفر', 'Enter a description and an amount above zero'));
    return;
  }
  if (tt == TType.transfer && r['to'] == r['account']) {
    toast(c, t('اختر حسابين مختلفين للتحويل', 'Pick two different accounts for a transfer'));
    return;
  }
  final ta = parseNum(r['toAmount']);
  final rec = r['recur']!;
  final x = Txn(edit?.id ?? s.uid(), r['title']!, r['date']!, tt, amt, r['account']!, r['category']!,
      to: tt == TType.transfer ? r['to'] : null,
      toAmount: tt == TType.transfer && ta > 0 ? ta : null,
      party: r['party']!,
      member: edit?.member ?? 'me',
      family: edit?.family ?? false);
  x.auto = edit?.auto ?? false;
  x.recur = rec;
  if (rec.isEmpty) {
    x.next = '';
  } else if (edit != null && edit.recur == rec && edit.next.isNotEmpty && edit.date == r['date']) {
    x.next = edit.next;
  } else {
    x.next = ds(s.advance(DateTime.parse(r['date']!), rec));
  }
  if (edit != null) s.deleteTxn(edit);
  s.addTxn(x);
  if (rec.isNotEmpty) {
    // A repeating entry dated in the past also posts the occurrences that already happened.
    final n = s.processRecurring();
    if (n > 0 && c.mounted) toast(c, t('تم تسجيل ${s.dg('$n')} معاملة متكررة إضافية', '${s.dg('$n')} more repeating entries were posted'));
  }
}

Future<void> accountForm(BuildContext c, {Account? edit}) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, edit == null ? t('حساب جديد', 'New account') : t('تعديل الحساب', 'Edit account'), [
    F('bank', '${t('البنك / المحفظة', 'Bank / wallet')} — ${s.countryName(s.countryObj)}', opts: bankOpts(s, keep: edit?.bank), init: edit?.bank ?? ''),
    F('name', t('اسم الحساب (اختياري — يُستخدم اسم البنك إن تركته فارغاً)', 'Account name (optional — the bank name is used if empty)'), init: edit?.name ?? ''),
    F('type', t('نوع الحساب', 'Account type'), opts: {for (final e in AccType.values) e.name: s.typeName(e)}, init: edit?.type.name ?? 'checking'),
    if (edit == null) F('cur', t('عملة الحساب', 'Account currency'), opts: curOpts(s), init: s.localCur),
    if (edit == null) F('bal', t('الرصيد الحالي (الافتتاحي)', 'Current balance (opening)'), kind: 'num', init: '0'),
    F('owner', t('المالك', 'Owner'), init: edit?.owner ?? s.uname),
    F('desc', t('ملاحظات', 'Notes'), init: edit?.desc ?? ''),
  ]);
  if (r == null) return;
  final type = AccType.values.byName(r['type']!);
  final bank = r['bank']!;
  var name = r['name']!;
  if (name.isEmpty) name = bank.isNotEmpty ? s.bankName(bank) : s.typeName(type);
  if (edit != null) {
    edit
      ..name = name
      ..bank = bank
      ..owner = r['owner']!
      ..desc = r['desc']!
      ..type = type;
  } else {
    s.accounts.add(Account(s.uid(), name, r['owner']!, type, parseNum(r['bal']), r['desc']!, cur: r['cur']!, bank: bank));
    s.log('إضافة حساب $name', 'account added: $name');
  }
  s.changed();
}

Future<void> transferForm(BuildContext c, {Account? from}) async {
  final s = c.s, t = c.t;
  if (_noAccounts(c)) return;
  final r = await askForm(c, t('تحويل بين حساباتي', 'Transfer between my accounts'), [
    F('from', t('من حساب', 'From'), opts: accOpts(s), init: from?.id ?? ''),
    F('to', t('إلى حساب', 'To'), opts: accOpts(s)),
    F('amount', t('المبلغ (بعملة حساب المصدر)', 'Amount (in the source account currency)'), kind: 'num'),
    F('toAmount', t('المبلغ المستلم (إن اختلفت العملة — اختياري)', 'Received amount (if currencies differ — optional)'), kind: 'num'),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  if (amt <= 0 || r['from'] == r['to']) {
    toast(c, t('أدخل مبلغاً واختر حسابين مختلفين', 'Enter an amount and pick two different accounts'));
    return;
  }
  final ta = parseNum(r['toAmount']);
  s.addTxn(Txn(s.uid(), t('تحويل داخلي', 'Internal transfer'), ds(kToday), TType.transfer, amt, r['from']!, 'Internal Transfer', to: r['to'], toAmount: ta > 0 ? ta : null));
}

bool _isCash(Account a) => a.active && a.type == AccType.cash;

Future<void> cashWithdrawForm(BuildContext c) async {
  final s = c.s, t = c.t;
  final wallets = accOpts(s, only: _isCash);
  final banks = accOpts(s, only: (a) => a.active && a.type != AccType.cash && a.type != AccType.credit);
  if (wallets.isEmpty || banks.isEmpty) {
    toast(c, t('أضف حساباً بنكياً ومحفظة نقدية (كاش) أولاً', 'Add a bank account and a cash wallet first'));
    return;
  }
  final r = await askForm(c, t('تسجيل سحب كاش', 'Record cash withdrawal'), [
    F('title', t('الوصف', 'Description'), init: t('سحب نقدي', 'Cash withdrawal')),
    F('from', t('من حساب بنكي', 'From bank account'), opts: banks),
    F('to', t('إلى المحفظة النقدية', 'To cash wallet'), opts: wallets),
    F('amount', t('المبلغ (بعملة الحساب البنكي)', 'Amount (in the bank account currency)'), kind: 'num'),
    F('toAmount', t('المبلغ المستلم (إن اختلفت العملة — اختياري)', 'Received amount (if currencies differ — optional)'), kind: 'num'),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  if (amt <= 0) return;
  final ta = parseNum(r['toAmount']);
  s.addTxn(Txn(s.uid(), r['title']!.isEmpty ? t('سحب نقدي', 'Cash withdrawal') : r['title']!, ds(kToday), TType.transfer, amt, r['from']!, 'Cash Withdrawal (ATM)', to: r['to'], toAmount: ta > 0 ? ta : null));
}

Future<void> cashSpendForm(BuildContext c) async {
  final s = c.s, t = c.t;
  final wallets = accOpts(s, only: _isCash);
  if (wallets.isEmpty) {
    toast(c, t('أضف محفظة نقدية أولاً', 'Add a cash wallet first'));
    return;
  }
  final r = await askForm(c, t('صرف نقدي', 'Cash spending'), [
    F('title', t('الوصف', 'Description')),
    F('amount', t('المبلغ', 'Amount'), kind: 'num'),
    F('category', t('التصنيف', 'Category'), opts: catOpts(s), init: 'Food & Groceries'),
    F('wallet', t('المحفظة', 'Wallet'), opts: wallets),
    F('date', t('التاريخ', 'Date'), kind: 'date', init: ds(kToday)),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  if (amt <= 0 || r['title']!.isEmpty) return;
  s.addTxn(Txn(s.uid(), r['title']!, r['date']!, TType.expense, amt, r['wallet']!, r['category']!));
}

Future<void> cashWalletForm(BuildContext c) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, t('إضافة محفظة نقدية جديدة', 'Add new cash wallet'), [
    F('name', t('اسم المحفظة', 'Wallet name'), init: t('محفظة نقدية', 'Cash wallet')),
    F('cur', t('العملة', 'Currency'), opts: curOpts(s), init: s.localCur),
    F('bal', t('المبلغ الحالي', 'Current amount'), kind: 'num', init: '0'),
  ]);
  if (r == null || r['name']!.isEmpty) return;
  s.accounts.add(Account(s.uid(), r['name']!, s.uname, AccType.cash, parseNum(r['bal']), '', cur: r['cur']!, bank: 'cash'));
  s.changed();
}

Future<void> reconcileForm(BuildContext c, Account a) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, '${t('جرد ومطابقة', 'Count & reconcile')} – ${a.name}', [
    F('v', '${t('المبلغ الفعلي الموجود', 'Actual amount')} (${a.cur})', kind: 'num', init: a.bal.toString()),
  ]);
  if (r == null) return;
  s.reconcile(a, parseNum(r['v']));
}

Future<void> payBillForm(BuildContext c, Bill b) async {
  final s = c.s, t = c.t;
  if (_noAccounts(c)) return;
  final main = s.mainAccount!;
  final r = await askForm(c, '${t('تسجيل سداد', 'Record payment')} – ${b.name}', [
    F('account', t('الدفع من حساب', 'Pay from account'), opts: accOpts(s), init: main.id),
    F('amount', t('المبلغ المدفوع (بعملة الحساب)', 'Amount paid (in the account currency)'), kind: 'num', init: s.convert(b.amount, s.cc, main.cur).toStringAsFixed(2)),
  ]);
  if (r == null || parseNum(r['amount']) <= 0) return;
  final a = s.acc(r['account']);
  if (a == null) return;
  s.payBill(b, a, parseNum(r['amount']));
}

Future<void> payDebtForm(BuildContext c, Debt d) async {
  final s = c.s, t = c.t;
  if (_noAccounts(c)) return;
  final main = s.mainAccount!;
  final r = await askForm(c, '${t('سداد قسط', 'Instalment payment')} – ${d.name}', [
    F('account', t('الدفع من حساب', 'Pay from account'), opts: accOpts(s), init: main.id),
    F('amount', t('المبلغ المدفوع (بعملة الحساب)', 'Amount paid (in the account currency)'), kind: 'num', init: s.convert(d.installment, s.cc, main.cur).toStringAsFixed(2)),
  ]);
  if (r == null || parseNum(r['amount']) <= 0) return;
  final a = s.acc(r['account']);
  if (a == null) return;
  s.payInstallment(d, a, parseNum(r['amount']));
}
