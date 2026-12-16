import 'language.dart';
import 'languages.dart';
import 'libraries.dart';
import 'syntax.dart';

/// Tamamlama önerisi. [insert] içinde `§` imlecin duracağı yerdir.
class Suggestion {
  Suggestion(this.label, this.insert, this.kind, {this.detail});
  final String label;
  final String insert;
  final String kind; // kw, fn, var, cls, snip, member, tag, attr, css, lib, word
  final String? detail;
}

class CompletionResult {
  CompletionResult(this.prefix, this.start, this.items, this.language);
  final String prefix;
  final int start;
  final List<Suggestion> items;
  final LanguageDef language;

  static final empty = CompletionResult('', 0, const [], Languages.plain);
}

/// İmleç konumundaki dile ve algılanan kütüphanelere göre öneri üretir.
class CompletionEngine {
  String? _wordsFor;
  Set<String> _docWords = const {};
  final Map<String, RegExp> _wordRe = {};

  static final _phpVar = RegExp(r'\$[A-Za-z_\x80-￿][\w\x80-￿]*');

  CompletionResult complete(String text, int offset, LanguageDef fileLang, List<LibraryDef> libs) {
    if (offset < 0 || offset > text.length) return CompletionResult.empty;
    final region = Syntax.regionAt(text, offset, fileLang);
    final lang = region.lang;

    // Ön ek: imleçten geriye doğru kelime karakterleri
    final wc = _wordRe.putIfAbsent(lang.wordChars, () => RegExp(lang.wordChars));
    var start = offset;
    while (start > region.start && wc.hasMatch(text[start - 1])) {
      start--;
    }
    final prefix = text.substring(start, offset);
    final before = text.substring(region.start, start);

    final out = <Suggestion>[];
    final seen = <String>{};
    final low = prefix.toLowerCase();
    void add(String label, String insert, String kind, {String? detail}) {
      if (label.isEmpty || label == prefix || seen.contains(label)) return;
      if (low.isNotEmpty && !label.toLowerCase().startsWith(low)) return;
      seen.add(label);
      out.add(Suggestion(label, insert, kind, detail: detail));
    }

    final appLibs = libs.where((l) => l.appliesTo(lang)).toList();

    if (lang.markup) {
      _markup(text, offset, start, prefix, region, lang, appLibs, add);
    } else if (lang.id == 'css' || lang.id == 'scss') {
      _css(text, start, prefix, region, lang, appLibs, add);
    } else {
      final obj = _objectBefore(before);
      if (obj != null) {
        _members(obj, lang, appLibs, add);
        if (prefix.isEmpty && out.isEmpty) return CompletionResult.empty;
      } else {
        final dollar = prefix.startsWith(r'$');
        if (prefix.length < (dollar ? 1 : 2)) return CompletionResult.empty;
        if (lang.id == 'phpcode' && dollar) {
          for (final g in phpSuperGlobals) {
            add(g, g, 'var');
          }
          for (final v in _phpVar.allMatches(text)) {
            if (v.end == offset) continue;
            add(v.group(0)!, v.group(0)!, 'var');
          }
        } else {
          _code(lang, appLibs, add);
        }
      }
      // Belgede geçen kelimeler (değişken / fonksiyon adları)
      if (prefix.length >= 2) {
        for (final w in _documentWords(text, lang)) {
          if (w.length > prefix.length) add(w, w, 'word');
        }
      }
    }

    if (out.isEmpty) return CompletionResult.empty;
    const order = {'member': 0, 'snip': 1, 'var': 2, 'lib': 3, 'tag': 3, 'attr': 3, 'css': 3, 'kw': 4, 'fn': 5, 'cls': 6, 'word': 7};
    out.sort((a, b) {
      final exactA = a.label.startsWith(prefix) ? 0 : 1;
      final exactB = b.label.startsWith(prefix) ? 0 : 1;
      if (exactA != exactB) return exactA - exactB;
      final ka = order[a.kind] ?? 5;
      final kb = order[b.kind] ?? 5;
      if (ka != kb) return ka - kb;
      return a.label.length.compareTo(b.label.length);
    });
    return CompletionResult(prefix, start, out.take(50).toList(), lang);
  }

  // ---------------------------------------------------------------- kod

