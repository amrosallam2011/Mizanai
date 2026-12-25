import 'package:flutter/material.dart';
import 'core.dart';
import 'widgets.dart';
import 'actions.dart';
import 'integrations.dart';

/// AI advisor + receipt scanner screen. Works with the free keyless provider, Gemini or any OpenAI-compatible service.
class AiPage extends StatefulWidget {
  const AiPage({super.key});
  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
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
      reply = await Ai.ask(s, s.chat);
    } on NoKey {
      reply = '${s.advise(q)}\n\n${t('(رد محلي — أدخل المفتاح من الإعدادات أو اختر المستشار المجاني)', '(Local reply — add the key in Settings or switch to the free advisor)')}';
    } catch (e) {
      reply = '${t('تعذّر الاتصال بالمستشار الذكي', 'Could not reach the AI advisor')}: $e\n\n${t('هذا رد محلي بديل:', 'Local fallback reply:')}\n${s.advise(q)}';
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
    final ready = Ai.ready(s);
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
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
              Tag(ready ? '${t('المستشار', 'Advisor')}: ${Ai.providerName(s)} ✓' : t('الوضع المحلي (أكمل الإعداد)', 'Local mode (finish setup)'), ready ? Pal.green : Pal.amber),
              TextButton(onPressed: () => s.go(13), child: Text(t('إعدادات الذكاء الاصطناعي', 'AI settings'), style: const TextStyle(color: Pal.green, fontWeight: bold))),
            ]),
            const SizedBox(height: 10),
            Tx(t('المستشار المالي وماسح الإيصالات', 'Financial advisor & receipt scanner'), size: 23, w: bold),
            const SizedBox(height: 8),
            Tx(t('استشارات مالية مبنية على دفترك الفعلي، وحساب الزكاة، وتحويل صورة الإيصال إلى قيد محاسبي.', 'Advice grounded in your real ledger, zakat estimates, and turning receipt photos into ledger entries.'), size: 13, muted: true),
            if (s.aiProvider == 'free') ...[
              const SizedBox(height: 10),
              Tx(
                  s.aiShareFree
                      ? t('⚠️ المستشار المجاني خدمة طرف ثالث (Pollinations.AI): ملخص دفترك يُرسل إليها لأنك فعّلت المشاركة.', '⚠️ The free advisor is a third-party service (Pollinations.AI): a summary of your ledger is sent to it because you enabled sharing.')
                      : t('المستشار المجاني يعمل عبر خدمة طرف ثالث (Pollinations.AI) بدون مفتاح. لا تُرسل أرقامك إلا إذا فعّلت المشاركة من الإعدادات — ولذلك تكون إجاباته عامة.', 'The free advisor runs through a third-party service (Pollinations.AI) with no key. Your numbers are only sent if you enable sharing in Settings — so answers are general by default.'),
                  size: 12,
                  color: s.aiShareFree ? Pal.amber : null,
                  muted: !s.aiShareFree),
            ],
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
