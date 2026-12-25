import 'package:flutter/material.dart';
import 'core.dart';

const bold = FontWeight.w800, semi = FontWeight.w700, reg = FontWeight.w500;

class Tx extends StatelessWidget {
  final String t;
  final double size;
  final FontWeight w;
  final Color? color;
  final bool muted, mono;
  final TextAlign? align;
  final int? lines;
  const Tx(this.t, {super.key, this.size = 14, this.w = reg, this.color, this.muted = false, this.mono = false, this.align, this.lines});
  @override
  Widget build(BuildContext c) => Text(t,
      textAlign: align,
      maxLines: lines,
      overflow: lines == null ? null : TextOverflow.ellipsis,
      style: TextStyle(fontSize: size, fontWeight: w, height: 1.45, color: color ?? (muted ? c.p.muted : c.p.text), fontFamily: mono ? 'monospace' : null));
}

Widget boldText(BuildContext c, String s, {double size = 14}) {
  final parts = s.split('**');
  return RichText(
      textScaler: MediaQuery.textScalerOf(c),
      text: TextSpan(children: [
        for (var i = 0; i < parts.length; i++)
          TextSpan(text: parts[i], style: TextStyle(fontWeight: i.isOdd ? bold : reg, color: i.isOdd ? Pal.green : c.p.text, fontSize: size, height: 1.7))
      ]));
}

class Card2 extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry pad;
  final Color? bg, bd;
  final Gradient? grad;
  const Card2({super.key, required this.child, this.pad = const EdgeInsets.all(18), this.bg, this.bd, this.grad});
  @override
  Widget build(BuildContext c) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: pad,
      decoration: BoxDecoration(color: grad == null ? (bg ?? c.p.card) : null, gradient: grad, borderRadius: BorderRadius.circular(22), border: Border.all(color: bd ?? c.p.border)),
      child: child);
}

class IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBox(this.icon, this.color, {super.key, this.size = 44});
  @override
  Widget build(BuildContext c) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: tint(color), borderRadius: BorderRadius.circular(size * .3)),
      child: Icon(icon, color: color, size: size * .5));
}

class Tag extends StatelessWidget {
  final String t;
  final Color color;
  const Tag(this.t, this.color, {super.key});
  @override
  Widget build(BuildContext c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: tint(color), borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: TextStyle(color: color, fontSize: 11, fontWeight: bold)));
}

class Btn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final bool soft, full;
  const Btn(this.label, {super.key, this.icon, this.onTap, this.color = Pal.green, this.soft = false, this.full = false});
  @override
  Widget build(BuildContext c) {
    final fg = soft ? color : Colors.white;
    final r = BorderRadius.circular(16);
    return Material(
        color: soft ? tint(color) : color,
        borderRadius: r,
        child: InkWell(
            borderRadius: r,
            onTap: onTap,
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                child: Row(mainAxisSize: full ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
                  Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: fg, fontWeight: bold, fontSize: 14))),
                ]))));
  }
}

class IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final double size;
  const IconBtn(this.icon, this.onTap, {super.key, this.color, this.size = 20});
  @override
  Widget build(BuildContext c) => InkResponse(
      onTap: onTap,
      radius: 22,
      child: Padding(padding: const EdgeInsets.all(7), child: Icon(icon, size: size, color: color ?? c.p.muted)));
}

class PageHead extends StatelessWidget {
  final String title;
  final String? sub, chip;
  final IconData? icon;
  final Color color;
  final List<Widget> actions;
  final bool hero;
  const PageHead(this.title, {super.key, this.sub, this.chip, this.icon, this.color = Pal.green, this.actions = const [], this.hero = false});
  @override
  Widget build(BuildContext c) => Card2(
      grad: hero ? LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: c.p.d ? [const Color(0xFF042A1F), c.p.card] : [const Color(0xFFD9F5E8), Colors.white]) : null,
      pad: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (chip != null) ...[Tag(chip!, Pal.green), const SizedBox(height: 14)],
        Row(children: [
          if (icon != null) ...[IconBox(icon!, color), const SizedBox(width: 12)],
          Expanded(child: Tx(title, size: hero ? 24 : 21, w: bold)),
        ]),
        if (sub != null) ...[const SizedBox(height: 10), Tx(sub!, size: 13, muted: true)],
        if (actions.isNotEmpty) ...[const SizedBox(height: 16), Wrap(spacing: 10, runSpacing: 10, children: actions)],
      ]));
}

