import 'language.dart';
import 'languages.dart';
import 'tokens.dart';

/// Belgenin tek bir dilde olan parçası.
class Region {
  Region(this.start, this.end, this.lang, {this.host, this.delimiter = false});
  final int start;
  final int end;
  final LanguageDef lang;

  /// Bölgeyi içeren ana dosya dili (işaretleme kuralları için).
  final LanguageDef? host;

  /// `<?php`, `?>`, `<%`, `}}` gibi sınırlayıcı.
  final bool delimiter;

  @override
  String toString() => 'Region(${lang.id}${delimiter ? '*' : ''} $start-$end)';
}

/// Renkli parça. [tok] null ise düz metindir.
class TokSpan {
  TokSpan(this.start, this.end, this.tok, {this.bold = false, this.italic = false});
  final int start;
  final int end;
  final Tok? tok;
  final bool bold;
  final bool italic;

  @override
  String toString() => 'TokSpan(${tok?.name} $start-$end)';
}

/// Çok dilli renklendirme motoru. Flutter'dan bağımsızdır.
class Syntax {
  // ------------------------------------------------------------------ bölgeler

  /// Belgeyi dillerine göre bölgelere ayırır.
  /// Örn. PHP dosyası: HTML → `<?php` → PHP kodu → `?>` → HTML → `<script>` → JS …
  static List<Region> regions(String text, LanguageDef lang) {
    final out = <Region>[];
    if (!lang.markup && lang.serverBlocks.isEmpty) {
      out.add(Region(0, text.length, lang, host: lang));
      return out;
    }
    _split(text, 0, text.length, lang, lang, true, out);
    return out;
  }

  /// İmlecin bulunduğu bölge.
  static Region regionAt(String text, int offset, LanguageDef lang) {
    final rs = regions(text, lang);
    for (final r in rs) {
      // İmleç bölge sonundaysa (yazarken) o bölgeye aittir.
      if (offset >= r.start && offset <= r.end && !r.delimiter) return r;
    }
    return rs.isEmpty ? Region(0, text.length, lang, host: lang) : rs.last;
  }

  static LanguageDef _serverLang(String text, LanguageDef host, String lang) {
    if (host.langSwitch.isNotEmpty && lang == host.serverLang) {
      for (final (pattern, alt) in host.langSwitch) {
        if (RegExp(pattern).hasMatch(text)) return Languages.byId(alt);
      }
    }
    return Languages.byId(lang);
  }

  static final _scriptOpen = RegExp(r'<(script|style)\b[^>]*>', caseSensitive: false);
  static final _scriptClose = RegExp(r'</script\s*>', caseSensitive: false);
  static final _styleClose = RegExp(r'</style\s*>', caseSensitive: false);
  static final Map<String, RegExp> _blockOpen = {};

  static RegExp _openRe(ServerBlock b) => _blockOpen.putIfAbsent(b.open, () => RegExp(b.open));

