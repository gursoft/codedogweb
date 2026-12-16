# CodeDog Web Developer 🐶

![CodeDog](assets/logo/codedog_logo_full.jpg)

CodeDog Web Developer, Android ve iOS için **tek kod tabanıyla (Flutter)** yazılmış bir **çok dilli web kod editörü + FTP istemcisi + SSH terminali**dir.
Proje Android Studio ile açılır; aynı koddan hem Android (APK/AAB) hem iOS (IPA) çıktısı alınır.

## Özellikler

| Özellik | Nerede |
|---|---|
| **Çok dilli editör**: PHP, HTML, CSS/SCSS/Less, JavaScript, TypeScript, JSON, **ASP (Classic/VBScript)**, **ASP.NET Web Forms (aspx/ascx/master)**, **ASP.NET Razor (cshtml/razor)**, **C#**, **VB.NET**, **Java**, **JSP**, Kotlin, Python, Ruby/ERB, Node.js/EJS, Perl/CGI, Go, ColdFusion, Vue, Svelte, Laravel Blade, Twig/Jinja/Liquid, Handlebars, SQL, YAML, .htaccess/.env/nginx, Shell, Markdown, XML, Dart, C/C++ | `lib/editor/languages.dart` |
| **Otomatik dil algılama** (uzantı + içerik), editörden elle değiştirme | `Languages.detect`, Editör → ⋮ → Dil |
| **İç içe diller**: tek dosyada HTML + `<?php ?>` + `<script>` + `<style>`; `<% %>` (ASP / ASP.NET / JSP / ERB / EJS), Razor `@{ }`, `{{ }}` şablonları, `<script runat="server">`, `Language="VB"` geçişi | `lib/editor/syntax.dart` |
| **Kütüphane algılama**: jQuery, React, Vue, Angular, Express/Node, Axios, Lodash, Chart.js, Bootstrap, Tailwind, Font Awesome, Laravel, WordPress, Symfony, ASP.NET Core MVC/Web API, LINQ, Entity Framework Core, ADO.NET, Servlet/JSP, Spring Boot, JDBC, Flask, Django, Rails | `lib/editor/libraries.dart`, Editör → ⋮ → Algılanan kütüphaneler |
| **Otomatik tamamlama**: anahtar kelime, fonksiyon, sınıf, nesne üyeleri (`console.`, `$this->`, `Route::`, `Response.`, `$('#id').`), HTML etiket/öznitelik, `class=""` içinde Bootstrap/Tailwind sınıfları, CSS özellik/değer, kod parçacıkları, belgedeki kelimeler | `lib/editor/completion.dart` |
| **SSH / Terminal** (alt menüde ayrı sekme): sunucuyu komut satırından yönetme, şifre veya özel anahtar (OpenSSH/PEM, parolalı), sunucu parmak izi doğrulama, hızlı komutlar, Esc/Tab/Ctrl/ok tuş çubuğu, kopyala/yapıştır, açık oturumlar | `lib/screens/ssh_screen.dart`, `terminal_screen.dart`, `lib/services/ssh_service.dart` |
| FTP sunucusundan tek dokunuşla SSH terminali (bilgiler ön doldurulur) | Sunucular → ⋮ → SSH terminali aç |
| Birden fazla FTP / FTPS / FTPES sunucusu | `lib/screens/servers_screen.dart`, `profile_edit_screen.dart` |
| FTP ve SSH bilgileri şifreli saklanır (Android Keystore + EncryptedSharedPreferences, iOS Keychain) | `lib/services/secure_store.dart` |
| Renk ayarları (açık ve koyu tema için ayrı ayrı, canlı önizlemeli) | Ayarlar → Renk ayarları |
| Satır numarası, otomatik girinti, geri al / yinele, bul, dile göre mobil sembol çubuğu | `code_editor.dart`, `editor_screen.dart` |
| Klasörleri içerikleriyle birlikte yükleme ve indirme (özyinelemeli) | `lib/services/ftp_service.dart` |
| Telefondaki dosya ve klasörleri seçip FTP ile gönderme | Telefon sekmesi → uzun bas → ☁️ |
| Dosya türüne göre global ikonlar | `lib/widgets/common.dart` (`file_icon` paketi) |
| Açık / koyu / sistem teması, Türkçe / İngilizce | Ayarlar |

Alt menü: **Sunucular (FTP) · SSH · Telefon · Ayarlar**

Uygulama kimliği: **`com.gursoft.codedogweb`** (Android `applicationId` ve iOS bundle id). Eski CodeDog uygulamasından (`com.gursoft.codedog`) ayrı bir uygulamadır; ikisi aynı telefona yan yana kurulabilir. Kimliği `setup.sh` içindeki `APP_ID` belirler.

