import 'package:flutter/material.dart';

import 'language.dart';
import 'languages.dart';
import 'syntax.dart';
import 'tokens.dart';

/// Dosya diline göre renklendiren TextEditingController.
/// Tek dosyada birden fazla dil olabilir (PHP + HTML + JS + CSS, ASP.NET + C# …).
class SyntaxController extends TextEditingController {
  SyntaxController({super.text, required this.colors, required this.language, this.fontSize = 14});

  Map<Tok, Color> colors;
  LanguageDef language;
  double fontSize;

  // Aynı metin tekrar çizilirse renklendirme yeniden hesaplanmaz.
  String? _cacheText;
  String? _cacheLang;
  List<TokSpan> _cacheSpans = const [];

  TextStyle _style(TokSpan s) => TextStyle(
        color: colors[s.tok],
        fontWeight: s.bold ? FontWeight.w600 : null,
        fontStyle: s.italic ? FontStyle.italic : null,
      );

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final base = (style ?? const TextStyle()).copyWith(
      color: colors[Tok.plain],
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Courier New', 'monospace'],
      fontSize: fontSize,
      height: 1.4,
    );
    final src = text;
    if (src != _cacheText || language.id != _cacheLang) {
      _cacheSpans = Syntax.highlight(src, language);
      _cacheText = src;
      _cacheLang = language.id;
    }
    final children = <TextSpan>[];
    var pos = 0;
    for (final s in _cacheSpans) {
      if (s.start < pos || s.end > src.length) continue; // güvenlik
      if (s.start > pos) children.add(TextSpan(text: src.substring(pos, s.start)));
      children.add(TextSpan(text: src.substring(s.start, s.end), style: s.tok == null ? null : _style(s)));
      pos = s.end;
    }
    if (pos < src.length) children.add(TextSpan(text: src.substring(pos)));
    return TextSpan(style: base, children: children);
  }

  /// Ayarlar ekranındaki önizleme için kolay kurucu.
  static SyntaxController preview(String text, String languageId, Map<Tok, Color> colors, double fontSize) =>
      SyntaxController(text: text, colors: colors, language: Languages.byId(languageId), fontSize: fontSize);
}