  /// [start, end) aralığını [base] dilinde böler.
  /// [markupMode]: taban HTML ise `<script>`/`<style>` da aranır.
  static void _split(String text, int start, int end, LanguageDef host, LanguageDef base, bool markupMode,
      List<Region> out) {
    final markupDef = Languages.byId(host.markupLang);
    final blocks = markupMode ? host.serverBlocks : host.serverBlocks.where((b) => b.inScripts).toList();
    var pos = start;
    while (pos < end) {
      // En yakın sunucu bloğu
      Match? best;
      ServerBlock? bestBlock;
      for (final b in blocks) {
        final m = _firstFrom(_openRe(b), text, pos);
        if (m != null && m.start < end && (best == null || m.start < best.start)) {
          best = m;
          bestBlock = b;
        }
      }
      // En yakın <script>/<style>
      Match? sm;
      if (markupMode && host.embedsScripts && markupDef.embedsScripts) {
        final m = _firstFrom(_scriptOpen, text, pos);
        if (m != null && m.start < end) sm = m;
      }

      final takeScript = sm != null && (best == null || sm.start < best.start);
      if (best == null && !takeScript) {
        out.add(Region(pos, end, markupMode ? markupDef : base, host: host));
        return;
      }

      if (takeScript) {
        // <script ...> etiketi işaretlemede kalır, içerik betik dilinde
        out.add(Region(pos, sm!.end, markupMode ? markupDef : base, host: host));
        final isStyle = sm.group(1)!.toLowerCase() == 'style';
        final close = _firstFrom(isStyle ? _styleClose : _scriptClose, text, sm.end);
        final cEnd = close == null || close.start > end ? end : close.start;
        final embedded = _embeddedLang(text, host, sm.group(0)!, isStyle);
        if (cEnd > sm.end) {
          if (embedded.markup) {
            _split(text, sm.end, cEnd, host, embedded, true, out);
          } else {
            _split(text, sm.end, cEnd, host, embedded, false, out);
          }
        }
        pos = cEnd;
        continue;
      }

      final blk = bestBlock!;
      final bm = best!;
      if (bm.start > pos) {
        out.add(Region(pos, bm.start, markupMode ? markupDef : base, host: host));
      }
      out.add(Region(bm.start, bm.end, base, host: host, delimiter: true));
      final inner = _serverLang(text, host, blk.lang);
      int closeAt;
      int closeLen;
      if (blk.braces) {
        closeAt = _matchBrace(text, bm.end - 1, end, inner);
        closeLen = closeAt < 0 ? 0 : 1;
      } else {
        closeAt = _findClose(text, bm.end, end, blk.close, inner);
        closeLen = closeAt < 0 ? 0 : blk.close.length;
      }
      if (closeAt < 0) closeAt = end;
      if (closeAt > bm.end) out.add(Region(bm.end, closeAt, inner, host: host));
      if (closeLen > 0) out.add(Region(closeAt, closeAt + closeLen, base, host: host, delimiter: true));
      pos = closeAt + closeLen;
    }
  }

  static LanguageDef _embeddedLang(String text, LanguageDef host, String openTag, bool isStyle) {
    final t = openTag.toLowerCase();
    if (isStyle) {
      if (RegExp(r'lang\s*=\s*"(?:scss|sass|less)"').hasMatch(t)) return Languages.byId('scss');
      return Languages.byId('css');
    }
    if (t.contains('runat="server"') && host.serverLang != null) {
      return _serverLang(text, host, host.serverLang!);
    }
    if (RegExp(r'lang\s*=\s*"ts"|type\s*=\s*"text/typescript"').hasMatch(t)) return Languages.byId('typescript');
    if (RegExp(r'type\s*=\s*"[^"]*json"').hasMatch(t)) return Languages.byId('json');
    if (RegExp(r'type\s*=\s*"text/(?:template|html|x-template|x-handlebars[^"]*)"').hasMatch(t)) {
      return Languages.byId('html');
    }
    return Languages.byId('javascript');
  }

  static Match? _firstFrom(RegExp re, String text, int from) {
    if (from > text.length) return null;
    final it = re.allMatches(text, from).iterator;
    return it.moveNext() ? it.current : null;
  }

  /// Kapanış metnini arar; aynı satırda kapanan tırnaklı metinleri atlar.
  static int _findClose(String text, int from, int end, String close, LanguageDef lang) {
    var i = from;
    while (i < end) {
      final ch = text.codeUnitAt(i);
      if (text.startsWith(close, i)) return i;
      if (lang.quoteChars.contains(String.fromCharCode(ch))) {
        // Tırnak aynı satırda kapanıyorsa atla
        var j = i + 1;
        var closed = -1;
        while (j < end) {
          final c = text.codeUnitAt(j);
          if (c == 10) break;
          if (c == 92 /* \ */ && lang.quoteChars != '"') {
            j += 2;
            continue;
          }
          if (c == ch) {
            closed = j;
            break;
          }
          j++;
        }
        if (closed > 0) {
          i = closed + 1;
          continue;
        }
      }
      i++;
    }
    return -1;
  }