## Android Studio ile açma

1. Android Studio → **Settings → Plugins** → **Flutter** eklentisini kurun (Dart da birlikte gelir).
2. Flutter SDK 3.24 veya üstü kurulu olsun (`flutter doctor`).
3. Projeyi bir kez hazırlayın (platform klasörleri, izinler, ikonlar):
   ```bash
   cd codedog
   ./setup.sh
   ```
   Windows'ta Git Bash ile çalıştırın veya adımları elle yapın: `flutter create --org com.gursoft --project-name codedog --platforms android,ios .` ardından `platform_overrides/android/AndroidManifest.xml` dosyasını `android/app/src/main/` içine kopyalayın ve `android/app/build.gradle.kts` içindeki `applicationId` değerini `"com.gursoft.codedogweb"` yapın.
4. Android Studio → **File → Open** → `codedog` klasörü. Üstteki cihaz menüsünden emülatör / telefon seçip ▶ **Run** (`lib/main.dart`).
5. Çıktılar:
   - Android: **Build → Flutter → Build APK** veya `flutter build apk --release --no-tree-shake-icons` / `flutter build appbundle --no-tree-shake-icons`
   - iOS (macOS + Xcode gerekir): `flutter build ipa --no-tree-shake-icons` veya Android Studio'da iOS Simulator seçip ▶
   - Mac yoksa: `main` dalına gönderilen her commit'te GitHub Actions hem APK hem iOS derlemesini yapar (`.github/workflows/build.yml`).

## Komut satırından kurulum

Gerekli: Flutter 3.24 veya üstü. iOS için ayrıca macOS ve Xcode.

```bash
cd codedog
./setup.sh        # platform klasörleri, izinler, ikonlar, paketler
flutter run       # bağlı telefonda / emülatörde çalıştırır
```

`setup.sh` şunları yapar:
1. `flutter create` ile `android/` ve `ios/` klasörlerini oluşturur (`lib/` klasörüne dokunmaz).
2. Android izinlerini kopyalar (`platform_overrides/android/AndroidManifest.xml`).
3. Android `minSdk` değerini 23 yapar.
4. macOS'ta iOS `Info.plist` dosyasına şu ayarları ekler: uygulama adı, Dosyalar uygulamasında görünme, yerel ağ izni metni, TR/EN dilleri.
5. `flutter pub get` komutunu çalıştırır ve logodan uygulama ikonlarını üretir.

Yayın paketi: `flutter build apk --release --no-tree-shake-icons` / `flutter build ipa --no-tree-shake-icons` (`file_icon` paketi yüzünden `--no-tree-shake-icons` gerekli).

## Kullanım

- **Sunucular**: `+` ile sunucu ekleyin. Kaydetmeden önce "Bağlantıyı test et" düğmesini kullanabilirsiniz. Sunucuya dokunarak dosyalarını gezin.
  - PHP / metin dosyasına dokununca dosya editörde açılır. 💾 düğmesi dosyayı doğrudan sunucuya kaydeder.
  - Bir öğeye uzun basınca çoklu seçim açılır. Seçilen dosya ve klasörler indirilebilir veya silinebilir.
  - "Yükle" düğmesinin üç seçeneği vardır: dosya seçmek, telefondan klasör seçmek veya çalışma alanından seçmek.
- **SSH**: Alt menüdeki SSH sekmesinden `+` ile sunucu ekleyin (şifre veya özel anahtar). Dokununca terminal açılır.
  - ⚡ düğmesi: hızlı komutlar (dokun = çalıştır, uzun bas = yalnızca yaz). Listeyi sunucu ayarlarından düzenleyebilirsiniz.
  - Alt tuş çubuğu: Esc, Tab, Ctrl (^C, ^D, ^Z, ^L, nano için ^O/^X …), ok tuşları, Home/End, PgUp/PgDn ve sık semboller.
  - Ekrandan çıkınca oturum kapanmaz; SSH sekmesinde "Açık oturumlar" altında görünür.
- **Editör**: Dil, dosya uzantısından otomatik seçilir. Başlığın altında dil ve algılanan kütüphaneler görünür. ⋮ menüsünden dili değiştirebilir, kütüphane listesini görebilirsiniz.
- **Telefon**: CodeDog çalışma alanı. ⋮ → "Telefondan klasör aç" ile başka bir klasör açabilirsiniz.
  - Uzun basıp birden fazla dosya veya klasör seçin. ☁️ → sunucu seç → hedef klasöre girin → **Buraya yükle**.
  - İndirilenler `Çalışma alanı/Downloads/<sunucu adı>/` klasörüne kaydedilir.
  - iOS'ta çalışma alanı **Dosyalar** uygulamasında "CodeDog" adıyla görünür. Klasörleri oraya sürükleyerek de ekleyebilirsiniz.