class Notice extends StatelessWidget {
  final String title, body;
  final Color color;
  final Widget? action;
  const Notice(this.title, this.body, {super.key, this.color = Pal.green, this.action});
  @override
  Widget build(BuildContext c) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: tint(color, .08), borderRadius: BorderRadius.circular(18), border: Border.all(color: tint(color, .5))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.shield_outlined, color: color),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(title, w: bold, color: color),
          const SizedBox(height: 6),
          Tx(body, size: 13, muted: true),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ])),
      ]));
}

class Meter extends StatelessWidget {
  final double v, h;
  final Color color;
  const Meter(this.v, this.color, {super.key, this.h = 9});
  @override
  Widget build(BuildContext c) => ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(value: v.isNaN ? 0.0 : v.clamp(0.0, 1.0).toDouble(), minHeight: h, backgroundColor: c.p.card2, valueColor: AlwaysStoppedAnimation(color)));
}

class Pick extends StatelessWidget {
  final String value;
  final Map<String, String> opts;
  final ValueChanged<String> onChanged;
  const Pick({super.key, required this.value, required this.opts, required this.onChanged});
  @override
  Widget build(BuildContext c) {
    final p = c.p;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
        child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
                value: opts.containsKey(value) ? value : opts.keys.first,
                isExpanded: true,
                dropdownColor: p.card2,
                borderRadius: BorderRadius.circular(14),
                icon: Icon(Icons.keyboard_arrow_down, color: p.muted),
                items: [for (final e in opts.entries) DropdownMenuItem(value: e.key, child: Tx(e.value, size: 13, w: semi, lines: 1))],
                onChanged: (v) {
                  if (v != null) onChanged(v);
                })));
  }
}

class Seg extends StatelessWidget {
  final Map<String, String> opts;
  final String value;
  final ValueChanged<String> onChanged;
  const Seg({super.key, required this.opts, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext c) {
    final p = c.p;
    return Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.border)),
        child: Row(children: [
          for (final e in opts.entries)
            Expanded(
                child: GestureDetector(
                    onTap: () => onChanged(e.key),
                    child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: value == e.key ? Pal.green : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                        child: Text(e.value,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(fontSize: 12.5, fontWeight: bold, color: value == e.key ? Colors.white : p.muted))))),
        ]));
  }
}

class DashedBox extends StatelessWidget {
  final Widget child;
  final Color color;
  const DashedBox({super.key, required this.child, required this.color});
  @override
  Widget build(BuildContext c) => CustomPaint(painter: _Dash(color), child: child);
}

class _Dash extends CustomPainter {
  final Color color;
  _Dash(this.color);
  @override
  void paint(Canvas cv, Size sz) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & sz, const Radius.circular(18)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        cv.drawPath(m.extractPath(d, d + 6), paint);
        d += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class Sec extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final IconData? icon;
  const Sec(this.title, {super.key, this.action, this.onAction, this.icon});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Row(children: [
        if (icon != null) ...[Icon(icon, color: Pal.green, size: 20), const SizedBox(width: 8)],
        Expanded(child: Tx(title, size: 17, w: bold)),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!, style: const TextStyle(color: Pal.green, fontWeight: bold))),
      ]));
}

class Empty extends StatelessWidget {
  final IconData icon;
  final String t, sub;
  const Empty(this.icon, this.t, this.sub, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Center(child: Column(children: [Icon(icon, size: 56, color: c.p.muted), const SizedBox(height: 12), Tx(t, w: semi, align: TextAlign.center), const SizedBox(height: 4), Tx(sub, size: 12, muted: true, align: TextAlign.center)])));
}

