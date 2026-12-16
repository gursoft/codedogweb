import 'tokens.dart';

/// Kod parçacığında imlecin duracağı yeri gösteren işaret.
const cursorMark = '§';

/// Dile özel ek renklendirme kuralı (ör. PHP `$degisken`, Java `@Override`).
/// [pattern] yalnızca yakalamayan grup `(?:...)` kullanmalıdır.
class Rule {
  const Rule(this.pattern, this.tok, {this.bold = false, this.italic = false});
  final String pattern;
  final Tok tok;
  final bool bold;
  final bool italic;
}

/// HTML içine gömülü sunucu kodu bloğu: `<?php ... ?>`, `<% ... %>`, `@{ ... }`, `{{ ... }}`.
class ServerBlock {
  const ServerBlock(this.open, this.close, this.lang, {this.braces = false, this.inScripts = true});

  /// Açılış için düzenli ifade (yakalamayan gruplarla).
  final String open;

  /// Kapanış metni (braces = true ise kullanılmaz, eşleşen `}` aranır).
  final String close;

  /// İçerideki kodun dil kimliği.
  final String lang;
  final bool braces;

  /// `<script>` / `<style>` içinde de aransın mı? (PHP: evet, Vue/Svelte: hayır)
  final bool inScripts;
}

/// Bir dilin renklendirme ve tamamlama tanımı.
class LanguageDef {
  const LanguageDef({
    required this.id,
    required this.name,
    this.extensions = const [],
    this.hidden = false,
    this.lineComments = const [],
    this.blockComments = const [],
    this.strings = const [dqString, sqString],
    this.quoteChars = '"\'',
    this.rules = const [],
    this.keywords = const {},
    this.types = const {},
    this.constants = const {},
    this.functions = const [],
    this.classes = const [],
    this.members = const {},
    this.snippets = const {},
    this.caseInsensitive = false,
    this.capitalizedTypes = false,
    this.wordChars = r'[\w$]',
    this.markup = false,
    this.markupLang = 'html',
    this.markupRules = const [],
    this.embedsScripts = true,
    this.serverLang,
    this.serverBlocks = const [],
    this.langSwitch = const [],
    this.symbols = const [],
    this.starter = '',
  });

  final String id;
  final String name;

  /// Küçük harf uzantılar (nokta olmadan). `blade.php` gibi çok parçalı uzantılar da olabilir.
  final List<String> extensions;

  /// Menüde gösterilmeyen yardımcı diller (ör. yalnızca `<?php ?>` içi).
  final bool hidden;

  final List<String> lineComments; // ham regex parçaları
  final List<(String, String)> blockComments; // düz metin çiftleri
  final List<String> strings; // ham regex parçaları
  final String quoteChars; // kapanış ararken atlanacak tırnaklar
  final List<Rule> rules;

  final Set<String> keywords;
  final Set<String> types;
  final Set<String> constants;
  final List<String> functions;
  final List<String> classes;

  /// Nesne → üyeler. `*` anahtarı: nesne bilinmiyorsa önerilecek genel üyeler.
  final Map<String, List<String>> members;
  final Map<String, String> snippets;

  final bool caseInsensitive;

  /// Büyük harfle başlayan tanımlayıcılar tür rengi alsın (Java, C#, TS…).
  final bool capitalizedTypes;

  /// Kelime karakteri (tamamlama ön eki için tek karakterlik regex).
  final String wordChars;

  /// Dosyanın tabanı HTML/XML işaretleme mi?
  final bool markup;
  final String markupLang;

  /// İşaretleme metnine eklenen kurallar (Razor `@Model`, Blade `@if`, JSP `${}`).
  final List<Rule> markupRules;
  final bool embedsScripts;

  /// `<script runat="server">` içindeki dil.
  final String? serverLang;
  final List<ServerBlock> serverBlocks;

  /// Belge bu regex'e uyarsa [serverLang] yerine verilen dil kullanılır
  /// (ör. ASP.NET `Language="VB"`).
  final List<(String, String)> langSwitch;

  final List<String> symbols;

  /// Yeni dosya oluşturulunca yazılacak başlangıç metni.
  final String starter;

  bool get isTemplate => markup && serverBlocks.isNotEmpty;
}

// Ortak parçalar
const dqString = r'"(?:\\[\s\S]|[^"\\\n])*"?';
const sqString = r"'(?:\\[\s\S]|[^'\\\n])*'?";
const btString = r'`(?:\\[\s\S]|[^`\\])*`?';
const tripleDq = r'"""[\s\S]*?(?:"""|$)';
const tripleSq = r"'''[\s\S]*?(?:'''|$)";
const cBlock = [('/*', '*/')];
const cLine = [r'//'];
const hashLine = [r'#'];