## Notlar

- **Android 11+**: Telefonun genel klasörlerini okumak için "Tüm dosyalara erişim" (`MANAGE_EXTERNAL_STORAGE`) izni istenir. Google Play bu izin için gerekçe formu ister. Yalnızca çalışma alanını kullanacaksanız izni manifest dosyasından kaldırabilirsiniz.
- **iOS**: Sistem, seçilen klasöre geçici erişim verir. Kalıcı çalışma için klasörü CodeDog çalışma alanına kopyalamak en güvenli yoldur.
- **FTP motoru**: `ftpconnect` paketi pasif modda çalışır. Pakete erişen tek dosya `lib/services/ftp_service.dart` dosyasıdır. Paket sürümü değişirse yalnızca bu dosyanın güncellenmesi yeterlidir.
- **Çok büyük dosyalar** (yaklaşık 1 MB üstü), her tuşta yeniden renklendirildiği için editörde yavaş açılabilir.
- **SSH**: `dartssh2` (saf Dart, Android + iOS aynı kod) ve `xterm` paketleri kullanılır. Pakete erişen tek dosya `lib/services/ssh_service.dart` dosyasıdır. `xterm`, yeni Flutter sürümleriyle uyum için GitHub'daki sabit bir commit'ten alınır (`pubspec.yaml`).
- **SSH güvenliği**: İlk bağlantıda sunucunun SHA256 parmak izi gösterilir ve onaylanırsa kaydedilir. Anahtar sonradan değişirse kırmızı uyarı çıkar (araya girme saldırısına karşı).
- **iOS'ta SSH**: Uygulama arka plana alındığında iOS ağ bağlantısını bir süre sonra keser; açık oturum "Yeniden bağlan" ile sürdürülür.
- **SFTP dosya gezgini** henüz yok (dosyalar FTP/FTPS ile, komutlar SSH ile). İleride `dartssh2` ile `ftp_service.dart` yanına eklenebilir.
- **Yeni dil / kütüphane eklemek**: `languages.dart` içine bir `LanguageDef`, `libraries.dart` içine bir `LibraryDef` eklemek yeterlidir; editör, renklendirme ve tamamlama otomatik kullanır.

## Logo

`assets/logo/` klasöründeki dosyalar:
- `codedog_logo_full.jpg`: orijinal logo (yazılı)
- `codedog_icon_1024.png`: uygulama ikonu (köpek, yazısız kırpım)
- `codedog_foreground_1024.png`: Android adaptive icon ön planı (güvenli alana sığdırılmış)
- `codedog_mark.png`: uygulama içi küçük logo
- `alternatif/`: ilk taslak logo (kullanılmıyor)

Logoyu değiştirirseniz `dart run flutter_launcher_icons` komutunu yeniden çalıştırın.

## Proje yapısı

```
lib/
  main.dart                 tema, dil, sağlayıcılar
  l10n/strings.dart         TR / EN metinler
  models/ftp_profile.dart
  models/ssh_profile.dart
  services/
    ftp_service.dart        bağlantı, listeleme, özyinelemeli yükle/indir
    secure_store.dart       şifreli profil deposu
    workspace.dart          yerel çalışma alanı, izinler
    ssh_service.dart        SSH bağlantısı + terminal oturumu
  state/
    settings.dart           tema, dil, editör ve renk ayarları
    profiles.dart
    ssh_state.dart          SSH profilleri + açık oturumlar
  editor/
    tokens.dart             renk türleri (saf Dart)
    language.dart           dil tanımı modeli
    languages.dart          40'a yakın dil: anahtar kelime, fonksiyon, sınıf, üye, parçacık
    libraries.dart          kütüphane / framework algılama ve önerileri
    syntax.dart             çok dilli bölge ayırıcı + renklendirici (saf Dart, testli)
    completion.dart         bağlam duyarlı tamamlama motoru (saf Dart, testli)
    syntax_controller.dart  Flutter TextEditingController
    code_editor.dart        editör bileşeni
  screens/                  ana ekran, sunucular, SSH, terminal, uzak/yerel gezgin, editör, ayarlar
  widgets/common.dart       dosya ikonları, diyaloglar, ilerleme penceresi
```

## Gizlilik

Gizlilik politikası: [PRIVACY.md](PRIVACY.md)