class AppFooter extends StatelessWidget {
  const AppFooter({super.key});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Column(children: [
        Divider(color: c.p.border),
        const SizedBox(height: 8),
        Tx('${c.t('محرك إدارة الثروة والمصروفات العائلية', 'Family wealth & expense engine')} · ${c.t('ميزان', 'Mizan')}', size: 12, muted: true, align: TextAlign.center),
        const SizedBox(height: 4),
        Tx(c.t('قيد محاسبي مزدوج متوازن · بياناتك محفوظة على جهازك', 'Balanced double-entry · your data stays on your device'), size: 12, muted: true, align: TextAlign.center),
      ]));
}

Widget kv(BuildContext c, String k, String v, {Color? vc, double size = 16}) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Tx(k, size: 12, muted: true), const SizedBox(height: 4), Tx(v, size: size, w: bold, color: vc)]);

Widget statCard(BuildContext c, {required IconData icon, required Color color, required String label, required String value, Color? vc, Widget? foot}) => Card2(
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
  Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Tx(label, size: 13, muted: true),
    const SizedBox(height: 8),
    FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Tx(value, size: 30, w: bold, color: vc)),
    if (foot != null) ...[const SizedBox(height: 8), foot],
  ])),
  const SizedBox(width: 12),
  IconBox(icon, color),
]));

// ───────────── Dialog helpers ─────────────
void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

Future<bool> confirmBox(BuildContext c, String msg) async {
  final p = c.p;
  final yes = c.t('نعم', 'Yes'), no = c.t('إلغاء', 'Cancel');
  final r = await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(backgroundColor: p.card, content: Tx(msg), actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
          ]));
  return r == true;
}

/// kind: 'text' | 'num' | 'multi' | 'date' (date picker, stored as yyyy-MM-dd). Fields with [opts] render as dropdowns.
/// [onAdd]: shows a "+" button in front of a dropdown; it returns a new (key, label) option that gets added and selected.
class F {
  final String k, label, kind, init;
  final Map<String, String>? opts;
  final Future<(String, String)?> Function(BuildContext)? onAdd;
  const F(this.k, this.label, {this.kind = 'text', this.init = '', this.opts, this.onAdd});
}

Future<Map<String, String>?> askForm(BuildContext context, String title, List<F> fields, {String? ok}) {
  final p = context.p;
  final okText = ok ?? context.t('حفظ', 'Save');
  final ctrls = {for (final f in fields) f.k: TextEditingController(text: f.init)};
  final pick = {for (final f in fields) if (f.opts != null) f.k: (f.opts!.containsKey(f.init) ? f.init : f.opts!.keys.first)};
  return showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) => Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Tx(title, size: 18, w: bold),
                const SizedBox(height: 14),
                for (final f in fields) ...[
                  Tx(f.label, size: 12, muted: true),
                  const SizedBox(height: 6),
                  if (f.opts != null)
                    Row(children: [
                      Expanded(child: Pick(value: pick[f.k]!, opts: f.opts!, onChanged: (v) => set(() => pick[f.k] = v))),
                      if (f.onAdd != null) ...[
                        const SizedBox(width: 8),
                        InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              final r = await f.onAdd!(ctx);
                              if (r != null) {
                                set(() {
                                  f.opts![r.$1] = r.$2;
                                  pick[f.k] = r.$1;
                                });
                              }
                            },
                            child: Container(width: 48, height: 48, decoration: BoxDecoration(color: Pal.green, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.add, color: Colors.white))),
                      ],
                    ])
                  else if (f.kind == 'date')
                    TextField(
                        controller: ctrls[f.k],
                        readOnly: true,
                        decoration: const InputDecoration(suffixIcon: Icon(Icons.calendar_month_outlined)),
                        onTap: () async {
                          final init = DateTime.tryParse(ctrls[f.k]!.text) ?? kToday;
                          final d = await showDatePicker(context: ctx, initialDate: init, firstDate: DateTime(2000), lastDate: DateTime(2100));
                          if (d != null) set(() => ctrls[f.k]!.text = ds(d));
                        })
                  else
                    TextField(
                        controller: ctrls[f.k],
                        keyboardType: f.kind == 'num' ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
                        minLines: 1,
                        maxLines: f.kind == 'multi' ? 6 : 1),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 4),
                Btn(okText, full: true, onTap: () => Navigator.pop(ctx, {for (final f in fields) f.k: f.opts != null ? pick[f.k]! : ctrls[f.k]!.text.trim()})),
              ])))));
}

