import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart' as sp;
import 'core.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

// ═══════════════════════════ BIOMETRICS ═══════════════════════════
class Bio {
  static final LocalAuthentication _a = LocalAuthentication();

  static Future<bool> available() async {
    try {
      return await _a.canCheckBiometrics || await _a.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Fingerprint / face, falling back to the phone's own PIN, pattern or password.
  static Future<bool> authenticate(String reason) async {
    try {
      return await _a.authenticate(localizedReason: reason, options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false));
    } catch (_) {
      return false;
    }
  }
}

// ═══════════════════════════ EXCHANGE RATES ═══════════════════════════
class Rates {
  /// Currencies that have several competing rates (e.g. Aden vs Sana'a): never overwritten automatically.
  static const manualOnly = {'YER', 'SYP'};

  /// Downloads today's rates (units per 1 USD) from open.er-api.com (ExchangeRate-API, free, no key).
  /// Returns how many currencies were updated.
  static Future<int> refresh(AppState s) async {
    final res = await http.get(Uri.https('open.er-api.com', '/v6/latest/USD')).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! Map || data['result'] != 'success' || data['rates'] is! Map) throw 'Unexpected response';
    final r = data['rates'] as Map;
    final out = <String, double>{};
    for (final c in kCurList) {
      if (c.code == 'USD' || manualOnly.contains(c.code)) continue;
      final v = (r[c.code] as num?)?.toDouble();
      if (v != null && v > 0) out[c.code] = v;
    }
    s.applyRates(out);
    return out.length;
  }
}

// ═══════════════════════════ GEMINI ═══════════════════════════
class NoKey implements Exception {
  const NoKey();
}

class Gemini {
  static String keyOf(AppState s) => s.apiKey.isNotEmpty ? s.apiKey : const String.fromEnvironment('GEMINI_API_KEY');
  static bool hasKey(AppState s) => keyOf(s).isNotEmpty;

  static String _system(AppState s) {
    final b = StringBuffer()
      ..writeln("You are Mizan's financial advisor inside an international family finance app that keeps a double-entry ledger.")
      ..writeln("The user's country is ${s.countryObj.en} (local currency ${s.localCur}); accounts may be held in several currencies.")
      ..writeln('Reply in the same language as the user (Arabic or English). Be concise (under about 220 words), practical and Shariah-aware (no advice involving riba) unless the user asks otherwise.')
      ..writeln('Zakat figures are estimates: say a scholar should confirm. You are not a licensed financial advisor and never promise returns.')
      ..writeln('Use **bold** only for key numbers. Amounts are in the ledger currency (${s.cc}) unless stated. Base your answers only on the data below; if data is missing, say so.');
    if (s.aiShare) {
      b
        ..writeln('--- LEDGER SUMMARY ---')
        ..write(s.ledgerSummary());
    } else {
      b.writeln('The user chose not to share ledger data; give general guidance only.');
    }
    return b.toString();
  }

  static String _clean(String t) => t
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[\*\-]\s+', multiLine: true), '• ')
      .trim();

  /// `history` must end with the latest user message.
  static Future<String> ask(AppState s, List<ChatMsg> history) async {
    final key = keyOf(s);
    if (key.isEmpty) throw const NoKey();
    final recent = history.length > 14 ? history.sublist(history.length - 14) : history;
    final contents = <Map<String, dynamic>>[];
    for (final m in recent) {
      final role = m.user ? 'user' : 'model';
      if (contents.isNotEmpty && contents.last['role'] == role) {
        (contents.last['parts'] as List).add({'text': m.text});
      } else {
        contents.add({
          'role': role,
          'parts': [
            {'text': m.text}
          ]
        });
      }
    }
    while (contents.isNotEmpty && contents.first['role'] != 'user') {
      contents.removeAt(0);
    }
    final res = await http
        .post(
          Uri.https('generativelanguage.googleapis.com', '/v1beta/models/${s.model}:generateContent'),
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': _system(s)}
              ]
            },
            'contents': contents,
            'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 1024},
          }),
        )
        .timeout(const Duration(seconds: 45));
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 200) {
      final msg = (data is Map && data['error'] is Map) ? data['error']['message'] : res.body;
      throw 'HTTP ${res.statusCode}: $msg';
    }
    final cands = data['candidates'] as List?;
    if (cands == null || cands.isEmpty) throw 'Empty response (blocked by safety filter?)';
    final parts = cands.first['content']?['parts'] as List?;
    final text = (parts ?? const []).map((p) => (p['text'] ?? '').toString()).join();
    if (text.trim().isEmpty) throw 'Empty response';
    return _clean(text);
  }
}