  /// [open] konumundaki `{` için eşleşen `}` konumu (tırnakları atlar).
  static int _matchBrace(String text, int open, int end, LanguageDef lang) {
    var depth = 0;
    var i = open;
    while (i < end) {
      final ch = text[i];
      if (ch == '{') {
        depth++;
      } else if (ch == '}') {
        depth--;
        if (depth == 0) return i;
      } else if (lang.quoteChars.contains(ch)) {
        final q = ch;
        i++;
        while (i < end && text[i] != q && text[i] != '\n') {
          if (text[i] == r'\') i++;
          i++;
        }
      }
      i++;
    }
    return -1;
  }

  // ------------------------------------------------------------------ renklendirme

  /// Belgenin tamamı için renkli parçalar (sıralı, çakışmasız).
  static List<TokSpan> highlight(String text, LanguageDef lang) {
    final spans = <TokSpan>[];
    for (final r in regions(text, lang)) {
      if (r.end <= r.start) continue;
      if (r.delimiter) {
        spans.add(TokSpan(r.start, r.end, Tok.tag, bold: true));
      } else if (r.lang.markup) {
        _markup(text, r, spans);
      } else {
        _code(text, r, spans);
      }
    }
    return spans;
  }

  static final Map<String, (RegExp, List<_G>)> _codeCache = {};

  static (RegExp, List<_G>) _codeRegex(LanguageDef l) {
    return _codeCache.putIfAbsent(l.id, () {
      final parts = <String>[];
      final groups = <_G>[];
      void add(String pattern, _G g) {
        parts.add('($pattern)');
        groups.add(g);
      }

      for (final (a, b) in l.blockComments) {
        add('${RegExp.escape(a)}[\\s\\S]*?(?:${RegExp.escape(b)}|\$)', const _G(Tok.comment, italic: true));
      }
      if (l.lineComments.isNotEmpty) {
        add('(?:${l.lineComments.join('|')})[^\\n]*', const _G(Tok.comment, italic: true));
      }
      for (final s in l.strings) {
        add(s, const _G(Tok.string));
      }
      for (final r in l.rules) {
        add(r.pattern, _G(r.tok, bold: r.bold, italic: r.italic));
      }
      add(r'\b0[xX][0-9a-fA-F_]+\b|\b\d[\d_]*(?:\.\d+)?(?:[eE][+-]?\d+)?[fFdDlLmMuU]?\b', const _G(Tok.number));
      add('[A-Za-z_\\x80-\\uFFFF\$](?:${l.wordChars})*', const _G(null, ident: true));
      add(r'[-+*/%=!<>&|^~?:.@\\]+|[\[\]{}();,]', const _G(Tok.operator));
      return (RegExp(parts.join('|'), caseSensitive: !l.caseInsensitive), groups);
    });
  }

  static final Map<String, Set<String>> _lowerSets = {};

  static Set<String> _set(LanguageDef l, String name, Iterable<String> src) {
    return _lowerSets.putIfAbsent('${l.id}/$name', () {
      return {for (final w in src) l.caseInsensitive ? w.toLowerCase() : w};
    });
  }

  static final _allCaps = RegExp(r'^[A-Z][A-Z0-9_]+$');

  static void _code(String text, Region r, List<TokSpan> spans) {
    final l = r.lang;
    final (re, groups) = _codeRegex(l);
    final kw = _set(l, 'kw', l.keywords);
    final consts = _set(l, 'const', l.constants);
    final types = _set(l, 'types', [...l.types, ...l.classes]);
    final fns = _set(l, 'fns', l.functions);

    for (final m in re.allMatches(text, r.start)) {
      if (m.start >= r.end) break;
      final end = m.end > r.end ? r.end : m.end;
      var gi = 0;
      for (var i = 1; i <= groups.length; i++) {
        if (m.group(i) != null) {
          gi = i - 1;
          break;
        }
      }
      final g = groups[gi];
      if (!g.ident) {
        spans.add(TokSpan(m.start, end, g.tok, bold: g.bold, italic: g.italic));
        continue;
      }
      final word = text.substring(m.start, end);
      final key = l.caseInsensitive ? word.toLowerCase() : word;
      if (kw.contains(key)) {
        spans.add(TokSpan(m.start, end, Tok.keyword, bold: true));
      } else if (consts.contains(key) || (word.length > 1 && _allCaps.hasMatch(word))) {
        spans.add(TokSpan(m.start, end, Tok.constant));
      } else if (types.contains(key)) {
        spans.add(TokSpan(m.start, end, Tok.type));
      } else if (_followedByParen(text, end, r.end) || fns.contains(key)) {
        spans.add(TokSpan(m.start, end, Tok.function));
      } else if (l.capitalizedTypes && _isCap(word)) {
        spans.add(TokSpan(m.start, end, Tok.type));
      }
    }
  }

  static bool _isCap(String w) {
    final c = w.codeUnitAt(0);
    return c >= 65 && c <= 90 && w.length > 1;
  }

  static bool _followedByParen(String text, int from, int limit) {
    var j = from;
    while (j < limit) {
      final c = text.codeUnitAt(j);
      if (c == 32 || c == 9) {
        j++;
        continue;
      }
      return c == 40; // (
    }
    return false;
  }

  // ------------------------------------------------------------------ işaretleme (HTML/XML)

  static final Map<String, RegExp> _markupCache = {};

  static RegExp _markupRegex(LanguageDef host) {
    return _markupCache.putIfAbsent(host.id, () {
      final extra = host.markupRules.map((r) => '|(${r.pattern})').join();
      return RegExp(
        r'(<!--[\s\S]*?(?:-->|$))' // 1 yorum
        r'|(<!\[CDATA\[[\s\S]*?(?:\]\]>|$))' // 2 CDATA
        r'|(<[!?][A-Za-z][^>]*>?)' // 3 doctype / <?xml
        r'|(</?[A-Za-z][\w:.-]*)' // 4 etiket adı
        r'|(/?>)' // 5 etiket sonu
        r'''|("[^"]*"?|'[^']*'?)''' // 6 öznitelik değeri
        r'|([A-Za-z_:@*#\[(][\w:.\-\[\]()]*)(?=\s*=)' // 7 öznitelik adı
        r'|(&#?\w+;)' // 8 HTML varlığı
        '$extra',
        caseSensitive: !host.caseInsensitive,
      );
    });
  }

  static void _markup(String text, Region r, List<TokSpan> spans) {
    final host = r.host ?? r.lang;
    final re = _markupRegex(host);
    var inTag = false;
    var pos = r.start;
    while (pos < r.end) {
      final m = _firstFrom(re, text, pos);
      if (m == null || m.start >= r.end) break;
      final end = m.end > r.end ? r.end : m.end;
      if (m.group(1) != null) {
        spans.add(TokSpan(m.start, end, Tok.comment, italic: true));
      } else if (m.group(2) != null) {
        spans.add(TokSpan(m.start, end, Tok.string));
      } else if (m.group(3) != null) {
        spans.add(TokSpan(m.start, end, Tok.tag));
      } else if (m.group(4) != null) {
        spans.add(TokSpan(m.start, end, Tok.keyword));
        inTag = true;
      } else if (m.group(5) != null) {
        if (inTag) spans.add(TokSpan(m.start, end, Tok.keyword));
        inTag = false;
      } else if (m.group(6) != null) {
        if (!inTag) {
          // Metin içindeki kesme işareti (ör. "don't"): renklendirme, tek karakter ilerle.
          pos = m.start + 1;
          continue;
        }
        spans.add(TokSpan(m.start, end, Tok.string));
      } else if (m.group(7) != null) {
        if (inTag) spans.add(TokSpan(m.start, end, Tok.function));
      } else if (m.group(8) != null) {
        spans.add(TokSpan(m.start, end, Tok.constant));
      } else {
        // Ana dilin ek kuralları
        for (var i = 0; i < host.markupRules.length; i++) {
          if (m.group(9 + i) != null) {
            final rule = host.markupRules[i];
            spans.add(TokSpan(m.start, end, rule.tok, bold: rule.bold, italic: rule.italic));
            break;
          }
        }
      }
      pos = m.end > pos ? m.end : pos + 1;
    }
  }
}

class _G {
  const _G(this.tok, {this.bold = false, this.italic = false, this.ident = false});
  final Tok? tok;
  final bool bold;
  final bool italic;
  final bool ident;
}