// ───────────── Transaction tile ─────────────
Widget txnTile(BuildContext c, Txn x) {
  final s = c.s;
  final from = s.acc(x.account);
  final isIn = x.type == TType.income, isEx = x.type == TType.expense;
  final toCash = x.type == TType.transfer && s.acc(x.to)?.type == AccType.cash;
  final color = isIn ? Pal.green : isEx ? Pal.red : (toCash ? Pal.amber : Pal.blue);
  final icon = isIn ? Icons.south_west : isEx ? Icons.north_east : (toCash ? Icons.account_balance_wallet_outlined : Icons.swap_horiz);
  final amt = (isIn ? '+ ' : isEx ? '- ' : '') + s.accFmt(from, x.amount);
  final meta = [s.dg(x.date), from?.name ?? '', s.catName(x.category), if (x.party.isNotEmpty) x.party].where((e) => e.isNotEmpty).join(' · ');
  return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconBox(icon, color, size: 42),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx(x.title, w: bold, lines: 2),
          const SizedBox(height: 3),
          Tx(meta, size: 11.5, muted: true),
          if (x.family || x.auto || x.recur.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (x.family) Tag(c.t('[أسري]', '[Family]'), Pal.blue),
              if (x.auto) Tag('🔁 ${c.t('تلقائي', 'Auto')}', Pal.teal),
              if (x.recur.isNotEmpty) Tag('🔁 ${s.recurName(x.recur)} · ${c.t('التالي', 'next')} ${s.dg(x.next)}', Pal.violet),
            ]),
          ],
        ])),
        const SizedBox(width: 8),
        Text(amt, textDirection: TextDirection.ltr, style: TextStyle(color: color, fontWeight: bold, fontSize: 14)),
      ]));
}

// ───────────── 14-day cash-flow chart ─────────────
class FlowChart extends CustomPainter {
  final List<(DateTime, double, double)> d;
  final bool rtl;
  final Color inc, exp, txt, grid;
  FlowChart(this.d, this.rtl, this.inc, this.exp, this.txt, this.grid);
  @override
  void paint(Canvas cv, Size sz) {
    var mx = 1.0;
    for (final e in d) {
      if (e.$2 > mx) mx = e.$2;
      if (e.$3 > mx) mx = e.$3;
    }
    final h = sz.height - 20, step = sz.width / d.length, bw = step * .3;
    cv.drawLine(Offset(0, h), Offset(sz.width, h), Paint()..color = grid);
    for (var i = 0; i < d.length; i++) {
      final cx = rtl ? sz.width - (step * i + step / 2) : step * i + step / 2;
      final e = d[i];
      cv.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - bw - 1, h - h * e.$2 / mx, bw, h * e.$2 / mx), const Radius.circular(3)), Paint()..color = inc);
      cv.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 1, h - h * e.$3 / mx, bw, h * e.$3 / mx), const Radius.circular(3)), Paint()..color = exp);
      if (i % 2 == 0) {
        final tp = TextPainter(text: TextSpan(text: ds(e.$1).substring(5), style: TextStyle(fontSize: 8.5, color: txt)), textDirection: TextDirection.ltr)..layout();
        tp.paint(cv, Offset(cx - tp.width / 2, h + 5));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => true;
}
