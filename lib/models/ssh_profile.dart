enum SshAuth { password, key }

/// Bir SSH sunucusunun bağlantı bilgileri (şifreli kasada saklanır).
class SshProfile {
  SshProfile({
    required this.id,
    required this.name,
    required this.host,
    this.port = 22,
    this.user = '',
    this.auth = SshAuth.password,
    this.password = '',
    this.privateKey = '',
    this.passphrase = '',
    this.hostKey,
    this.startCommand = '',
    List<String>? commands,
  }) : commands = commands ?? List.of(defaultCommands);

  final String id;
  String name;
  String host;
  int port;
  String user;
  SshAuth auth;
  String password;

  /// OpenSSH / PEM biçiminde özel anahtar (-----BEGIN ... PRIVATE KEY-----).
  String privateKey;
  String passphrase;

  /// İlk bağlantıda onaylanan sunucu parmak izi (SHA256:...). Değişirse kullanıcı uyarılır.
  String? hostKey;

  /// Bağlanınca otomatik çalışacak komut (ör. `cd /var/www/html`).
  String startCommand;

  /// Hızlı komutlar (terminalde tek dokunuşla çalışır).
  List<String> commands;

  static const defaultCommands = [
    'ls -la',
    'pwd',
    'cd /var/www/html',
    'df -h',
    'free -m',
    'uptime',
    'top',
    'du -sh * | sort -h',
    'tail -n 100 /var/log/nginx/error.log',
    'tail -n 100 /var/log/apache2/error.log',
    'sudo systemctl status nginx',
    'sudo systemctl reload nginx',
    'sudo systemctl restart apache2',
    'php -v',
    'composer install --no-dev',
    'php artisan migrate',
    'git pull',
    'npm install && npm run build',
    'dotnet --info',
    'java -version',
    'ss -tulpn',
    'sudo chown -R www-data:www-data .',
  ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'host': host,
        'port': port,
        'user': user,
        'auth': auth.name,
        'password': password,
        'privateKey': privateKey,
        'passphrase': passphrase,
        'hostKey': hostKey,
        'startCommand': startCommand,
        'commands': commands,
      };

  factory SshProfile.fromJson(Map<String, dynamic> j) => SshProfile(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        host: j['host'] as String? ?? '',
        port: (j['port'] as num?)?.toInt() ?? 22,
        user: j['user'] as String? ?? '',
        auth: SshAuth.values.firstWhere((a) => a.name == j['auth'], orElse: () => SshAuth.password),
        password: j['password'] as String? ?? '',
        privateKey: j['privateKey'] as String? ?? '',
        passphrase: j['passphrase'] as String? ?? '',
        hostKey: j['hostKey'] as String?,
        startCommand: j['startCommand'] as String? ?? '',
        commands: (j['commands'] as List<dynamic>?)?.map((e) => '$e').toList(),
      );
}