  void _code(LanguageDef lang, List<LibraryDef> libs, _Add add) {
    lang.snippets.forEach((k, v) => add(k, v, 'snip'));
    for (final lib in libs) {
      lib.snippets.forEach((k, v) => add(k, v, 'snip', detail: lib.name));
    }
    for (final k in lang.keywords) {
      add(k, k, 'kw');
    }
    for (final t in lang.types) {
      add(t, t, 'kw');
    }
    for (final c in lang.constants) {
      add(c, c, 'kw');
    }
    for (final f in lang.functions) {
      add(f, '$f(§)', 'fn');
    }
    for (final c in lang.classes) {
      add(c, c, 'cls');
    }
    for (final lib in libs) {
      for (final w in lib.words) {
        add(w, w, 'lib', detail: lib.name);
      }
      for (final c in lib.classes) {
        add(c, c, 'cls', detail: lib.name);
      }
      // Kütüphanenin nesneleri (ör. Route, DB, axios) de önerilir
      for (final k in lib.members.keys) {
        if (k != '*' && !k.contains('(') && !k.contains('.')) add(k, k, 'lib', detail: lib.name);
      }
    }
    for (final k in lang.members.keys) {
      if (k != '*' && !k.contains('.')) add(k, k, 'cls');
    }
  }

  /// `nesne.` / `nesne->` / `Sinif::` / `$(...)."` öncesindeki nesne adını bulur.
  static String? _objectBefore(String before) {
    var s = before;
    String? sep;
    for (final op in ['?.', '->', '::', '.']) {
      if (s.endsWith(op)) {
        sep = op;
        break;
      }
    }
    if (sep == null) return null;
    s = s.substring(0, s.length - sep.length);
    // Çağrı sonucu: foo(...).  →  foo()
    if (s.endsWith(')')) {
      var depth = 0;
      var i = s.length - 1;
      for (; i >= 0; i--) {
        if (s[i] == ')') depth++;
        if (s[i] == '(') {
          depth--;
          if (depth == 0) break;
        }
      }
      if (i <= 0) return '*';
      final head = RegExp(r'[\w$.]+$').firstMatch(s.substring(0, i));
      if (head == null) return '*';
      final name = head.group(0)!;
      return '${name.split('.').last}()';
    }
    final m = RegExp(r'[\w$]+(?:\.[\w$]+)*$').firstMatch(s);
    if (m == null) return '*';
    return m.group(0)!;
  }

  void _members(String obj, LanguageDef lang, List<LibraryDef> libs, _Add add) {
    final keys = <String>[obj];
    final parts = obj.split('.');
    if (parts.length > 1) keys.add(parts.last);
    var found = false;

    void fromMap(Map<String, List<String>> m, String kind, {String? detail}) {
      for (final k in keys) {
        final list = m[k] ?? (lang.caseInsensitive ? m[k.toLowerCase()] : null);
        if (list != null) {
          found = true;
          for (final w in list) {
            add(w, w, kind, detail: detail);
          }
        }
      }
    }

    fromMap(lang.members, 'member');
    for (final lib in libs) {
      fromMap(lib.members, 'member', detail: lib.name);
    }
    // jQuery: $('...').xxx
    if (obj == r'$()' || obj == 'jQuery()') {
      for (final lib in libs) {
        final l = lib.members[r'$()'];
        if (l != null) {
          found = true;
          for (final w in l) {
            add(w, '$w(§)', 'member', detail: lib.name);
          }
        }
      }
    }
    // Bilinmeyen nesne: genel üyeler
    if (!found) {
      for (final w in lang.members['*'] ?? const <String>[]) {
        add(w, w, 'member');
      }
      for (final lib in libs) {
        for (final w in lib.members['*'] ?? const <String>[]) {
          add(w, w, 'member', detail: lib.name);
        }
      }
    }
  }

  // ---------------------------------------------------------------- HTML

  static final _tagOpenBefore = RegExp(r'<(/?)$');
  static final _insideTag = RegExp(r'<[A-Za-z][\w:-]*(?:\s+[^<>]*)?$');
  static final _classAttr = RegExp(r'''class(?:Name)?\s*=\s*["'][^"']*$''');
  static final _attrValue = RegExp(r'''=\s*["'][^"']*$''');