// ═══════════════════════════ AI ADVISOR (provider switch) ═══════════════════════════
/// Providers: 'free'   = Pollinations.AI public text endpoint, OpenAI-compatible, no key (third-party, rate-limited),
///            'gemini' = Google Gemini with the user's own key,
///            'openai' = OpenAI or any OpenAI-compatible service (Groq, OpenRouter, a local server...) with the user's own key.
class Ai {
  static bool _isOpenAi(AppState s) => s.oaiBase.contains('api.openai.com');

  /// Whether the selected provider can be used right now.
  static bool ready(AppState s) {
    switch (s.aiProvider) {
      case 'gemini':
        return Gemini.hasKey(s);
      case 'openai':
        return s.oaiKey.isNotEmpty || !_isOpenAi(s);
      default:
        return true;
    }
  }

  static String providerName(AppState s) {
    switch (s.aiProvider) {
      case 'gemini':
        return 'Gemini';
      case 'openai':
        return _isOpenAi(s) ? 'OpenAI' : 'OpenAI-compatible';
      default:
        return s.ar ? 'مجاني بدون مفتاح' : 'Free, no key';
    }
  }

  /// Whether the ledger summary is sent to the selected provider.
  static bool shares(AppState s) => s.aiProvider == 'free' ? s.aiShareFree : s.aiShare;

  static String _system(AppState s) {
    final b = StringBuffer()
      ..writeln("You are Mizan's financial advisor inside an international family finance app that keeps a double-entry ledger.")
      ..writeln("The user's country is ${s.countryObj.en} (local currency ${s.localCur}); accounts may be held in several currencies.")
      ..writeln('Reply in the same language as the user (Arabic or English). Be concise (under about 220 words), practical and Shariah-aware (no advice involving riba) unless the user asks otherwise.')
      ..writeln('Zakat figures are estimates: say a scholar should confirm. You are not a licensed financial advisor and never promise returns.')
      ..writeln('Use **bold** only for key numbers. Amounts are in the ledger currency (${s.cc}) unless stated. Base your answers only on the data below; if data is missing, say so.');
    if (shares(s)) {
      b
        ..writeln('--- LEDGER SUMMARY ---')
        ..write(s.ledgerSummary());
    } else {
      b.writeln('The user chose not to share ledger data; give general guidance only.');
    }
    return b.toString();
  }

  static String _clean(String t) => t
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[\*\-]\s+', multiLine: true), '• ')
      .trim();

  /// `history` must end with the latest user message.
  static Future<String> ask(AppState s, List<ChatMsg> history) async {
    if (s.aiProvider == 'gemini') return Gemini.ask(s, history);
    final free = s.aiProvider == 'free';
    final recent = history.length > 14 ? history.sublist(history.length - 14) : history;
    final msgs = <Map<String, String>>[
      {'role': 'system', 'content': _system(s)},
      for (final m in recent) {'role': m.user ? 'user' : 'assistant', 'content': m.text},
    ];
    final base = s.oaiBase.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = free ? Uri.parse('https://text.pollinations.ai/openai') : Uri.parse('$base/chat/completions');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (!free && s.oaiKey.isNotEmpty) headers['Authorization'] = 'Bearer ${s.oaiKey}';
    final body = jsonEncode(free
        ? {'model': 'openai', 'messages': msgs, 'temperature': 0.4, 'max_tokens': 1024, 'private': true, 'referrer': 'mizan-app'}
        : {'model': s.oaiModel, 'messages': msgs, 'temperature': 0.4, 'max_tokens': 1024});
    final res = await http.post(uri, headers: headers, body: body).timeout(const Duration(seconds: 60));
    final text = utf8.decode(res.bodyBytes);
    if (res.statusCode == 429) throw 'Too many requests — wait a few seconds and try again';
    if (res.statusCode != 200) {
      var msg = text;
      try {
        final j = jsonDecode(text);
        if (j is Map && j['error'] != null) msg = j['error'] is Map ? '${j['error']['message']}' : '${j['error']}';
      } catch (_) {}
      throw 'HTTP ${res.statusCode}: ${msg.length > 200 ? msg.substring(0, 200) : msg}';
    }
    final data = jsonDecode(text);
    final content = data['choices']?[0]?['message']?['content'];
    if (content == null || '$content'.trim().isEmpty) throw 'Empty response';
    return _clean('$content');
  }
}

