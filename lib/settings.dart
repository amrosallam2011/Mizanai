import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';
import 'integrations.dart';

/// Country picker (searchable). Shows the country's banks, wallets and local currency everywhere in the app.
void showCountrySheet(BuildContext c) {
  final s = c.s, p = c.p, t = c.t;
  var q = '';
  showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
            final l = q.toLowerCase();
            final list = kCountries.where((x) => l.isEmpty || x.ar.contains(q) || x.en.toLowerCase().contains(l) || x.cur.toLowerCase().contains(l)).toList();
            return SafeArea(
                child: Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
                    child: SizedBox(
                        height: MediaQuery.of(ctx).size.height * .82,
                        child: Column(children: [
                          const SizedBox(height: 10),
                          Container(width: 48, height: 5, decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(3))),
                          Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
                              child: Row(children: [
                                Expanded(child: Tx(t('اختر دولتك', 'Choose your country'), size: 20, w: bold)),
                                IconBtn(Icons.close, () => Navigator.pop(ctx), size: 26),
                              ])),
                          Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Tx(t('ستظهر لك بنوك ومحافظ هذه الدولة وعملتها المحلية، مع العملات الدولية (دولار، يورو، ريال سعودي...) دائماً.', 'You will see this country\'s banks, wallets and local currency, plus the international currencies (USD, EUR, SAR...) always.'), size: 12.5, muted: true)),
                          Padding(
                              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                              child: TextField(onChanged: (v) => set(() => q = v), decoration: InputDecoration(hintText: t('بحث عن دولة أو عملة...', 'Search a country or currency...'), prefixIcon: const Icon(Icons.search)))),
                          Expanded(
                              child: ListView(children: [
                            for (final x in list)
                              ListTile(
                                  leading: Text(x.flag, style: const TextStyle(fontSize: 28)),
                                  title: Tx(s.countryName(x), w: semi),
                                  subtitle: Tx(s.curName(x.cur), size: 12, muted: true),
                                  trailing: s.country == x.code ? const Icon(Icons.check_circle, color: Pal.green) : null,
                                  onTap: () {
                                    final switched = s.setCountry(x.code);
                                    Navigator.pop(ctx);
                                    toast(
                                        c,
                                        switched
                                            ? t('تم ضبط عملة الدفتر على ${s.curName(x.cur)}', 'Ledger currency set to ${s.curName(x.cur)}')
                                            : t('تم تغيير الدولة. عملة دفترك الحالية (${s.curName(s.cc)}) لم تتغير — يمكنك تغييرها من الإعدادات', 'Country changed. Your ledger currency (${s.curName(s.cc)}) stays the same — change it in Settings'));
                                  }),
                          ])),
                        ]))));
          }));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final name = TextEditingController(text: context.s.uname);
  late final mail = TextEditingController(text: context.s.email);
  late final phone = TextEditingController(text: context.s.phone);
  late final keyC = TextEditingController(text: context.s.apiKey);
  late final modelC = TextEditingController(text: context.s.model);
  late final oaiKeyC = TextEditingController(text: context.s.oaiKey);
  late final oaiBaseC = TextEditingController(text: context.s.oaiBase);
  late final oaiModelC = TextEditingController(text: context.s.oaiModel);
  late double fs = context.s.fontScale;
  final rc = <String, TextEditingController>{};
  bool showKey = false, testing = false, showAllCur = false, updating = false;

  String _rateText(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
  TextEditingController _ctl(AppState s, String code) => rc.putIfAbsent(code, () => TextEditingController(text: _rateText(s.rate(code))));

  List<String> _relevant(AppState s) {
    if (showAllCur) return [for (final c in kCurList) if (c.code != 'USD') c.code];
    final set = <String>{s.localCur, s.cc, s.base, 'EUR', 'SAR', 'GBP', 'AED'};
    for (final a in s.accounts) {
      set.add(a.cur);
    }
    set.remove('USD');
    return [for (final c in kCurList) if (set.contains(c.code)) c.code];
  }

  Future<void> _updateRates(AppState s) async {
    final t = context.t;
    setState(() => updating = true);
    String msg;
    try {
      final n = await Rates.refresh(s);
      for (final e in rc.entries) {
        e.value.text = _rateText(s.rate(e.key));
      }
      msg = '${t('تم تحديث أسعار', 'Updated rates for')} ${s.dg('$n')} ${t('عملة', 'currencies')}';
    } catch (e) {
      msg = '${t('تعذّر التحديث', 'Update failed')}: $e';
    }
    if (!mounted) return;
    setState(() => updating = false);
    toast(context, msg);
  }

  void _saveRates(AppState s) {
    final t = context.t;
    var bad = false;
    for (final e in rc.entries) {
      final v = parseNum(e.value.text);
      if (v <= 0) {
        bad = true;
        continue;
      }
      s.rates[e.key] = v;
    }
    s.rates['USD'] = 1.0;
    s.ratesDate = ds(kToday);
    s.changed();
    toast(context, bad ? t('تم حفظ الأسعار الصحيحة فقط', 'Saved the valid rates only') : t('تم حفظ أسعار الصرف', 'Exchange rates saved'));
  }

  void _saveAi(AppState s) {
    s.apiKey = keyC.text.trim();
    s.model = modelC.text.trim().isEmpty ? 'gemini-2.5-flash' : modelC.text.trim();
    s.oaiKey = oaiKeyC.text.trim();
    s.oaiBase = oaiBaseC.text.trim().isEmpty ? 'https://api.openai.com/v1' : oaiBaseC.text.trim();
    s.oaiModel = oaiModelC.text.trim().isEmpty ? 'gpt-4o-mini' : oaiModelC.text.trim();
    s.changed();
  }

  Future<void> _test(AppState s) async {
    final t = context.t;
    _saveAi(s);
    setState(() => testing = true);
    String msg;
    try {
      final r = await Ai.ask(s, [ChatMsg(true, 'Reply with the single word: OK')]);
      msg = '✓ ${t('الاتصال ناجح', 'Connection OK')}: ${r.length > 40 ? r.substring(0, 40) : r}';
    } on NoKey {
      msg = t('أدخل المفتاح أولاً', 'Enter the key first');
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
    Widget head(IconData i, String title) => Row(children: [Icon(i, color: Pal.green), const SizedBox(width: 10), Expanded(child: Tx(title, size: 17, w: bold))]);
    final rel = _relevant(s);
    final co = s.countryObj;
    final prov = s.aiProvider;
    final previewText = t('معاينة: هذا هو حجم النص في كل أنحاء التطبيق. ١٢٣٤٥ ٠', 'Preview: this is the text size across the whole app. 12345 0');
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      PageHead(t('الإعدادات', 'Settings'), sub: t('الملف الشخصي، حجم الخط، الدولة والعملات، أسعار الصرف، الأمان، الذكاء الاصطناعي والبيانات', 'Profile, font size, country & currencies, exchange rates, security, AI and data')),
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
        head(Icons.text_fields, t('حجم الخط في التطبيق', 'Font size')),
        const Divider(height: 26),
        Row(children: [
          const Tx('A', size: 13, muted: true),
          Expanded(
              child: Slider(
                  value: fs,
                  min: 0.8,
                  max: 1.6,
                  divisions: 8,
                  label: s.pc(fs * 100),
                  onChanged: (v) => setState(() => fs = v),
                  onChangeEnd: (v) {
                    s.fontScale = v;
                    s.changed();
                  })),
          const Tx('A', size: 26, w: bold),
        ]),
        Row(children: [
          Expanded(child: Tx('${t('الحجم الحالي:', 'Current size:')} ${s.pc(fs * 100)}', size: 12.5, muted: true)),
          TextButton(
              onPressed: () {
                setState(() => fs = 1.0);
                s.fontScale = 1.0;
                s.changed();
              },
              child: Text(t('إعادة الضبط', 'Reset'), style: const TextStyle(color: Pal.green, fontWeight: bold))),
        ]),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14)),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(fs)),
            child: Tx(previewText, size: 14),
          ),
        ),
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.public, t('الدولة والعملات', 'Country & currencies')),
        const Divider(height: 26),
        Row(children: [
          Text(co.flag, style: const TextStyle(fontSize: 34)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(s.countryName(co), w: bold, size: 16), Tx('${t('العملة المحلية:', 'Local currency:')} ${s.curName(co.cur)}', size: 12, muted: true)])),
          Btn(t('تغيير', 'Change'), soft: true, onTap: () => showCountrySheet(context)),
        ]),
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
      ])),
      Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head(Icons.currency_exchange, t('أسعار الصرف', 'Exchange rates')),
        const SizedBox(height: 6),
        Tx(t('كم وحدة من كل عملة لكل 1 دولار أمريكي. القيم الافتراضية تقريبية — حدّثها من الإنترنت أو عدّلها يدوياً.', 'Units of each currency per 1 US dollar. The defaults are rough — update them online or edit them by hand.'), size: 12, muted: true),
        const Divider(height: 24),
        for (final code in rel)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Expanded(child: Tx(s.curName(code), size: 13, w: semi)),
                SizedBox(width: 130, child: TextField(controller: _ctl(s, code), keyboardType: const TextInputType.numberWithOptions(decimal: true), textDirection: TextDirection.ltr, textAlign: TextAlign.center)),
              ])),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: showAllCur,
            title: Tx(t('إظهار كل العملات', 'Show all currencies'), size: 13, w: semi),
            onChanged: (v) => setState(() => showAllCur = v)),
        Tx(
            s.ratesDate.isEmpty ? t('لم تُحدّث الأسعار بعد (القيم تقريبية)', 'Rates not updated yet (rough defaults)') : '${t('آخر تحديث:', 'Last updated:')} ${s.dg(s.ratesDate)}',
            size: 12,
            color: s.ratesDate.isEmpty ? Pal.amber : Pal.green),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          Btn(t('حفظ الأسعار', 'Save rates'), onTap: () => _saveRates(s)),
          Btn(updating ? t('جارٍ التحديث...', 'Updating...') : t('تحديث من الإنترنت', 'Update online'), icon: Icons.cloud_download_outlined, soft: true, onTap: updating ? null : () => _updateRates(s)),
        ]),
        const SizedBox(height: 10),
        Tx(t('التحديث الأونلاين لا يلمس الريال اليمني والليرة السورية لأن أسعارهما تختلف باختلاف المنطقة — أدخلهما يدوياً. المصدر: open.er-api.com (ExchangeRate-API).', 'Online update never touches the Yemeni rial or the Syrian pound because their rates differ by region — enter those by hand. Source: open.er-api.com (ExchangeRate-API).'), size: 11.5, muted: true),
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
        head(Icons.auto_awesome, t('المستشار الذكي', 'AI advisor')),
        const Divider(height: 26),
        lbl(t('مزوّد الذكاء الاصطناعي', 'AI provider')),
        Pick(
            value: prov,
            opts: {
              'free': t('مجاني — بدون مفتاح (Pollinations.AI)', 'Free — no key (Pollinations.AI)'),
              'gemini': t('Google Gemini (مفتاحك)', 'Google Gemini (your key)'),
              'openai': t('OpenAI أو متوافق (مفتاحك)', 'OpenAI or compatible (your key)'),
            },
            onChanged: (v) {
              s.aiProvider = v;
              s.changed();
            }),
        const SizedBox(height: 8),
        if (prov == 'free') ...[
          Tx(t('لا يحتاج مفتاحاً ولا حساباً. هذه خدمة طرف ثالث مجانية قد تكون بطيئة أو تحدّ عدد الطلبات أو تتوقف أحياناً — وعندها يعمل المستشار المحلي كبديل.', 'No key or account needed. This is a free third-party service that can be slow, rate-limited or occasionally down — the built-in local advisor is used as a fallback.'), size: 12, muted: true),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: s.aiShareFree,
              title: Tx(t('مشاركة ملخص دفتري مع هذه الخدمة (طرف ثالث)', 'Share a ledger summary with this service (third party)'), w: bold, size: 13),
              subtitle: Tx(t('مطفأة افتراضياً: الإجابات تكون عامة. عند التفعيل تُرسل أرصدة ومعاملات حديثة (بدون اسمك أو بريدك أو هاتفك).', 'Off by default: answers are general. When on, balances and recent transactions are sent (never your name, email or phone).'), size: 12, muted: true),
              onChanged: (v) {
                s.aiShareFree = v;
                s.changed();
              }),
        ],
        if (prov == 'gemini') ...[
          lbl(t('مفتاح Gemini API', 'Gemini API key')),
          TextField(
              controller: keyC,
              obscureText: !showKey,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(hintText: 'AIza...', suffixIcon: IconButton(icon: Icon(showKey ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => showKey = !showKey)))),
          const SizedBox(height: 6),
          Tx(t('مفتاح مجاني من aistudio.google.com/apikey. يُحفظ على جهازك فقط ولا يدخل في النسخ الاحتياطية.', 'A free key from aistudio.google.com/apikey. Stored only on this device and not included in backups.'), size: 12, muted: true),
          lbl(t('اسم النموذج', 'Model name')),
          TextField(controller: modelC, textDirection: TextDirection.ltr),
        ],
        if (prov == 'openai') ...[
          lbl(t('عنوان الخدمة (Base URL)', 'Service address (Base URL)')),
          TextField(controller: oaiBaseC, textDirection: TextDirection.ltr),
          const SizedBox(height: 6),
          Tx(t('OpenAI: https://api.openai.com/v1 — أو أي خدمة متوافقة مثل Groq أو OpenRouter أو خادم محلي.', 'OpenAI: https://api.openai.com/v1 — or any compatible service such as Groq, OpenRouter or a local server.'), size: 12, muted: true),
          lbl(t('مفتاح API', 'API key')),
          TextField(
              controller: oaiKeyC,
              obscureText: !showKey,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(hintText: 'sk-...', suffixIcon: IconButton(icon: Icon(showKey ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => showKey = !showKey)))),
          lbl(t('اسم النموذج', 'Model name')),
          TextField(controller: oaiModelC, textDirection: TextDirection.ltr),
        ],
        if (prov != 'free')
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
            _saveAi(s);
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
