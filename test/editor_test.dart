import 'package:codedog/editor/completion.dart';
import 'package:codedog/editor/languages.dart';
import 'package:codedog/editor/libraries.dart';
import 'package:codedog/editor/syntax.dart';
import 'package:codedog/editor/tokens.dart';
import 'package:codedog/models/ssh_profile.dart';
import 'package:flutter_test/flutter_test.dart';

String tokText(String src, TokSpan s) => src.substring(s.start, s.end);

void main() {
  group('Dil algılama', () {
    test('uzantıya göre', () {
      expect(Languages.detect('index.php').id, 'php');
      expect(Languages.detect('welcome.blade.php').id, 'blade');
      expect(Languages.detect('Default.aspx').id, 'aspnet');
      expect(Languages.detect('Index.cshtml').id, 'razor');
      expect(Languages.detect('default.asp').id, 'asp');
      expect(Languages.detect('HomeController.cs').id, 'csharp');
      expect(Languages.detect('Main.java').id, 'java');
      expect(Languages.detect('index.jsp').id, 'jsp');
      expect(Languages.detect('app.js').id, 'javascript');
      expect(Languages.detect('app.ts').id, 'typescript');
      expect(Languages.detect('style.scss').id, 'scss');
      expect(Languages.detect('show.html.erb').id, 'erb');
      expect(Languages.detect('.htaccess').id, 'config');
      expect(Languages.detect('Web.config').id, 'xml');
    });

    test('içeriğe göre', () {
      expect(Languages.detect('dosya', '<?php echo 1;').id, 'php');
      expect(Languages.detect('dosya', '#!/bin/bash\necho hi').id, 'shell');
      expect(Languages.detect('dosya', '<%@ Page Language="C#" %>').id, 'aspnet');
    });

    test('menüde gizli diller yok', () {
      expect(Languages.menu.any((l) => l.hidden), isFalse);
      expect(Languages.menu.length, greaterThan(25));
    });
  });

  group('Bölgeler', () {
    test('PHP + HTML + CSS + JS', () {
      const src = '<style>.a{color:red}</style><?php echo \$x; ?><script>let a = 1;</script>';
      final rs = Syntax.regions(src, Languages.byId('php'));
      final ids = rs.where((r) => !r.delimiter).map((r) => r.lang.id).toList();
      expect(ids, containsAllInOrder(['html', 'css', 'html', 'phpcode', 'html', 'javascript', 'html']));
    });

    test('?> metin içindeyse PHP bloğunu bitirmez', () {
      const src = '<?php echo "a ?> b"; ?>';
      final code = Syntax.regions(src, Languages.byId('php')).firstWhere((r) => r.lang.id == 'phpcode');
      expect(src.substring(code.start, code.end), ' echo "a ?> b"; ');
    });

    test('ASP.NET: Language="VB" ise VB.NET', () {
      const src = '<%@ Page Language="VB" %><% Dim a As String %>';
      final rs = Syntax.regions(src, Languages.byId('aspnet'));
      expect(rs.any((r) => r.lang.id == 'vbnet'), isTrue);
    });

    test('Razor: iç içe süslü parantez', () {
      const src = '@{ var x = new { a = 1 }; }<p>@Model.Name</p>';
      final rs = Syntax.regions(src, Languages.byId('razor'));
      final cs = rs.firstWhere((r) => r.lang.id == 'csharp');
      expect(src.substring(cs.start, cs.end), ' var x = new { a = 1 }; ');
    });

    test('runat=server betiği sunucu dilinde', () {
      const src = '<script runat="server">void Page_Load() {}</script>';
      final rs = Syntax.regions(src, Languages.byId('aspnet'));
      expect(rs.any((r) => r.lang.id == 'csharp'), isTrue);
    });
  });

  group('Renklendirme', () {
    test('PHP değişken, anahtar kelime, metin', () {
      const src = '<?php if (\$a) { echo "x"; } // y';
      final spans = Syntax.highlight(src, Languages.byId('php'));
      Tok? at(String word) => spans.firstWhere((s) => tokText(src, s) == word).tok;
      expect(at('\$a'), Tok.variable);
      expect(at('if'), Tok.keyword);
      expect(at('"x"'), Tok.string);
      expect(at('// y'), Tok.comment);
    });

    test('C# tür ve öznitelik', () {
      const src = '[HttpGet]\npublic IActionResult Index() { string s = null; }';
      final spans = Syntax.highlight(src, Languages.byId('csharp'));
      Tok? at(String word) => spans.firstWhere((s) => tokText(src, s) == word).tok;
      expect(at('[HttpGet]'), Tok.tag);
      expect(at('string'), Tok.type);
      expect(at('IActionResult'), Tok.type);
      expect(at('null'), Tok.constant);
    });

    test('VBScript büyük/küçük harf duyarsız + tek tırnak yorumu', () {
      const src = "DIM x ' yorum";
      final spans = Syntax.highlight(src, Languages.byId('vbscript'));
      expect(spans.first.tok, Tok.keyword);
      expect(spans.last.tok, Tok.comment);
    });

    test('parçalar sıralı ve çakışmasız', () {
      const src = '<html><?php \$a = [1,2]; ?><% x %><script>/* c */ let s = `t`;</script></html>';
      for (final id in ['php', 'html', 'asp', 'aspnet', 'jsp', 'razor', 'vue', 'twig', 'erb']) {
        var last = 0;
        for (final s in Syntax.highlight(src, Languages.byId(id))) {
          expect(s.start, greaterThanOrEqualTo(last), reason: id);
          expect(s.end, greaterThan(s.start), reason: id);
          last = s.end;
        }
      }
    });

    test('tüm diller boş ve kısa metinde çökmez', () {
      for (final l in Languages.all) {
        expect(() => Syntax.highlight('', l), returnsNormally, reason: l.id);
        expect(() => Syntax.highlight('a "b\' <c> \$d {e} // f', l), returnsNormally, reason: l.id);
      }
    });
  });

  group('Kütüphane algılama', () {
    test('jQuery, Bootstrap, Laravel', () {
      final libs = Libraries.detect(
          '<link href="bootstrap.min.css"><script src="jquery-3.7.1.min.js"></script><?php use Illuminate\\Support\\Facades\\Route;');
      final ids = libs.map((l) => l.id).toSet();
      expect(ids, containsAll(['jquery', 'bootstrap', 'laravel']));
    });

    test('ASP.NET Core + LINQ', () {
      final ids = Libraries.detect('using System.Linq;\nusing Microsoft.AspNetCore.Mvc;').map((l) => l.id).toSet();
      expect(ids, containsAll(['linq', 'aspnetcore']));
    });
  });

  group('Tamamlama', () {
    final engine = CompletionEngine();

    List<String> labels(String text, String lang, [List<LibraryDef> libs = const []]) =>
        engine.complete(text, text.length, Languages.byId(lang), libs).items.map((e) => e.label).toList();

    test('PHP fonksiyon ve süper global', () {
      expect(labels('<?php str_rep', 'php'), contains('str_replace'));
      expect(labels('<?php \$_PO', 'php'), contains(r'$_POST'));
    });

    test('HTML etiketi ve özniteliği', () {
      expect(labels('<di', 'html'), contains('div'));
      expect(labels('<a hr', 'html'), contains('href'));
    });

    test('PHP dosyasında <script> içinde JS üyeleri', () {
      expect(labels('<?php ?><script>console.lo', 'php'), contains('log'));
    });

    test('kütüphane üyeleri: jQuery ve Laravel', () {
      final libs = Libraries.detect('jquery.min.js use Illuminate\\Http;');
      expect(labels(r"<script>$('#a').fadeI", 'html', libs), contains('fadeIn'));
      expect(labels('<?php Route::ge', 'php', libs), contains('get'));
    });

    test('Bootstrap sınıfları class="" içinde', () {
      final libs = Libraries.detect('bootstrap.min.css');
      expect(labels('<button class="btn btn-pri', 'html', libs), contains('btn-primary'));
    });

    test('CSS özellik ve değer', () {
      expect(labels('.a { disp', 'css'), contains('display'));
      expect(labels('.a { display: fl', 'css'), contains('flex'));
    });

    test('C# Console ve ASP klasik Response', () {
      expect(labels('Console.Wr', 'csharp'), contains('WriteLine'));
      expect(labels('<% Response.Re', 'asp'), contains('Redirect'));
    });
  });

  test('SshProfile JSON', () {
    final p = SshProfile(id: '1', name: 'Web', host: 'example.com', user: 'root', auth: SshAuth.key, privateKey: 'k');
    final back = SshProfile.fromJson(p.toJson());
    expect(back.auth, SshAuth.key);
    expect(back.port, 22);
    expect(back.commands, isNotEmpty);
  });
}
