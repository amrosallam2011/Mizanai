import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';

const cats = [
  'Salary', 'Freelancing', 'Investments & Dividends', 'Food & Groceries', 'Restaurants & Cafes', 'Internet & Telephone', 'Fuel & Petrol',
  'Housing & Rent', 'Entertainment & Outings', 'Subscriptions & Memberships', 'Insurance', 'Health', 'Education', 'Shopping',
  'Debts & Installments', 'Internal Transfer', 'Cash Withdrawal (ATM)', 'Other'
];
Map<String, String> get catOpts => {for (final c in cats) c: c};
Map<String, String> accOpts(AppState s, {bool Function(Account)? only}) {
  final f = only ?? ((Account a) => a.active);
  return {for (final a in s.accounts.where(f)) a.id: a.name};
}

Future<void> txnForm(BuildContext c, {Txn? edit, String type = 'expense'}) async {
  final s = c.s, t = c.t;
  if (s.accounts.where((a) => a.active).isEmpty) return;
  final r = await askForm(c, edit == null ? t('إضافة معاملة', 'Add transaction') : t('تعديل معاملة', 'Edit transaction'), [
    F('title', t('الوصف', 'Description'), init: edit?.title ?? ''),
    F('type', t('النوع', 'Type'), opts: {'expense': t('مصروف', 'Expense'), 'income': t('دخل', 'Income'), 'transfer': t('تحويل', 'Transfer')}, init: edit?.type.name ?? type),
    F('amount', t('المبلغ (ر.س)', 'Amount (SAR)'), kind: 'num', init: edit == null ? '' : edit.amount.toString()),
    F('account', t('الحساب', 'Account'), opts: accOpts(s), init: edit?.account ?? ''),
    F('to', t('إلى حساب (للتحويل فقط)', 'To account (transfers only)'), opts: accOpts(s), init: edit?.to ?? ''),
    F('category', t('التصنيف', 'Category'), opts: catOpts, init: edit?.category ?? 'Other'),
    F('date', t('التاريخ (yyyy-MM-dd)', 'Date (yyyy-MM-dd)'), init: edit?.date ?? ds(kToday)),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  final tt = TType.values.byName(r['type']!);
  if (amt <= 0 || r['title']!.isEmpty || DateTime.tryParse(r['date']!) == null) return;
  if (tt == TType.transfer && r['to'] == r['account']) return;
  final x = Txn(edit?.id ?? s.uid(), r['title']!, r['date']!, tt, amt, r['account']!, r['category']!,
      to: tt == TType.transfer ? r['to'] : null, party: edit?.party ?? '', member: edit?.member ?? 'Amro', family: edit?.family ?? false);
  if (edit != null) s.deleteTxn(edit);
  s.addTxn(x);
}

Future<void> accountForm(BuildContext c, {Account? edit}) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, edit == null ? t('حساب جديد', 'New account') : t('تعديل الحساب', 'Edit account'), [
    F('name', t('اسم الحساب', 'Account name'), init: edit?.name ?? ''),
    F('type', t('النوع', 'Type'), opts: {for (final e in AccType.values) e.name: s.typeName(e)}, init: edit?.type.name ?? 'checking'),
    if (edit == null) F('bal', t('الرصيد الافتتاحي (ر.س)', 'Opening balance (SAR)'), kind: 'num', init: '0'),
    F('owner', t('المالك', 'Owner'), init: edit?.owner ?? 'Amro'),
    F('desc', t('وصف', 'Description'), init: edit?.desc ?? ''),
  ]);
  if (r == null || r['name']!.isEmpty) return;
  final type = AccType.values.byName(r['type']!);
  if (edit != null) {
    edit
      ..name = r['name']!
      ..owner = r['owner']!
      ..desc = r['desc']!
      ..type = type;
  } else {
    s.accounts.add(Account(s.uid(), r['name']!, r['owner']!, type, parseNum(r['bal']), r['desc']!));
  }
  s.changed();
}

Future<void> transferForm(BuildContext c, {Account? from}) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, t('إجراء تحويل داخلي', 'Internal transfer'), [
    F('from', t('من حساب', 'From'), opts: accOpts(s), init: from?.id ?? ''),
    F('to', t('إلى حساب', 'To'), opts: accOpts(s)),
    F('amount', t('المبلغ (ر.س)', 'Amount (SAR)'), kind: 'num'),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  if (amt <= 0 || r['from'] == r['to']) return;
  s.addTxn(Txn(s.uid(), t('تحويل داخلي', 'Internal transfer'), ds(kToday), TType.transfer, amt, r['from']!, 'Internal Transfer', to: r['to']));
}

bool _isCash(Account a) => a.active && a.type == AccType.cash;

Future<void> cashWithdrawForm(BuildContext c) async {
  final s = c.s, t = c.t;
  final wallets = accOpts(s, only: _isCash);
  if (wallets.isEmpty) {
    toast(c, t('أضف محفظة نقدية أولاً', 'Add a cash wallet first'));
    return;
  }
  final r = await askForm(c, t('تسجيل سحب كاش', 'Record cash withdrawal'), [
    F('title', t('الوصف', 'Description'), init: 'ATM Withdrawal'),
    F('from', t('من حساب بنكي', 'From bank account'), opts: accOpts(s, only: (a) => a.active && a.type != AccType.cash && a.type != AccType.credit)),
    F('to', t('إلى المحفظة النقدية', 'To cash wallet'), opts: wallets),
    F('amount', t('المبلغ (ر.س)', 'Amount (SAR)'), kind: 'num'),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  if (amt <= 0) return;
  s.addTxn(Txn(s.uid(), r['title']!.isEmpty ? 'ATM Withdrawal' : r['title']!, ds(kToday), TType.transfer, amt, r['from']!, 'Cash Withdrawal (ATM)', to: r['to']));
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
    F('amount', t('المبلغ (ر.س)', 'Amount (SAR)'), kind: 'num'),
    F('category', t('التصنيف', 'Category'), opts: catOpts, init: 'Food & Groceries'),
    F('wallet', t('المحفظة', 'Wallet'), opts: wallets),
  ]);
  if (r == null) return;
  final amt = parseNum(r['amount']);
  if (amt <= 0 || r['title']!.isEmpty) return;
  s.addTxn(Txn(s.uid(), r['title']!, ds(kToday), TType.expense, amt, r['wallet']!, r['category']!));
}

Future<void> cashWalletForm(BuildContext c) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, t('إضافة محفظة نقدية جديدة', 'Add new cash wallet'), [
    F('name', t('اسم المحفظة', 'Wallet name')),
    F('bal', t('الرصيد الحالي (ر.س)', 'Current balance (SAR)'), kind: 'num', init: '0'),
  ]);
  if (r == null || r['name']!.isEmpty) return;
  s.accounts.add(Account(s.uid(), r['name']!, 'Amro', AccType.cash, parseNum(r['bal']), 'Physical cash wallet'));
  s.changed();
}

Future<void> reconcileForm(BuildContext c, Account a) async {
  final s = c.s, t = c.t;
  final r = await askForm(c, '${t('جرد ومطابقة', 'Count & reconcile')} – ${a.name}', [
    F('v', t('المبلغ الفعلي الموجود (ر.س)', 'Actual counted amount (SAR)'), kind: 'num', init: a.bal.toString()),
  ]);
  if (r == null) return;
  s.reconcile(a, parseNum(r['v']));
}