// ═══════════════════════════ RECEIPT OCR ═══════════════════════════
class Receipt {
  final String merchant, date, category, raw;
  final double total;
  Receipt(this.merchant, this.total, this.date, this.category, this.raw);
}

class ReceiptScanner {
  static Future<Receipt?> scan(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, imageQuality: 92, maxWidth: 2400);
    if (x == null) return null;
    final rec = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final t = await rec.processImage(InputImage.fromFilePath(x.path));
      return parse(t.text);
    } finally {
      await rec.close();
    }
  }

  static const _cats = {
    'Food & Groceries': ['supermarket', 'hypermarket', 'bakery', 'grocer', 'mart', 'market', 'carrefour', 'panda', 'lulu'],
    'Fuel & Petrol': ['petrol', 'gasoline', 'fuel', 'station', 'aramco', 'sasco'],
    'Restaurants & Cafes': ['restaurant', 'cafe', 'coffee', 'burger', 'pizza', 'shawarma', 'kitchen'],
    'Health': ['pharmacy', 'clinic', 'hospital', 'medical', 'lab'],
    'Internet & Telephone': ['telecom', 'mobile', 'internet', 'sabafon', 'yemen mobile'],
    'Shopping': ['mall', 'shop', 'store', 'fashion'],
  };

  static Receipt parse(String raw) {
    final lines = raw.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final amountRe = RegExp(r'(\d{1,3}(?:[ ,]\d{3})+|\d+)(?:[.,](\d{1,2}))?');
    final totalRe = RegExp(r'total|grand|amount due|balance due|net amount|to pay|الاجمالي|الإجمالي|المجموع|اجمالي');
    final skipRe = RegExp(r'sub\s*-?\s*total|excl|before|change|tendered|total\s*vat|vat\s*total|vat\s*amount|tax\s*amount|cash');
    double? best;
    var maxAll = 0.0;
    for (final l in lines) {
      final low = l.toLowerCase();
      final isTotal = totalRe.hasMatch(low) && !skipRe.hasMatch(low);
      for (final m in amountRe.allMatches(l)) {
        final whole = m.group(1)!.replaceAll(RegExp(r'[ ,]'), '');
        final v = double.tryParse('$whole.${m.group(2) ?? '0'}') ?? 0.0;
        if (v > maxAll && v < 100000000) maxAll = v;
        if (isTotal && (best == null || v > best)) best = v;
      }
    }
    var merchant = '';
    for (final l in lines.take(8)) {
      final letters = RegExp(r'[A-Za-z\u0600-\u06FF]').allMatches(l).length;
      if (letters >= 3 && !RegExp(r'receipt|invoice|tax|vat|فاتورة|ضريبة', caseSensitive: false).hasMatch(l)) {
        merchant = l;
        break;
      }
    }
    var date = ds(kToday);
    final d1 = RegExp(r'(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})').firstMatch(raw);
    final d2 = RegExp(r'(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})').firstMatch(raw);
    try {
      if (d1 != null) {
        date = ds(DateTime(int.parse(d1.group(1)!), int.parse(d1.group(2)!), int.parse(d1.group(3)!)));
      } else if (d2 != null) {
        date = ds(DateTime(int.parse(d2.group(3)!), int.parse(d2.group(2)!), int.parse(d2.group(1)!)));
      }
    } catch (_) {}
    final low = raw.toLowerCase();
    var cat = 'Other';
    for (final e in _cats.entries) {
      if (e.value.any(low.contains)) {
        cat = e.key;
        break;
      }
    }
    return Receipt(merchant, best ?? maxAll, date, cat, raw);
  }
}

// ═══════════════════════════ FILES ═══════════════════════════
class Files {
  /// Writes a temp file and opens the system share sheet (Save to Files / Drive / WhatsApp ...).
  static Future<void> shareText(String name, String content, {String mime = 'text/plain'}) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsString(content, flush: true);
    await sp.Share.shareXFiles([sp.XFile(f.path, mimeType: mime, name: name)], subject: name);
  }

  /// Opens the system file picker and returns the file's text (UTF-8).
  static Future<String?> pickText() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (r == null || r.files.isEmpty) return null;
    final f = r.files.single;
    if (f.bytes != null) return utf8.decode(f.bytes!, allowMalformed: true);
    if (f.path != null) return File(f.path!).readAsString();
    return null;
  }
}