  void _markup(String text, int offset, int start, String prefix, Region region, LanguageDef lang,
      List<LibraryDef> libs, _Add add) {
    final lineStart = start > 0 ? text.lastIndexOf('\n', start - 1) + 1 : 0;
    final from = lineStart > region.start ? lineStart : region.start;
    // Satırın başından değil, son 2000 karakterden bak (çok satırlı etiketler için)
    final ctxStart = start - 2000 < region.start ? region.start : start - 2000;
    final before = text.substring(ctxStart, start);
    final lineBefore = text.substring(from, start);

    final t = _tagOpenBefore.firstMatch(lineBefore);
    if (t != null) {
      final closing = t.group(1) == '/';
      for (final tag in htmlTags) {
        if (closing) {
          add(tag, '$tag>', 'tag');
        } else if (htmlVoidTags.contains(tag)) {
          add(tag, '$tag §>', 'tag');
        } else {
          add(tag, '$tag>§</$tag>', 'tag');
        }
      }
      for (final lib in libs) {
        for (final w in lib.words) {
          if (RegExp(r'^[A-Z]').hasMatch(w)) add(w, '$w §/>', 'tag', detail: lib.name);
        }
      }
      return;
    }

    if (_insideTag.hasMatch(before)) {
      if (_classAttr.hasMatch(before)) {
        if (prefix.isEmpty) return;
        for (final lib in libs) {
          for (final c in lib.cssClasses) {
            add(c, c, 'css', detail: lib.name);
          }
        }
        for (final c in _documentCssClasses(text)) {
          add(c, c, 'css');
        }
        return;
      }
      if (_attrValue.hasMatch(before)) return;
      if (prefix.isEmpty) return;
      for (final a in htmlAttributes) {
        add(a, a.endsWith('-') ? a : '$a="§"', 'attr');
      }
      for (final lib in libs) {
        for (final w in lib.words) {
          if (w.contains('-') || w.startsWith('*') || w.startsWith('[')) add(w, '$w="§"', 'attr', detail: lib.name);
        }
      }
      return;
    }

    if (prefix.length < 2) return;
    lang.snippets.forEach((k, v) => add(k, v, 'snip'));
    Languages.byId('html').snippets.forEach((k, v) => add(k, v, 'snip'));
    final host = region.host;
    if (host != null && host.id != lang.id) host.snippets.forEach((k, v) => add(k, v, 'snip'));
    for (final lib in libs) {
      lib.snippets.forEach((k, v) {
        if (v.trimLeft().startsWith('<')) add(k, v, 'snip', detail: lib.name);
      });
    }
    for (final tag in htmlTags) {
      add(tag, htmlVoidTags.contains(tag) ? '<$tag §>' : '<$tag>§</$tag>', 'tag');
    }
  }

  // ---------------------------------------------------------------- CSS

  void _css(String text, int start, String prefix, Region region, LanguageDef lang, List<LibraryDef> libs,
      _Add add) {
    final before = text.substring(region.start, start);
    final lastOpen = before.lastIndexOf('{');
    final lastClose = before.lastIndexOf('}');
    final inBlock = lastOpen > lastClose;
    if (!inBlock) {
      if (prefix.length < 2) return;
      lang.snippets.forEach((k, v) => add(k, v, 'snip'));
      for (final tag in htmlTags) {
        add(tag, tag, 'tag');
      }
      return;
    }
    final declStart = [before.lastIndexOf(';'), lastOpen].reduce((a, b) => a > b ? a : b) + 1;
    final decl = before.substring(declStart);
    final colon = decl.indexOf(':');
    if (colon >= 0) {
      // Değer
      final prop = decl.substring(0, colon).trim();
      for (final v in cssValueMap[prop] ?? const <String>[]) {
        add(v, v, 'kw');
      }
      for (final v in cssValueMap['*']!) {
        add(v.replaceAll('§', ''), v, 'fn');
      }
      for (final v in lang.constants) {
        if (prefix.isNotEmpty) add(v, v, 'kw');
      }
      return;
    }
    if (prefix.isEmpty) return;
    for (final p in cssProperties) {
      add(p, '$p: §;', 'kw');
    }
    lang.snippets.forEach((k, v) => add(k, v, 'snip'));
    for (final lib in libs) {
      if (lib.id == 'tailwind') {
        for (final c in lib.cssClasses) {
          add(c, c, 'css', detail: lib.name);
        }
      }
    }
  }

  // ---------------------------------------------------------------- yardımcılar

  Iterable<String> _documentWords(String text, LanguageDef lang) {
    final key = '${lang.id}:${text.length}:${text.hashCode}';
    if (_wordsFor != key) {
      _wordsFor = key;
      final src = text.length > 200000 ? text.substring(0, 200000) : text;
      final re = RegExp(r'[A-Za-z_][\w]{2,40}');
      final set = <String>{};
      for (final m in re.allMatches(src)) {
        set.add(m.group(0)!);
        if (set.length > 3000) break;
      }
      _docWords = set;
    }
    return _docWords;
  }

  static final _cssClassDef = RegExp(r'\.([A-Za-z_-][\w-]*)\s*[{,:>+~\s]');

  Iterable<String> _documentCssClasses(String text) sync* {
    final seen = <String>{};
    for (final m in _cssClassDef.allMatches(text)) {
      final c = m.group(1)!;
      if (seen.add(c)) yield c;
    }
  }
}

typedef _Add = void Function(String label, String insert, String kind, {String? detail});
