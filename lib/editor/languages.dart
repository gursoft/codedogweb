import 'language.dart';
import 'tokens.dart';

/// CodeDog Web Developer'ın tanıdığı tüm diller.
/// Dosya adına (uzantı) ve içeriğe göre otomatik seçilir; editörden elle de değiştirilebilir.
class Languages {
  static final Map<String, LanguageDef> _byId = {for (final l in _all) l.id: l};

  static List<LanguageDef> get all => _all;

  /// Editördeki dil menüsünde gösterilenler (alfabetik).
  static List<LanguageDef> get menu => _all.where((l) => !l.hidden).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  static LanguageDef byId(String id) => _byId[id] ?? plain;

  static LanguageDef get plain => _byId['plain']!;

  /// Dosya adından (ve isteğe bağlı içerikten) dili bulur.
  static LanguageDef detect(String fileName, [String? content]) {
    final lower = fileName.toLowerCase();
    final base = lower.split('/').last;
    // Çok parçalı uzantılar önce: index.blade.php, page.html.erb
    for (final l in _all) {
      for (final e in l.extensions) {
        if (e.contains('.') && base.endsWith('.$e')) return l;
      }
    }
    final dot = base.lastIndexOf('.');
    final ext = dot >= 0 ? base.substring(dot + 1) : '';
    if (ext.isNotEmpty) {
      for (final l in _all) {
        if (l.extensions.contains(ext)) return l;
      }
    }
    // Uzantısız özel dosyalar
    const special = {
      '.htaccess': 'config', '.htpasswd': 'config', '.env': 'config', '.gitignore': 'config',
      '.npmrc': 'config', '.editorconfig': 'config', 'dockerfile': 'shell', 'makefile': 'shell',
      'nginx.conf': 'config', 'web.config': 'xml', 'composer.lock': 'json', 'package-lock.json': 'json',
    };
    if (special.containsKey(base)) return byId(special[base]!);
    if (base.startsWith('.env')) return byId('config');
    return sniff(content) ?? plain;
  }

  /// İçerikten tahmin.
  static LanguageDef? sniff(String? content) {
    if (content == null || content.isEmpty) return null;
    final head = content.length > 400 ? content.substring(0, 400) : content;
    final t = head.trimLeft();
    if (t.startsWith('<?php') || t.startsWith('<?=')) return byId('php');
    if (RegExp(r'<%@\s*Page\b').hasMatch(head)) return byId('aspnet');
    if (RegExp(r'<%@\s*page\b').hasMatch(head)) return byId('jsp');
    if (RegExp(r'<%@\s*Language\s*=', caseSensitive: false).hasMatch(head)) return byId('asp');
    if (t.startsWith('<?xml')) return byId('xml');
    if (RegExp(r'^<!doctype html|^<html', caseSensitive: false).hasMatch(t)) return byId('html');
    if (t.startsWith('#!')) {
      final first = t.split('\n').first;
      if (first.contains('python')) return byId('python');
      if (first.contains('node')) return byId('javascript');
      if (first.contains('ruby')) return byId('ruby');
      if (first.contains('perl')) return byId('perl');
      if (first.contains('php')) return byId('php');
      return byId('shell');
    }
    if (t.startsWith('{') || t.startsWith('[')) return byId('json');
    return null;
  }

  static String starterFor(String fileName) => detect(fileName).starter;
}

// ---------------------------------------------------------------------------
// Ortak listeler
// ---------------------------------------------------------------------------

const _cSymbols = ['⇥', ';', '(', ')', '{', '}', '[', ']', '"', "'", '=', '<', '>', '/', '.', ',', ':', '!', '&', '|', '?', '+', '-', '*', '_'];

const _jsKeywords = {
  'async', 'await', 'break', 'case', 'catch', 'class', 'const', 'continue', 'debugger', 'default', 'delete',
  'do', 'else', 'export', 'extends', 'finally', 'for', 'from', 'function', 'get', 'if', 'import', 'in',
  'instanceof', 'let', 'new', 'of', 'return', 'set', 'static', 'super', 'switch', 'this', 'throw', 'try',
  'typeof', 'var', 'void', 'while', 'with', 'yield',
};
const _jsConstants = {'true', 'false', 'null', 'undefined', 'NaN', 'Infinity'};
const _jsFunctions = [
  'parseInt', 'parseFloat', 'isNaN', 'isFinite', 'setTimeout', 'setInterval', 'clearTimeout',
  'clearInterval', 'requestAnimationFrame', 'fetch', 'alert', 'confirm', 'prompt', 'require',
  'encodeURIComponent', 'decodeURIComponent', 'encodeURI', 'decodeURI', 'structuredClone',
  'queueMicrotask', 'atob', 'btoa',
];
const _jsClasses = [
  'Array', 'Object', 'String', 'Number', 'Boolean', 'Promise', 'Map', 'Set', 'WeakMap', 'WeakSet', 'Date',
  'RegExp', 'Error', 'TypeError', 'RangeError', 'SyntaxError', 'JSON', 'Math', 'Intl', 'URL',
  'URLSearchParams', 'FormData', 'Headers', 'Request', 'Response', 'Blob', 'File', 'FileReader',
  'XMLHttpRequest', 'WebSocket', 'Event', 'CustomEvent', 'HTMLElement', 'Symbol', 'BigInt', 'Proxy',
  'Reflect', 'AbortController', 'IntersectionObserver', 'MutationObserver', 'ResizeObserver', 'Worker',
  'TextEncoder', 'TextDecoder', 'Uint8Array', 'ArrayBuffer', 'Image', 'Audio', 'Notification',
];
const _jsMembers = <String, List<String>>{
  'console': ['log', 'error', 'warn', 'info', 'debug', 'table', 'dir', 'time', 'timeEnd', 'group', 'groupEnd', 'clear', 'assert', 'count', 'trace'],
  'Math': ['abs', 'ceil', 'floor', 'round', 'trunc', 'max', 'min', 'pow', 'sqrt', 'cbrt', 'random', 'sign', 'sin', 'cos', 'tan', 'atan2', 'log', 'log10', 'exp', 'hypot', 'PI', 'E'],
  'JSON': ['parse', 'stringify'],
  'Object': ['keys', 'values', 'entries', 'assign', 'freeze', 'seal', 'create', 'defineProperty', 'fromEntries', 'getPrototypeOf', 'hasOwn', 'is'],
  'Array': ['isArray', 'from', 'of'],
  'Promise': ['all', 'allSettled', 'any', 'race', 'resolve', 'reject', 'withResolvers'],
  'Number': ['isInteger', 'isFinite', 'isNaN', 'parseFloat', 'parseInt', 'MAX_SAFE_INTEGER', 'EPSILON'],
  'String': ['fromCharCode', 'raw'],
  'Date': ['now', 'parse', 'UTC'],
  'document': [
    'getElementById', 'querySelector', 'querySelectorAll', 'createElement', 'createTextNode',
    'addEventListener', 'body', 'head', 'title', 'cookie', 'documentElement', 'forms', 'getElementsByClassName',
    'getElementsByTagName', 'readyState', 'location', 'activeElement', 'createDocumentFragment',
  ],
  'window': [
    'addEventListener', 'location', 'history', 'localStorage', 'sessionStorage', 'innerWidth', 'innerHeight',
    'scrollTo', 'scrollY', 'open', 'close', 'alert', 'setTimeout', 'fetch', 'matchMedia', 'navigator', 'print',
    'getComputedStyle', 'requestAnimationFrame', 'devicePixelRatio',
  ],
  'localStorage': ['getItem', 'setItem', 'removeItem', 'clear', 'key', 'length'],
  'sessionStorage': ['getItem', 'setItem', 'removeItem', 'clear', 'key', 'length'],
  'location': ['href', 'reload', 'replace', 'assign', 'pathname', 'search', 'hash', 'host', 'hostname', 'origin', 'protocol'],
  'history': ['back', 'forward', 'go', 'pushState', 'replaceState', 'state', 'length'],
  'navigator': ['userAgent', 'language', 'languages', 'onLine', 'clipboard', 'geolocation', 'serviceWorker', 'share', 'vibrate', 'mediaDevices'],
  'classList': ['add', 'remove', 'toggle', 'contains', 'replace'],
  'process': ['env', 'argv', 'exit', 'cwd', 'platform', 'nextTick', 'on', 'pid', 'memoryUsage'],
  'module': ['exports'],
  '*': [
    'length', 'push', 'pop', 'shift', 'unshift', 'map', 'filter', 'reduce', 'forEach', 'find', 'findIndex',
    'includes', 'indexOf', 'join', 'slice', 'splice', 'sort', 'reverse', 'concat', 'some', 'every', 'keys',
    'values', 'entries', 'flat', 'flatMap', 'at', 'fill', 'split', 'replace', 'replaceAll', 'trim', 'toLowerCase',
    'toUpperCase', 'startsWith', 'endsWith', 'padStart', 'padEnd', 'substring', 'charAt', 'match', 'matchAll',
    'toString', 'toFixed', 'then', 'catch', 'finally', 'addEventListener', 'removeEventListener', 'querySelector',
    'querySelectorAll', 'getAttribute', 'setAttribute', 'removeAttribute', 'classList', 'innerHTML', 'innerText',
    'textContent', 'style', 'appendChild', 'append', 'prepend', 'remove', 'closest', 'dataset', 'value',
    'checked', 'disabled', 'focus', 'blur', 'click', 'submit', 'reset', 'preventDefault', 'stopPropagation',
    'target', 'currentTarget', 'key', 'json', 'text', 'blob', 'status', 'ok', 'headers', 'get', 'set', 'has',
    'delete', 'size', 'children', 'parentElement', 'nextElementSibling', 'insertAdjacentHTML', 'scrollIntoView',
    'getBoundingClientRect', 'cloneNode', 'replaceWith', 'toISOString', 'getTime', 'getFullYear', 'getMonth',
    'getDate', 'getDay', 'getHours', 'getMinutes', 'toLocaleDateString', 'toLocaleString',
  ],
};
const _jsSnippets = {
  'function': 'function §() {\n    \n}',
  'arrow': 'const § = () => {\n    \n};',
  'if': 'if (§) {\n    \n}',
  'ifelse': 'if (§) {\n    \n} else {\n    \n}',
  'for': 'for (let i = 0; i < §; i++) {\n    \n}',
  'forof': 'for (const item of §) {\n    \n}',
  'forin': 'for (const key in §) {\n    \n}',
  'while': 'while (§) {\n    \n}',
  'switch': 'switch (§) {\n    case 1:\n        break;\n    default:\n        break;\n}',
  'try': 'try {\n    §\n} catch (err) {\n    console.error(err);\n}',
  'class': 'class § {\n    constructor() {\n        \n    }\n}',
  'clg': 'console.log(§);',
  'fetch': "fetch('§')\n    .then(res => res.json())\n    .then(data => {\n        console.log(data);\n    })\n    .catch(err => console.error(err));",
  'afetch': "const res = await fetch('§');\nconst data = await res.json();",
  'dom': "document.addEventListener('DOMContentLoaded', () => {\n    §\n});",
  'qs': "document.querySelector('§')",
  'ael': "addEventListener('click', (e) => {\n    §\n});",
  'import': "import § from '';",
  'export': 'export default §;',
  'timeout': 'setTimeout(() => {\n    §\n}, 1000);',
};

const _phpKeywords = {
  'abstract', 'and', 'array', 'as', 'break', 'callable', 'case', 'catch', 'class', 'clone', 'const',
  'continue', 'declare', 'default', 'do', 'echo', 'else', 'elseif', 'empty', 'enddeclare', 'endfor',
  'endforeach', 'endif', 'endswitch', 'endwhile', 'enum', 'eval', 'exit', 'die', 'extends', 'final',
  'finally', 'fn', 'for', 'foreach', 'function', 'global', 'goto', 'if', 'implements', 'include',
  'include_once', 'instanceof', 'insteadof', 'interface', 'isset', 'list', 'match', 'namespace', 'new',
  'or', 'print', 'private', 'protected', 'public', 'readonly', 'require', 'require_once', 'return',
  'static', 'switch', 'throw', 'trait', 'try', 'unset', 'use', 'var', 'while', 'xor', 'yield',
  'self', 'parent', 'int', 'float', 'bool', 'string', 'void', 'mixed', 'never', 'object', 'iterable',
};

const _phpFunctions = [
  // string
  'strlen', 'str_replace', 'str_contains', 'str_starts_with', 'str_ends_with', 'substr', 'strpos',
  'stripos', 'strrpos', 'strtolower', 'strtoupper', 'ucfirst', 'ucwords', 'lcfirst', 'trim', 'ltrim',
  'rtrim', 'explode', 'implode', 'sprintf', 'printf', 'number_format', 'nl2br', 'htmlspecialchars',
  'htmlentities', 'html_entity_decode', 'strip_tags', 'addslashes', 'stripslashes', 'str_pad',
  'str_repeat', 'str_split', 'strrev', 'wordwrap', 'md5', 'sha1', 'hash', 'base64_encode',
  'base64_decode', 'urlencode', 'urldecode', 'rawurlencode', 'http_build_query', 'mb_strlen',
  'mb_substr', 'mb_strtolower', 'mb_strtoupper', 'preg_match', 'preg_match_all', 'preg_replace',
  'preg_replace_callback', 'preg_split', 'preg_quote', 'similar_text', 'levenshtein', 'uniqid',
  // array
  'count', 'array_push', 'array_pop', 'array_shift', 'array_unshift', 'array_merge', 'array_map',
  'array_filter', 'array_reduce', 'array_keys', 'array_values', 'array_key_exists', 'array_search',
  'array_slice', 'array_splice', 'array_unique', 'array_reverse', 'array_column', 'array_combine',
  'array_flip', 'array_fill', 'array_diff', 'array_intersect', 'array_sum', 'array_key_first',
  'array_key_last', 'in_array', 'sort', 'rsort', 'usort', 'uasort', 'uksort', 'ksort', 'krsort',
  'asort', 'arsort', 'range', 'compact', 'extract', 'shuffle', 'array_rand', 'array_chunk',
  // types & vars
  'is_array', 'is_string', 'is_int', 'is_numeric', 'is_bool', 'is_null', 'is_object', 'is_callable',
  'intval', 'floatval', 'strval', 'boolval', 'gettype', 'settype', 'var_dump', 'print_r', 'var_export',
  'serialize', 'unserialize', 'json_encode', 'json_decode', 'json_last_error_msg',
  // math
  'abs', 'ceil', 'floor', 'round', 'max', 'min', 'pow', 'sqrt', 'rand', 'mt_rand', 'random_int',
  'intdiv', 'fmod',
  // date
  'date', 'time', 'mktime', 'strtotime', 'checkdate', 'date_default_timezone_set', 'microtime',
  // files
  'file_exists', 'file_get_contents', 'file_put_contents', 'fopen', 'fclose', 'fread', 'fwrite',
  'fgets', 'feof', 'file', 'unlink', 'mkdir', 'rmdir', 'is_dir', 'is_file', 'scandir', 'glob',
  'basename', 'dirname', 'pathinfo', 'realpath', 'filesize', 'filemtime', 'copy', 'rename',
  'move_uploaded_file', 'is_uploaded_file', 'tempnam', 'sys_get_temp_dir',
  // http / session
  'header', 'headers_sent', 'setcookie', 'session_start', 'session_destroy', 'session_id',
  'session_regenerate_id', 'http_response_code', 'filter_var', 'filter_input', 'ob_start',
  'ob_get_clean', 'ob_end_flush', 'error_reporting', 'ini_set', 'set_error_handler',
  'set_exception_handler', 'trigger_error', 'error_log', 'define', 'defined', 'constant',
  'function_exists', 'class_exists', 'method_exists', 'property_exists', 'call_user_func',
  'call_user_func_array', 'func_get_args', 'spl_autoload_register', 'password_hash',
  'password_verify', 'random_bytes', 'bin2hex', 'hex2bin', 'sleep', 'usleep',
  // db / net
  'mysqli_connect', 'mysqli_query', 'mysqli_fetch_assoc', 'mysqli_real_escape_string',
  'mysqli_close', 'mysqli_error', 'mysqli_num_rows', 'mysqli_insert_id', 'curl_init', 'curl_setopt',
  'curl_exec', 'curl_close', 'curl_error', 'mail',
];

const _phpClasses = [
  'PDO', 'PDOException', 'PDOStatement', 'Exception', 'Throwable', 'Error', 'TypeError',
  'InvalidArgumentException', 'RuntimeException', 'DateTime', 'DateTimeImmutable', 'DateInterval',
  'DateTimeZone', 'ArrayObject', 'ArrayIterator', 'stdClass', 'Closure', 'Generator', 'mysqli',
  'SplObjectStorage', 'JsonSerializable', 'Countable', 'IteratorAggregate', 'Stringable',
];

const _phpSnippets = {
  'php': '<?php\n\n§\n',
  'if': 'if (§) {\n    \n}',
  'ifelse': 'if (§) {\n    \n} else {\n    \n}',
  'foreach': 'foreach (\$§ as \$key => \$value) {\n    \n}',
  'for': 'for (\$i = 0; \$i < §; \$i++) {\n    \n}',
  'while': 'while (§) {\n    \n}',
  'function': 'function §()\n{\n    \n}',
  'fn': 'fn(\$x) => §',
  'class': 'class §\n{\n    public function __construct()\n    {\n        \n    }\n}',
  'try': 'try {\n    §\n} catch (Exception \$e) {\n    echo \$e->getMessage();\n}',
  'switch': 'switch (§) {\n    case 1:\n        break;\n    default:\n        break;\n}',
  'match': 'match (§) {\n    default => null,\n}',
  'pdo': "\$pdo = new PDO('mysql:host=localhost;dbname=§;charset=utf8mb4', 'user', 'pass', [\n    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,\n]);",
  'prepare': "\$stmt = \$pdo->prepare('SELECT * FROM § WHERE id = ?');\n\$stmt->execute([\$id]);\n\$row = \$stmt->fetch(PDO::FETCH_ASSOC);",
  'echo': 'echo §;',
  'vd': 'var_dump(§);',
  'html5': '<!DOCTYPE html>\n<html lang="tr">\n<head>\n    <meta charset="UTF-8">\n    <title>§</title>\n</head>\n<body>\n\n</body>\n</html>',
};

const _csKeywords = {
  'abstract', 'as', 'async', 'await', 'base', 'break', 'case', 'catch', 'checked', 'class', 'const',
  'continue', 'default', 'delegate', 'do', 'else', 'enum', 'event', 'explicit', 'extern', 'finally',
  'fixed', 'for', 'foreach', 'get', 'goto', 'if', 'implicit', 'in', 'init', 'interface', 'internal', 'is',
  'lock', 'namespace', 'new', 'operator', 'out', 'override', 'params', 'partial', 'private', 'protected',
  'public', 'readonly', 'record', 'ref', 'required', 'return', 'sealed', 'set', 'sizeof', 'stackalloc',
  'static', 'struct', 'switch', 'this', 'throw', 'try', 'typeof', 'unchecked', 'unsafe', 'using', 'value',
  'var', 'virtual', 'volatile', 'when', 'where', 'while', 'yield', 'nameof', 'with', 'global',
  'from', 'select', 'orderby', 'group', 'join', 'let', 'into', 'by', 'ascending', 'descending',
};
const _csTypes = {
  'bool', 'byte', 'char', 'decimal', 'double', 'dynamic', 'float', 'int', 'long', 'object', 'sbyte',
  'short', 'string', 'uint', 'ulong', 'ushort', 'void', 'nint', 'nuint',
};
const _csClasses = [
  'Console', 'String', 'Math', 'DateTime', 'TimeSpan', 'Guid', 'Convert', 'Exception', 'ArgumentException',
  'ArgumentNullException', 'InvalidOperationException', 'NotImplementedException', 'Task', 'List', 'Dictionary',
  'HashSet', 'Queue', 'Stack', 'IEnumerable', 'IList', 'ICollection', 'IDictionary', 'Enumerable', 'StringBuilder',
  'File', 'Path', 'Directory', 'Stream', 'StreamReader', 'StreamWriter', 'Encoding', 'Regex', 'HttpClient',
  'JsonSerializer', 'Environment', 'Random', 'Tuple', 'Nullable', 'Func', 'Action', 'Lazy', 'CancellationToken',
];
const _csMembers = <String, List<String>>{
  'Console': ['WriteLine', 'Write', 'ReadLine', 'ReadKey', 'Clear', 'ForegroundColor', 'BackgroundColor', 'ResetColor'],
  'Math': ['Abs', 'Ceiling', 'Floor', 'Round', 'Max', 'Min', 'Pow', 'Sqrt', 'PI', 'Clamp', 'Sign', 'Truncate'],
  'String': ['IsNullOrEmpty', 'IsNullOrWhiteSpace', 'Join', 'Format', 'Concat', 'Compare', 'Empty'],
  'string': ['IsNullOrEmpty', 'IsNullOrWhiteSpace', 'Join', 'Format', 'Concat', 'Compare', 'Empty'],
  'DateTime': ['Now', 'UtcNow', 'Today', 'Parse', 'TryParse', 'ParseExact', 'MinValue', 'MaxValue'],
  'Convert': ['ToInt32', 'ToInt64', 'ToDouble', 'ToDecimal', 'ToString', 'ToBoolean', 'ToDateTime', 'ToBase64String', 'FromBase64String'],
  'File': ['ReadAllText', 'WriteAllText', 'ReadAllLines', 'WriteAllLines', 'AppendAllText', 'Exists', 'Delete', 'Copy', 'Move', 'ReadAllBytes', 'WriteAllBytes', 'OpenRead', 'OpenWrite'],
  'Path': ['Combine', 'GetFileName', 'GetExtension', 'GetDirectoryName', 'GetFileNameWithoutExtension', 'GetTempPath', 'GetFullPath'],
  'Directory': ['Exists', 'CreateDirectory', 'Delete', 'GetFiles', 'GetDirectories', 'Move', 'GetCurrentDirectory'],
  'Task': ['Run', 'Delay', 'WhenAll', 'WhenAny', 'FromResult', 'CompletedTask'],
  'Guid': ['NewGuid', 'Parse', 'TryParse', 'Empty'],
  'Environment': ['NewLine', 'GetEnvironmentVariable', 'MachineName', 'CurrentDirectory', 'Exit'],
  'Encoding': ['UTF8', 'ASCII', 'Unicode', 'GetEncoding'],
  'JsonSerializer': ['Serialize', 'Deserialize', 'SerializeAsync', 'DeserializeAsync'],
  '*': [
    'ToString', 'Equals', 'GetHashCode', 'GetType', 'Length', 'Count', 'Add', 'AddRange', 'Remove', 'RemoveAt',
    'Clear', 'Contains', 'ContainsKey', 'TryGetValue', 'IndexOf', 'Insert', 'Keys', 'Values', 'Substring',
    'Replace', 'Split', 'Trim', 'ToUpper', 'ToLower', 'StartsWith', 'EndsWith', 'PadLeft', 'PadRight',
    'Append', 'AppendLine', 'Format', 'Value', 'HasValue', 'Result', 'Wait', 'ConfigureAwait',
    'ToList', 'ToArray', 'Where', 'Select', 'First', 'FirstOrDefault', 'Any', 'OrderBy',
  ],
};
const _csSnippets = {
  'class': 'public class §\n{\n    \n}',
  'ctor': 'public §()\n{\n    \n}',
  'prop': 'public string § { get; set; }',
  'method': 'public void §()\n{\n    \n}',
  'amethod': 'public async Task §()\n{\n    \n}',
  'if': 'if (§)\n{\n    \n}',
  'foreach': 'foreach (var item in §)\n{\n    \n}',
  'for': 'for (int i = 0; i < §; i++)\n{\n    \n}',
  'while': 'while (§)\n{\n    \n}',
  'try': 'try\n{\n    §\n}\ncatch (Exception ex)\n{\n    Console.WriteLine(ex.Message);\n}',
  'switch': 'switch (§)\n{\n    case 1:\n        break;\n    default:\n        break;\n}',
  'cw': 'Console.WriteLine(§);',
  'using': 'using (var § = )\n{\n    \n}',
  'interface': 'public interface I§\n{\n    \n}',
  'record': 'public record §();',
  'ns': 'namespace §;\n',
};

const _vbKeywords = {
  'and', 'as', 'boolean', 'byref', 'byval', 'call', 'case', 'class', 'const', 'dim', 'do', 'each', 'else',
  'elseif', 'end', 'erase', 'error', 'exit', 'explicit', 'false', 'for', 'function', 'get', 'goto', 'if',
  'in', 'is', 'let', 'loop', 'mod', 'next', 'not', 'nothing', 'null', 'on', 'option', 'or', 'private',
  'property', 'public', 'redim', 'rem', 'resume', 'select', 'set', 'step', 'sub', 'then', 'to', 'true',
  'until', 'wend', 'while', 'with', 'xor', 'empty', 'new', 'imports', 'inherits', 'implements', 'module',
  'namespace', 'return', 'shared', 'overrides', 'overridable', 'protected', 'friend', 'try', 'catch',
  'finally', 'throw', 'using', 'of', 'andalso', 'orelse', 'handles', 'withevents', 'readonly', 'integer',
  'string', 'long', 'double', 'decimal', 'date', 'object', 'byte', 'char', 'single', 'short', 'variant',
};
const _aspObjects = <String, List<String>>{
  'response': ['Write', 'Redirect', 'End', 'Flush', 'Clear', 'Buffer', 'ContentType', 'Charset', 'Cookies', 'AddHeader', 'Expires', 'Status', 'CodePage', 'BinaryWrite'],
  'request': ['Form', 'QueryString', 'Cookies', 'ServerVariables', 'TotalBytes', 'BinaryRead', 'ClientCertificate'],
  'server': ['CreateObject', 'MapPath', 'HTMLEncode', 'URLEncode', 'Execute', 'Transfer', 'GetLastError', 'ScriptTimeout'],
  'session': ['Abandon', 'Contents', 'SessionID', 'Timeout', 'LCID', 'CodePage'],
  'application': ['Lock', 'Unlock', 'Contents', 'StaticObjects'],
  'err': ['Number', 'Description', 'Source', 'Clear', 'Raise'],
  '*': ['Open', 'Close', 'Execute', 'EOF', 'BOF', 'MoveNext', 'MoveFirst', 'MoveLast', 'MovePrevious', 'Fields', 'AddNew', 'Update', 'Delete', 'RecordCount', 'ConnectionString', 'CommandText', 'ActiveConnection', 'Value', 'Item', 'Count', 'Exists', 'Add', 'Remove', 'Keys', 'Items', 'ReadAll', 'ReadLine', 'WriteLine', 'FileExists', 'OpenTextFile', 'CreateTextFile', 'GetFile', 'GetFolder'],
};
const _vbFunctions = [
  'Len', 'Left', 'Right', 'Mid', 'InStr', 'InStrRev', 'Replace', 'Split', 'Join', 'Trim', 'LTrim', 'RTrim',
  'UCase', 'LCase', 'CStr', 'CInt', 'CLng', 'CDbl', 'CBool', 'CDate', 'IsNumeric', 'IsDate', 'IsEmpty',
  'IsNull', 'IsArray', 'IsObject', 'Now', 'Date', 'Time', 'Year', 'Month', 'Day', 'Hour', 'Minute',
  'DateAdd', 'DateDiff', 'FormatDateTime', 'FormatNumber', 'FormatCurrency', 'Round', 'Int', 'Fix', 'Abs',
  'Rnd', 'Randomize', 'UBound', 'LBound', 'Array', 'CreateObject', 'MsgBox', 'Chr', 'Asc', 'Escape',
  'Unescape', 'TypeName', 'VarType', 'String', 'Space', 'StrReverse', 'Eval', 'Execute',
];
const _vbSnippets = {
  'if': 'If § Then\n    \nEnd If',
  'ifelse': 'If § Then\n    \nElse\n    \nEnd If',
  'for': 'For i = 1 To §\n    \nNext',
  'foreach': 'For Each item In §\n    \nNext',
  'do': 'Do While §\n    \nLoop',
  'sub': 'Sub §()\n    \nEnd Sub',
  'function': 'Function §()\n    \nEnd Function',
  'select': 'Select Case §\n    Case 1\n        \n    Case Else\n        \nEnd Select',
  'rw': 'Response.Write §',
  'conn': 'Set conn = Server.CreateObject("ADODB.Connection")\nconn.Open "§"\nSet rs = conn.Execute("SELECT * FROM tablo")\nDo While Not rs.EOF\n    Response.Write rs("id")\n    rs.MoveNext\nLoop\nrs.Close\nconn.Close',
};

const _javaKeywords = {
  'abstract', 'assert', 'break', 'case', 'catch', 'class', 'const', 'continue', 'default', 'do', 'else',
  'enum', 'extends', 'final', 'finally', 'for', 'goto', 'if', 'implements', 'import', 'instanceof',
  'interface', 'native', 'new', 'package', 'private', 'protected', 'public', 'return', 'static', 'strictfp',
  'super', 'switch', 'synchronized', 'this', 'throw', 'throws', 'transient', 'try', 'volatile', 'while',
  'var', 'record', 'sealed', 'permits', 'yield', 'non-sealed',
};
const _javaTypes = {'boolean', 'byte', 'char', 'double', 'float', 'int', 'long', 'short', 'void'};
const _javaClasses = [
  'String', 'System', 'Math', 'Integer', 'Long', 'Double', 'Boolean', 'Character', 'Object', 'StringBuilder',
  'List', 'ArrayList', 'LinkedList', 'Map', 'HashMap', 'TreeMap', 'LinkedHashMap', 'Set', 'HashSet', 'TreeSet',
  'Arrays', 'Collections', 'Optional', 'Stream', 'Collectors', 'Exception', 'RuntimeException',
  'IllegalArgumentException', 'IllegalStateException', 'IOException', 'Thread', 'Runnable', 'LocalDate',
  'LocalDateTime', 'Duration', 'Instant', 'UUID', 'Scanner', 'File', 'Files', 'Path', 'Paths', 'Objects',
];
const _javaMembers = <String, List<String>>{
  'System': ['out', 'err', 'in', 'currentTimeMillis', 'nanoTime', 'getProperty', 'getenv', 'exit', 'arraycopy', 'lineSeparator'],
  'System.out': ['println', 'print', 'printf', 'flush'],
  'System.err': ['println', 'print', 'printf'],
  'Math': ['abs', 'ceil', 'floor', 'round', 'max', 'min', 'pow', 'sqrt', 'random', 'PI'],
  'String': ['valueOf', 'format', 'join'],
  'Integer': ['parseInt', 'valueOf', 'toString', 'MAX_VALUE', 'MIN_VALUE'],
  'Arrays': ['asList', 'sort', 'toString', 'fill', 'copyOf', 'stream', 'equals'],
  'Collections': ['sort', 'reverse', 'shuffle', 'emptyList', 'unmodifiableList', 'max', 'min'],
  'List': ['of', 'copyOf'],
  'Map': ['of', 'entry', 'copyOf'],
  'Optional': ['of', 'ofNullable', 'empty'],
  'Collectors': ['toList', 'toSet', 'toMap', 'joining', 'groupingBy', 'counting', 'partitioningBy'],
  'Files': ['readString', 'writeString', 'readAllLines', 'exists', 'createDirectories', 'delete', 'copy', 'move', 'list', 'walk'],
  '*': [
    'length', 'size', 'get', 'set', 'add', 'addAll', 'remove', 'clear', 'contains', 'containsKey', 'put',
    'putIfAbsent', 'getOrDefault', 'keySet', 'values', 'entrySet', 'isEmpty', 'equals', 'equalsIgnoreCase',
    'hashCode', 'toString', 'substring', 'indexOf', 'charAt', 'split', 'trim', 'strip', 'toUpperCase',
    'toLowerCase', 'replace', 'startsWith', 'endsWith', 'append', 'stream', 'map', 'filter', 'forEach',
    'collect', 'reduce', 'sorted', 'findFirst', 'anyMatch', 'orElse', 'isPresent', 'ifPresent', 'getKey',
    'getValue', 'iterator', 'hasNext', 'next', 'close',
  ],
};
const _javaSnippets = {
  'main': 'public static void main(String[] args) {\n    §\n}',
  'sout': 'System.out.println(§);',
  'class': 'public class § {\n    \n}',
  'method': 'public void §() {\n    \n}',
  'if': 'if (§) {\n    \n}',
  'for': 'for (int i = 0; i < §; i++) {\n    \n}',
  'foreach': 'for (var item : §) {\n    \n}',
  'while': 'while (§) {\n    \n}',
  'try': 'try {\n    §\n} catch (Exception e) {\n    e.printStackTrace();\n}',
  'switch': 'switch (§) {\n    case 1 -> {}\n    default -> {}\n}',
};

const _pyKeywords = {
  'False', 'None', 'True', 'and', 'as', 'assert', 'async', 'await', 'break', 'class', 'continue', 'def',
  'del', 'elif', 'else', 'except', 'finally', 'for', 'from', 'global', 'if', 'import', 'in', 'is', 'lambda',
  'nonlocal', 'not', 'or', 'pass', 'raise', 'return', 'try', 'while', 'with', 'yield', 'match', 'case',
  'self', 'cls',
};
const _pyFunctions = [
  'print', 'len', 'range', 'enumerate', 'zip', 'map', 'filter', 'sorted', 'reversed', 'sum', 'min', 'max',
  'abs', 'round', 'int', 'float', 'str', 'bool', 'list', 'dict', 'set', 'tuple', 'type', 'isinstance',
  'hasattr', 'getattr', 'setattr', 'open', 'input', 'any', 'all', 'repr', 'format', 'super', 'property',
  'staticmethod', 'classmethod', 'iter', 'next', 'id', 'hash', 'dir', 'vars', 'callable', 'ord', 'chr',
];

const _htmlSymbols = ['<', '>', '/', '=', '"', "'", '</', '/>', '!', '-', '#', '.', ':', ';', '{', '}', '(', ')', '&', '_'];

// ---------------------------------------------------------------------------
// Dil tanımları
// ---------------------------------------------------------------------------

const _all = <LanguageDef>[
  LanguageDef(id: 'plain', name: 'Düz metin / Plain text', extensions: ['txt', 'log', 'csv', 'lock'], strings: []),

  // ------------------------------------------------------------ HTML / XML
  LanguageDef(
    id: 'html',
    name: 'HTML',
    extensions: ['html', 'htm', 'xhtml', 'shtml', 'tpl'],
    markup: true,
    wordChars: r'[\w-]',
    symbols: _htmlSymbols,
    snippets: {
      'html5': '<!DOCTYPE html>\n<html lang="tr">\n<head>\n    <meta charset="UTF-8">\n    <meta name="viewport" content="width=device-width, initial-scale=1.0">\n    <title>§</title>\n    <link rel="stylesheet" href="style.css">\n</head>\n<body>\n\n    <script src="app.js"></script>\n</body>\n</html>',
      'link': '<link rel="stylesheet" href="§">',
      'script': '<script src="§"></script>',
      'meta': '<meta name="§" content="">',
      'form': '<form action="§" method="post">\n    \n    <button type="submit">Gönder</button>\n</form>',
      'input': '<input type="text" name="§" id="">',
      'table': '<table>\n    <thead>\n        <tr><th>§</th></tr>\n    </thead>\n    <tbody>\n        <tr><td></td></tr>\n    </tbody>\n</table>',
      'ul': '<ul>\n    <li>§</li>\n</ul>',
      'a': '<a href="§"></a>',
      'img': '<img src="§" alt="">',
    },
    starter: '<!DOCTYPE html>\n<html lang="tr">\n<head>\n    <meta charset="UTF-8">\n    <meta name="viewport" content="width=device-width, initial-scale=1.0">\n    <title></title>\n</head>\n<body>\n\n</body>\n</html>\n',
  ),
  LanguageDef(
    id: 'xml',
    name: 'XML',
    extensions: ['xml', 'xsl', 'xslt', 'svg', 'rss', 'atom', 'config', 'csproj', 'vbproj', 'resx', 'plist', 'xaml', 'wsdl', 'jspx'],
    markup: true,
    markupLang: 'xml',
    embedsScripts: false,
    wordChars: r'[\w-]',
    symbols: _htmlSymbols,
    starter: '<?xml version="1.0" encoding="UTF-8"?>\n',
  ),

  // ------------------------------------------------------------ CSS
  LanguageDef(
    id: 'css',
    name: 'CSS',
    extensions: ['css'],
    blockComments: cBlock,
    wordChars: r'[\w-]',
    rules: _cssRules,
    constants: _cssValues,
    symbols: ['{', '}', ':', ';', '.', '#', '(', ')', '-', '%', '!', ',', '>', '+', '~', '*', '"', "'", '@', '/'],
    snippets: _cssSnippets,
  ),
  LanguageDef(
    id: 'scss',
    name: 'SCSS / Sass / Less',
    extensions: ['scss', 'sass', 'less'],
    blockComments: cBlock,
    lineComments: cLine,
    wordChars: r'[\w-]',
    rules: [Rule(r'[$@][\w-]+', Tok.variable), ..._cssRules],
    constants: _cssValues,
    symbols: [r'$', '{', '}', ':', ';', '.', '#', '&', '(', ')', '-', '%', '!', ',', '>', '@', '/'],
    snippets: {
      ..._cssSnippets,
      'mixin': '@mixin §() {\n    \n}',
      'include': '@include §;',
      'each': '@each \$item in § {\n    \n}',
    },
  ),

  // ------------------------------------------------------------ JavaScript / TypeScript
  LanguageDef(
    id: 'javascript',
    name: 'JavaScript',
    extensions: ['js', 'mjs', 'cjs', 'jsx', 'es6'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [dqString, sqString, btString],
    rules: [Rule(r'#[A-Za-z_]\w*', Tok.variable)],
    keywords: _jsKeywords,
    constants: _jsConstants,
    functions: _jsFunctions,
    classes: _jsClasses,
    members: _jsMembers,
    snippets: _jsSnippets,
    capitalizedTypes: true,
    symbols: ['⇥', '=>', '(', ')', '{', '}', '[', ']', ';', '.', "'", '"', '`', '=', '<', '>', '/', '!', '&', '|', '?', ':', ',', r'$', '_'],
  ),
  LanguageDef(
    id: 'typescript',
    name: 'TypeScript',
    extensions: ['ts', 'tsx', 'mts', 'cts'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [dqString, sqString, btString],
    rules: [Rule(r'@[A-Za-z_]\w*', Tok.tag)],
    keywords: {
      ..._jsKeywords, 'interface', 'type', 'enum', 'implements', 'declare', 'namespace', 'abstract', 'readonly',
      'keyof', 'as', 'private', 'public', 'protected', 'is', 'infer', 'satisfies', 'override', 'module',
    },
    types: {'any', 'unknown', 'never', 'string', 'number', 'boolean', 'object', 'symbol', 'bigint', 'void'},
    constants: _jsConstants,
    functions: _jsFunctions,
    classes: [..._jsClasses, 'Record', 'Partial', 'Required', 'Readonly', 'Pick', 'Omit', 'ReturnType', 'Awaited'],
    members: _jsMembers,
    snippets: {
      ..._jsSnippets,
      'interface': 'interface § {\n    \n}',
      'type': 'type § = {\n    \n};',
      'enum': 'enum § {\n    \n}',
    },
    capitalizedTypes: true,
    symbols: ['⇥', '=>', ':', '(', ')', '{', '}', '[', ']', '<', '>', ';', '.', "'", '"', '`', '=', '/', '!', '&', '|', '?', ',', '_'],
  ),
  LanguageDef(
    id: 'json',
    name: 'JSON',
    extensions: ['json', 'jsonc', 'json5', 'webmanifest', 'har', 'geojson', 'map'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [],
    rules: [
      Rule(r'"(?:\\[\s\S]|[^"\\\n])*"(?=\s*:)', Tok.variable),
      Rule(dqString, Tok.string),
    ],
    constants: {'true', 'false', 'null'},
    symbols: ['{', '}', '[', ']', '"', ':', ',', '⇥'],
  ),

  // ------------------------------------------------------------ PHP
  LanguageDef(
    id: 'php',
    name: 'PHP',
    extensions: ['php', 'phtml', 'php3', 'php4', 'php5', 'php7', 'php8', 'phps', 'inc', 'ctp'],
    markup: true,
    serverLang: 'phpcode',
    serverBlocks: [ServerBlock(r'<\?(?:php\b|=)?', '?>', 'phpcode')],
    symbols: ['⇥', r'$', ';', '->', '=>', '(', ')', '{', '}', '[', ']', "'", '"', '=', '<', '>', '/', r'\', '&', '|', '!', '?', ':', '.', '_', '::', '<?php', '?>'],
    starter: '<?php\n\n',
  ),
  LanguageDef(
    id: 'phpcode',
    name: 'PHP (kod)',
    hidden: true,
    lineComments: [r'//', r'#(?!\[)'],
    blockComments: cBlock,
    strings: [r'"(?:\\[\s\S]|[^"\\])*"?', r"'(?:\\[\s\S]|[^'\\])*'?"],
    rules: [
      Rule(r'\$+[A-Za-z_\x80-\uFFFF][\w\x80-\uFFFF]*', Tok.variable),
      Rule(r'#\[[^\]\n]*\]', Tok.tag),
    ],
    keywords: _phpKeywords,
    caseInsensitive: true,
    constants: {
      'true', 'false', 'null', '__class__', '__dir__', '__file__', '__function__', '__line__', '__method__',
      '__namespace__', '__trait__', 'php_eol', 'php_version', 'php_int_max', 'e_all', 'e_error', 'e_warning',
    },
    functions: _phpFunctions,
    classes: _phpClasses,
    members: {
      r'$this': [],
      'PDO': ['ATTR_ERRMODE', 'ERRMODE_EXCEPTION', 'FETCH_ASSOC', 'FETCH_OBJ', 'FETCH_COLUMN', 'PARAM_INT', 'PARAM_STR', 'ATTR_DEFAULT_FETCH_MODE'],
      '*': [
        'prepare', 'execute', 'fetch', 'fetchAll', 'fetchColumn', 'rowCount', 'lastInsertId', 'query', 'bindParam',
        'bindValue', 'beginTransaction', 'commit', 'rollBack', 'getMessage', 'getCode', 'getFile', 'getLine',
        'getTrace', 'format', 'modify', 'getTimestamp', 'setTimezone', 'diff', 'add', 'sub', 'fetch_assoc',
        'num_rows', 'insert_id', 'close', 'real_escape_string', 'set_charset', 'affected_rows', 'error',
      ],
    },
    snippets: _phpSnippets,
    wordChars: r'[\w$]',
  ),
  LanguageDef(
    id: 'blade',
    name: 'Laravel Blade',
    extensions: ['blade.php'],
    markup: true,
    serverLang: 'phpcode',
    serverBlocks: [
      ServerBlock(r'\{\{--', '--}}', 'commentlang'),
      ServerBlock(r'\{!!', '!!}', 'phpcode'),
      ServerBlock(r'\{\{', '}}', 'phpcode'),
      ServerBlock(r'@php\b', '@endphp', 'phpcode'),
      ServerBlock(r'<\?(?:php\b|=)?', '?>', 'phpcode'),
    ],
    markupRules: [Rule(r'@[a-zA-Z]+', Tok.keyword, bold: true)],
    symbols: ['{{ ', ' }}', '@', r'$', '->', '(', ')', '[', ']', "'", '"', '<', '>', '/', '=', ':', '.', '!'],
    snippets: {
      'foreach': '@foreach (\$§ as \$item)\n    \n@endforeach',
      'if': '@if (§)\n    \n@endif',
      'section': "@section('§')\n    \n@endsection",
      'extends': "@extends('§')",
      'yield': "@yield('§')",
      'csrf': '@csrf',
    },
  ),

  // ------------------------------------------------------------ ASP / ASP.NET
  LanguageDef(
    id: 'asp',
    name: 'ASP (Classic)',
    extensions: ['asp', 'asa'],
    markup: true,
    serverLang: 'vbscript',
    serverBlocks: [ServerBlock(r'<%[=@]?', '%>', 'vbscript')],
    langSwitch: [(r'<%@\s*Language\s*=\s*"?JScript', 'javascript')],
    symbols: ['<%', '%>', '<%=', '"', '(', ')', '&', '=', '<', '>', '.', ',', "'", '_', ':'],
  ),
  LanguageDef(
    id: 'vbscript',
    name: 'VBScript',
    extensions: ['vbs'],
    lineComments: [r"'", r'\bREM\b'],
    strings: [r'"(?:""|[^"\n])*"?'],
    quoteChars: '"',
    keywords: _vbKeywords,
    caseInsensitive: true,
    functions: _vbFunctions,
    classes: ['Response', 'Request', 'Server', 'Session', 'Application', 'Err', 'ADODB.Connection', 'ADODB.Recordset', 'Scripting.FileSystemObject', 'Scripting.Dictionary'],
    members: _aspObjects,
    snippets: _vbSnippets,
    symbols: ['"', '(', ')', '&', '=', '<', '>', '.', ',', "'", '_', ':'],
  ),
  LanguageDef(
    id: 'aspnet',
    name: 'ASP.NET Web Forms',
    extensions: ['aspx', 'ascx', 'master', 'asmx', 'ashx', 'asax', 'svc'],
    markup: true,
    serverLang: 'csharp',
    serverBlocks: [
      ServerBlock(r'<%--', '--%>', 'commentlang'),
      ServerBlock(r'<%[=:#@$]?', '%>', 'csharp'),
    ],
    langSwitch: [(r'Language\s*=\s*"(?:VB|vb|VB\.NET)"', 'vbnet')],
    markupRules: [Rule(r'</?asp:[\w]+', Tok.tag, bold: true), Rule(r'runat="server"', Tok.tag)],
    symbols: ['<%', '%>', '<%=', '<%:', '<asp:', 'runat="server"', '"', '(', ')', '{', '}', ';', '.', '<', '>', '/', '='],
    snippets: {
      'page': '<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="§.aspx.cs" Inherits="" %>',
      'button': '<asp:Button ID="§" runat="server" Text="" OnClick="" />',
      'label': '<asp:Label ID="§" runat="server" Text="" />',
      'textbox': '<asp:TextBox ID="§" runat="server" />',
      'gridview': '<asp:GridView ID="§" runat="server" AutoGenerateColumns="true" />',
    },
  ),
  LanguageDef(
    id: 'razor',
    name: 'ASP.NET Razor (cshtml)',
    extensions: ['cshtml', 'razor', 'vbhtml'],
    markup: true,
    serverLang: 'csharp',
    serverBlocks: [
      ServerBlock(r'@\*', '*@', 'commentlang'),
      ServerBlock(r'@(?:code|functions)?\s*\{', '}', 'csharp', braces: true, inScripts: false),
      ServerBlock(r'@\(', ')', 'csharp', inScripts: false),
    ],
    markupRules: [
      Rule(r'@(?:if|else|foreach|for|while|switch|using|model|inject|page|section|await|try|catch|layout|inherits|namespace|implements|attribute|addTagHelper)\b', Tok.keyword, bold: true),
      Rule(r'@[A-Za-z_][\w.]*', Tok.variable),
      Rule(r'asp-[\w-]+', Tok.function),
    ],
    symbols: ['@', '@{', '}', '(', ')', '.', '<', '>', '/', '=', '"', ';', 'asp-'],
    snippets: {
      'model': '@model §',
      'foreach': '@foreach (var item in §)\n{\n    \n}',
      'if': '@if (§)\n{\n    \n}',
      'section': '@section Scripts {\n    §\n}',
      'form': '<form asp-action="§" method="post">\n    \n</form>',
    },
  ),
  LanguageDef(
    id: 'csharp',
    name: 'C#',
    extensions: ['cs', 'csx'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [r'\$?@"(?:""|[^"])*"?', r'"""[\s\S]*?(?:"""|$)', dqString, r"'(?:\\.|[^'\\\n])'?"],
    rules: [
      Rule(r'#(?:region|endregion|if|else|elif|endif|define|undef|pragma|nullable)\b[^\n]*', Tok.tag),
      Rule(r'\[(?:Http\w+|Route|Authorize|AllowAnonymous|ApiController|Required|Key|FromBody|FromQuery|FromRoute|FromForm|ValidateAntiForgeryToken|Produces\w*|Table|Column|StringLength|MaxLength|Range|EmailAddress|Display|Serializable|Obsolete|Fact|Theory|Test|TestMethod|JsonPropertyName|BindProperty|Area|NotMapped|ForeignKey)\b[^\]\n]*\]', Tok.tag),
    ],
    keywords: _csKeywords,
    types: _csTypes,
    constants: {'true', 'false', 'null'},
    classes: _csClasses,
    members: _csMembers,
    snippets: _csSnippets,
    capitalizedTypes: true,
    symbols: _cSymbols,
  ),
  LanguageDef(
    id: 'vbnet',
    name: 'VB.NET',
    extensions: ['vb'],
    lineComments: [r"'", r'\bREM\b'],
    strings: [r'"(?:""|[^"\n])*"?'],
    quoteChars: '"',
    keywords: _vbKeywords,
    caseInsensitive: true,
    functions: _vbFunctions,
    classes: _csClasses,
    members: _csMembers,
    snippets: _vbSnippets,
    symbols: ['"', '(', ')', '&', '=', '<', '>', '.', ',', "'", '_', ':'],
  ),

  // ------------------------------------------------------------ Java / JSP / Kotlin
  LanguageDef(
    id: 'java',
    name: 'Java',
    extensions: ['java'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [tripleDq, dqString, r"'(?:\\.|[^'\\\n])'?"],
    rules: [Rule(r'@[A-Za-z_][\w.]*', Tok.tag)],
    keywords: _javaKeywords,
    types: _javaTypes,
    constants: {'true', 'false', 'null'},
    classes: _javaClasses,
    members: _javaMembers,
    snippets: _javaSnippets,
    capitalizedTypes: true,
    symbols: _cSymbols,
  ),
  LanguageDef(
    id: 'jsp',
    name: 'JSP (Java Server Pages)',
    extensions: ['jsp', 'jspf', 'tag'],
    markup: true,
    serverLang: 'java',
    serverBlocks: [
      ServerBlock(r'<%--', '--%>', 'commentlang'),
      ServerBlock(r'<%[=!@]?', '%>', 'java'),
    ],
    markupRules: [
      Rule(r'[$#]\{[^}\n]*\}', Tok.variable),
      Rule(r'</?(?:c|fmt|fn|sql|x|jsp|spring|form):[\w-]+', Tok.tag, bold: true),
    ],
    symbols: ['<%', '%>', '<%=', r'${', '}', '<c:', '"', '(', ')', ';', '.', '<', '>', '/', '='],
    snippets: {
      'page': '<%@ page contentType="text/html;charset=UTF-8" language="java" %>',
      'taglib': '<%@ taglib prefix="c" uri="jakarta.tags.core" %>',
      'foreach': '<c:forEach var="item" items="\${§}">\n    \n</c:forEach>',
      'if': '<c:if test="\${§}">\n    \n</c:if>',
    },
  ),
  LanguageDef(
    id: 'kotlin',
    name: 'Kotlin',
    extensions: ['kt', 'kts'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [tripleDq, dqString, r"'(?:\\.|[^'\\\n])'?"],
    rules: [Rule(r'@[A-Za-z_][\w.]*', Tok.tag)],
    keywords: {
      'as', 'break', 'class', 'continue', 'do', 'else', 'for', 'fun', 'if', 'in', 'interface', 'is', 'object',
      'package', 'return', 'super', 'this', 'throw', 'try', 'typealias', 'val', 'var', 'when', 'while', 'by',
      'catch', 'constructor', 'finally', 'get', 'import', 'init', 'set', 'where', 'abstract', 'data', 'enum',
      'open', 'override', 'private', 'protected', 'public', 'internal', 'sealed', 'suspend', 'companion',
      'lateinit', 'inline', 'const', 'operator',
    },
    constants: {'true', 'false', 'null'},
    functions: ['println', 'print', 'listOf', 'mutableListOf', 'mapOf', 'mutableMapOf', 'setOf', 'arrayOf', 'lazy', 'require', 'check', 'error', 'repeat', 'run', 'let', 'apply', 'also', 'with'],
    capitalizedTypes: true,
    symbols: _cSymbols,
  ),

  // ------------------------------------------------------------ Diğer sunucu dilleri
  LanguageDef(
    id: 'python',
    name: 'Python',
    extensions: ['py', 'pyw', 'wsgi'],
    lineComments: hashLine,
    strings: [tripleDq, tripleSq, dqString, sqString],
    rules: [Rule(r'@[A-Za-z_][\w.]*', Tok.tag)],
    keywords: _pyKeywords,
    functions: _pyFunctions,
    classes: ['Exception', 'ValueError', 'TypeError', 'KeyError', 'IndexError', 'object', 'dict', 'list'],
    members: {
      'os': ['path', 'environ', 'getenv', 'listdir', 'mkdir', 'makedirs', 'remove', 'rename', 'getcwd', 'walk'],
      'os.path': ['join', 'exists', 'isfile', 'isdir', 'basename', 'dirname', 'splitext', 'abspath', 'getsize'],
      'json': ['loads', 'dumps', 'load', 'dump'],
      'datetime': ['datetime', 'date', 'timedelta', 'now', 'today', 'strftime', 'strptime'],
      're': ['match', 'search', 'findall', 'sub', 'compile', 'split', 'fullmatch'],
      '*': [
        'append', 'extend', 'insert', 'pop', 'remove', 'sort', 'index', 'count', 'keys', 'values', 'items', 'get',
        'update', 'setdefault', 'split', 'join', 'strip', 'replace', 'lower', 'upper', 'startswith', 'endswith',
        'format', 'encode', 'decode', 'read', 'write', 'readlines', 'close',
      ],
    },
    snippets: {
      'def': 'def §():\n    pass',
      'class': 'class §:\n    def __init__(self):\n        pass',
      'if': 'if §:\n    ',
      'for': 'for item in §:\n    ',
      'while': 'while §:\n    ',
      'try': 'try:\n    §\nexcept Exception as e:\n    print(e)',
      'with': "with open('§') as f:\n    data = f.read()",
      'main': "if __name__ == '__main__':\n    §",
    },
    symbols: ['⇥', ':', '(', ')', '[', ']', '{', '}', '"', "'", '=', '.', ',', '_', '#', '@', '<', '>', '*', '-'],
  ),
  LanguageDef(
    id: 'ruby',
    name: 'Ruby',
    extensions: ['rb', 'rake', 'gemspec', 'ru'],
    lineComments: hashLine,
    blockComments: [('=begin', '=end')],
    rules: [
      Rule(r'@{1,2}[A-Za-z_]\w*', Tok.variable),
      Rule(r'\$[A-Za-z_]\w*', Tok.variable),
      Rule(r':[A-Za-z_]\w*[?!]?', Tok.constant),
    ],
    keywords: {
      'BEGIN', 'END', 'alias', 'and', 'begin', 'break', 'case', 'class', 'def', 'defined?', 'do', 'else', 'elsif',
      'end', 'ensure', 'for', 'if', 'in', 'module', 'next', 'not', 'or', 'redo', 'rescue', 'retry', 'return',
      'self', 'super', 'then', 'undef', 'unless', 'until', 'when', 'while', 'yield', 'require', 'include',
      'attr_accessor', 'attr_reader', 'attr_writer', 'puts', 'private', 'protected', 'public', 'lambda', 'proc',
    },
    constants: {'true', 'false', 'nil'},
    capitalizedTypes: true,
    snippets: {
      'def': 'def §\n  \nend',
      'class': 'class §\n  def initialize\n  end\nend',
      'each': '§.each do |item|\n  \nend',
      'if': 'if §\n  \nend',
    },
  ),
  LanguageDef(
    id: 'erb',
    name: 'Ruby ERB (Rails)',
    extensions: ['erb', 'rhtml', 'html.erb'],
    markup: true,
    serverLang: 'ruby',
    serverBlocks: [
      ServerBlock(r'<%#', '%>', 'commentlang'),
      ServerBlock(r'<%[=-]?', '%>', 'ruby'),
    ],
    symbols: ['<%', '%>', '<%=', '@', ':', '(', ')', '"', "'", '<', '>', '/', '=', '|', '.'],
  ),
  LanguageDef(
    id: 'ejs',
    name: 'EJS (Node.js şablon)',
    extensions: ['ejs'],
    markup: true,
    serverLang: 'javascript',
    serverBlocks: [
      ServerBlock(r'<%#', '%>', 'commentlang'),
      ServerBlock(r'<%[=_-]?', '%>', 'javascript'),
    ],
    symbols: ['<%', '%>', '<%=', '<%-', '(', ')', '{', '}', '"', "'", '<', '>', '/', '=', '.'],
  ),
  LanguageDef(
    id: 'perl',
    name: 'Perl / CGI',
    extensions: ['pl', 'pm', 'cgi', 't'],
    lineComments: hashLine,
    rules: [Rule(r'[$@%][A-Za-z_][\w:]*', Tok.variable)],
    keywords: {
      'my', 'our', 'local', 'sub', 'if', 'elsif', 'else', 'unless', 'while', 'until', 'for', 'foreach', 'last',
      'next', 'redo', 'return', 'use', 'require', 'package', 'print', 'printf', 'die', 'warn', 'eq', 'ne', 'lt',
      'gt', 'le', 'ge', 'and', 'or', 'not', 'qw', 'strict', 'warnings',
    },
    functions: ['chomp', 'split', 'join', 'push', 'pop', 'shift', 'unshift', 'keys', 'values', 'open', 'close', 'length', 'substr', 'sprintf', 'defined', 'exists', 'delete', 'scalar', 'sort', 'map', 'grep'],
  ),
  LanguageDef(
    id: 'go',
    name: 'Go',
    extensions: ['go'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [dqString, btString, r"'(?:\\.|[^'\\\n])+'?"],
    keywords: {
      'break', 'case', 'chan', 'const', 'continue', 'default', 'defer', 'else', 'fallthrough', 'for', 'func',
      'go', 'goto', 'if', 'import', 'interface', 'map', 'package', 'range', 'return', 'select', 'struct',
      'switch', 'type', 'var',
    },
    types: {'bool', 'byte', 'error', 'float32', 'float64', 'int', 'int8', 'int16', 'int32', 'int64', 'rune', 'string', 'uint', 'uint8', 'uint16', 'uint32', 'uint64', 'any'},
    constants: {'true', 'false', 'nil', 'iota'},
    functions: ['append', 'cap', 'close', 'copy', 'delete', 'len', 'make', 'new', 'panic', 'print', 'println', 'recover'],
    members: {
      'fmt': ['Println', 'Printf', 'Sprintf', 'Print', 'Errorf', 'Fprintf', 'Sprint'],
      'http': ['HandleFunc', 'ListenAndServe', 'Get', 'Post', 'NewRequest', 'StatusOK', 'Error', 'ResponseWriter', 'Request'],
      'strings': ['Contains', 'Split', 'Join', 'Replace', 'ToLower', 'ToUpper', 'TrimSpace', 'HasPrefix', 'HasSuffix'],
    },
    symbols: _cSymbols,
  ),
  LanguageDef(
    id: 'cfml',
    name: 'ColdFusion (CFML)',
    extensions: ['cfm', 'cfc', 'cfml'],
    markup: true,
    caseInsensitive: true,
    markupRules: [Rule(r'</?cf[\w]+', Tok.tag, bold: true), Rule(r'#[\w.()\[\]"]+#', Tok.variable)],
    symbols: ['<cf', '#', '"', '(', ')', '<', '>', '/', '='],
  ),

  // ------------------------------------------------------------ Şablon motorları / framework'ler
  LanguageDef(
    id: 'vue',
    name: 'Vue (SFC)',
    extensions: ['vue'],
    markup: true,
    serverLang: 'javascript',
    serverBlocks: [ServerBlock(r'\{\{', '}}', 'javascript', inScripts: false)],
    markupRules: [Rule(r'(?:v-[\w-]+|[:@#][\w.-]+)(?==)', Tok.function)],
    symbols: ['{{ ', ' }}', '<', '>', '/', '=', '"', ':', '@', 'v-', '(', ')', '{', '}', '.', ';'],
    snippets: {
      'vue': '<template>\n  <div>§</div>\n</template>\n\n<script setup>\nimport { ref } from \'vue\'\n</script>\n\n<style scoped>\n</style>',
    },
    starter: '<template>\n  <div></div>\n</template>\n\n<script setup>\nimport { ref } from \'vue\'\n</script>\n\n<style scoped>\n</style>\n',
  ),
  LanguageDef(
    id: 'svelte',
    name: 'Svelte',
    extensions: ['svelte'],
    markup: true,
    serverLang: 'javascript',
    serverBlocks: [ServerBlock(r'\{[#:/@]?', '}', 'javascript', inScripts: false)],
    markupRules: [Rule(r'(?:on|bind|class|use|transition):[\w-]+', Tok.function)],
    symbols: ['{', '}', '{#if ', '{/if}', '<', '>', '/', '=', '"', ':', '(', ')', ';', '.'],
  ),
  LanguageDef(
    id: 'twig',
    name: 'Twig / Jinja / Nunjucks / Liquid',
    extensions: ['twig', 'jinja', 'jinja2', 'j2', 'njk', 'liquid', 'volt'],
    markup: true,
    serverLang: 'jinjacode',
    serverBlocks: [
      ServerBlock(r'\{#', '#}', 'commentlang'),
      ServerBlock(r'\{%-?', '%}', 'jinjacode'),
      ServerBlock(r'\{\{-?', '}}', 'jinjacode'),
    ],
    symbols: ['{{ ', ' }}', '{% ', ' %}', '|', '(', ')', '"', "'", '<', '>', '/', '=', '.'],
    snippets: {
      'for': '{% for item in § %}\n    \n{% endfor %}',
      'if': '{% if § %}\n    \n{% endif %}',
      'block': '{% block § %}\n    \n{% endblock %}',
      'extends': "{% extends '§' %}",
      'include': "{% include '§' %}",
    },
  ),
  LanguageDef(
    id: 'handlebars',
    name: 'Handlebars / Mustache',
    extensions: ['hbs', 'handlebars', 'mustache'],
    markup: true,
    serverLang: 'jinjacode',
    serverBlocks: [
      ServerBlock(r'\{\{!--', '--}}', 'commentlang'),
      ServerBlock(r'\{\{!', '}}', 'commentlang'),
      ServerBlock(r'\{\{\{?[#/^>]?', '}}', 'jinjacode'),
    ],
    symbols: ['{{', '}}', '{{#', '{{/', '"', '<', '>', '/', '=', '.'],
  ),
  LanguageDef(
    id: 'jinjacode',
    name: 'Şablon ifadesi',
    hidden: true,
    keywords: {
      'for', 'endfor', 'in', 'if', 'elif', 'else', 'endif', 'block', 'endblock', 'extends', 'include', 'import',
      'from', 'macro', 'endmacro', 'set', 'with', 'endwith', 'not', 'and', 'or', 'is', 'as', 'filter',
      'endfilter', 'raw', 'endraw', 'each', 'unless', 'assign', 'capture', 'endcapture', 'embed', 'endembed',
      'apply', 'endapply', 'autoescape', 'endautoescape', 'spaceless', 'call', 'loop', 'this',
    },
    constants: {'true', 'false', 'none', 'null', 'True', 'False', 'None'},
    rules: [Rule(r'\|\s*[A-Za-z_]\w*', Tok.function)],
  ),
  LanguageDef(
    id: 'commentlang',
    name: 'Yorum',
    hidden: true,
    strings: [],
    rules: [Rule(r'[\s\S]+', Tok.comment, italic: true)],
  ),

  // ------------------------------------------------------------ Veri / yapılandırma
  LanguageDef(
    id: 'sql',
    name: 'SQL (MySQL / MSSQL / PostgreSQL)',
    extensions: ['sql', 'mysql', 'pgsql', 'ddl', 'dml'],
    lineComments: [r'--', r'#'],
    blockComments: cBlock,
    strings: [sqString, dqString, r'`[^`\n]*`?'],
    rules: [Rule(r'@{1,2}[A-Za-z_]\w*', Tok.variable)],
    caseInsensitive: true,
    keywords: {
      'select', 'from', 'where', 'and', 'or', 'not', 'insert', 'into', 'values', 'update', 'set', 'delete',
      'create', 'table', 'drop', 'alter', 'add', 'column', 'index', 'primary', 'key', 'foreign', 'references',
      'join', 'inner', 'left', 'right', 'outer', 'full', 'cross', 'on', 'as', 'group', 'by', 'order', 'having',
      'limit', 'offset', 'distinct', 'union', 'all', 'in', 'between', 'like', 'is', 'exists', 'case', 'when',
      'then', 'else', 'end', 'asc', 'desc', 'default', 'unique', 'auto_increment', 'identity', 'database',
      'view', 'procedure', 'function', 'trigger', 'begin', 'commit', 'rollback', 'transaction', 'grant',
      'revoke', 'use', 'if', 'declare', 'exec', 'execute', 'return', 'returns', 'engine', 'charset', 'collate',
      'top', 'with', 'replace', 'truncate', 'constraint', 'check', 'cascade', 'show', 'describe', 'explain',
    },
    types: {
      'int', 'integer', 'bigint', 'smallint', 'tinyint', 'decimal', 'numeric', 'float', 'double', 'real', 'bit',
      'char', 'varchar', 'nvarchar', 'nchar', 'text', 'ntext', 'longtext', 'mediumtext', 'date', 'datetime',
      'datetime2', 'timestamp', 'time', 'year', 'boolean', 'bool', 'blob', 'json', 'uuid', 'serial', 'enum',
    },
    constants: {'null', 'true', 'false', 'current_timestamp'},
    functions: [
      'COUNT', 'SUM', 'AVG', 'MIN', 'MAX', 'NOW', 'CONCAT', 'COALESCE', 'IFNULL', 'ISNULL', 'NULLIF', 'LENGTH',
      'SUBSTRING', 'UPPER', 'LOWER', 'TRIM', 'ROUND', 'DATE_FORMAT', 'DATEADD', 'DATEDIFF', 'GETDATE', 'CAST',
      'CONVERT', 'GROUP_CONCAT', 'STRING_AGG', 'ROW_NUMBER', 'RANK', 'LAST_INSERT_ID', 'SCOPE_IDENTITY',
    ],
    snippets: {
      'sel': 'SELECT § FROM  WHERE ;',
      'ins': 'INSERT INTO § () VALUES ();',
      'upd': 'UPDATE § SET  WHERE ;',
      'del': 'DELETE FROM § WHERE ;',
      'ct': 'CREATE TABLE § (\n    id INT AUTO_INCREMENT PRIMARY KEY,\n    created_at DATETIME DEFAULT CURRENT_TIMESTAMP\n);',
    },
    symbols: ['*', ',', '(', ')', ';', "'", '=', '<', '>', '.', '`', '%', '_', '-'],
  ),
  LanguageDef(
    id: 'yaml',
    name: 'YAML',
    extensions: ['yml', 'yaml'],
    lineComments: hashLine,
    rules: [Rule(r'[\w.-]+(?=:(?:\s|$))', Tok.variable), Rule(r'&[\w-]+|\*[\w-]+', Tok.tag)],
    constants: {'true', 'false', 'null', 'yes', 'no', 'on', 'off'},
    symbols: [':', '-', '"', "'", '#', '|', '>', '[', ']', '{', '}', '⇥'],
  ),
  LanguageDef(
    id: 'config',
    name: 'Yapılandırma (.htaccess, .env, ini, nginx)',
    extensions: ['ini', 'conf', 'cfg', 'env', 'htaccess', 'properties', 'toml', 'htpasswd', 'editorconfig', 'gitignore'],
    lineComments: [r'#', r';'],
    rules: [
      Rule(r'\[[^\]\n]+\]', Tok.tag),
      Rule(r'[A-Za-z_][\w.-]*(?=\s*=)', Tok.variable),
      Rule(r'%\{[^}\n]*\}|\$\{?[\w]+\}?', Tok.variable),
    ],
    keywords: {
      'RewriteEngine', 'RewriteRule', 'RewriteCond', 'RewriteBase', 'Options', 'Header', 'Redirect',
      'RedirectMatch', 'ErrorDocument', 'AddType', 'AddHandler', 'DirectoryIndex', 'Require', 'Deny', 'Allow',
      'Order', 'SetEnv', 'php_value', 'php_flag', 'ExpiresActive', 'ExpiresByType', 'AuthType', 'AuthName',
      'AuthUserFile', 'FilesMatch', 'IfModule', 'Files', 'server', 'location', 'listen', 'root', 'index',
      'server_name', 'proxy_pass', 'try_files', 'return', 'rewrite', 'include', 'fastcgi_pass', 'add_header',
      'ssl_certificate', 'ssl_certificate_key', 'gzip', 'upstream', 'error_page', 'access_log', 'error_log',
    },
    constants: {'On', 'Off', 'on', 'off', 'true', 'false', 'yes', 'no'},
    symbols: ['=', '#', '"', '[', ']', '/', '.', '^', r'$', '(', ')', '*', '{', '}', ';'],
  ),
  LanguageDef(
    id: 'shell',
    name: 'Shell / Bash',
    extensions: ['sh', 'bash', 'zsh', 'ksh', 'command', 'dockerfile'],
    lineComments: hashLine,
    rules: [Rule(r'\$\{[^}\n]*\}|\$[\w@#?$!*-]', Tok.variable)],
    keywords: {
      'if', 'then', 'else', 'elif', 'fi', 'for', 'in', 'do', 'done', 'while', 'until', 'case', 'esac', 'function',
      'return', 'exit', 'export', 'local', 'readonly', 'source', 'echo', 'cd', 'set', 'unset', 'shift',
      'FROM', 'RUN', 'CMD', 'COPY', 'ADD', 'WORKDIR', 'ENV', 'EXPOSE', 'ENTRYPOINT', 'ARG', 'VOLUME', 'USER',
    },
    functions: ['ls', 'grep', 'sed', 'awk', 'cat', 'chmod', 'chown', 'mkdir', 'rm', 'cp', 'mv', 'tar', 'curl', 'wget', 'sudo', 'systemctl', 'git', 'npm', 'composer', 'php', 'find', 'tail'],
    symbols: [r'$', '|', '>', '<', '&', ';', '"', "'", '-', '/', '~', '*', '[', ']', '{', '}', '(', ')', '='],
  ),
  LanguageDef(
    id: 'markdown',
    name: 'Markdown',
    extensions: ['md', 'markdown', 'mdx'],
    strings: [],
    rules: [
      Rule(r'#{1,6} [^\n]*', Tok.keyword, bold: true),
      Rule(r'```[\s\S]*?(?:```|$)|`[^`\n]*`', Tok.string),
      Rule(r'\*\*[^*\n]+\*\*|__[^_\n]+__', Tok.constant, bold: true),
      Rule(r'!?\[[^\]\n]*\]\([^)\n]*\)', Tok.function),
      Rule(r'(?:(?<=\n)|^)[ \t]*(?:[-*+]|\d+\.)(?=\s)', Tok.operator),
      Rule(r'> [^\n]*', Tok.comment, italic: true),
    ],
    symbols: ['#', '*', '`', '-', '[', ']', '(', ')', '>', '!', '_', '|'],
  ),
  LanguageDef(
    id: 'dart',
    name: 'Dart',
    extensions: ['dart'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [tripleDq, tripleSq, dqString, sqString],
    rules: [Rule(r'@[A-Za-z_]\w*', Tok.tag)],
    keywords: {
      'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch', 'class', 'const', 'continue',
      'default', 'do', 'else', 'enum', 'export', 'extends', 'extension', 'factory', 'final', 'finally', 'for',
      'get', 'if', 'implements', 'import', 'in', 'is', 'late', 'library', 'mixin', 'new', 'on', 'part',
      'required', 'return', 'sealed', 'set', 'static', 'super', 'switch', 'this', 'throw', 'try', 'typedef',
      'var', 'void', 'while', 'with', 'yield', 'base', 'interface',
    },
    types: {'int', 'double', 'num', 'bool', 'dynamic', 'String', 'List', 'Map', 'Set', 'Future', 'Stream', 'Object'},
    constants: {'true', 'false', 'null'},
    capitalizedTypes: true,
    symbols: _cSymbols,
  ),
  LanguageDef(
    id: 'c',
    name: 'C / C++',
    extensions: ['c', 'h', 'cpp', 'hpp', 'cc', 'cxx'],
    lineComments: cLine,
    blockComments: cBlock,
    strings: [dqString, r"'(?:\\.|[^'\\\n])+'?"],
    rules: [Rule(r'#\s*\w+[^\n]*', Tok.tag)],
    keywords: {
      'auto', 'break', 'case', 'const', 'continue', 'default', 'do', 'else', 'enum', 'extern', 'for', 'goto',
      'if', 'inline', 'register', 'return', 'sizeof', 'static', 'struct', 'switch', 'typedef', 'union',
      'volatile', 'while', 'class', 'namespace', 'template', 'typename', 'public', 'private', 'protected',
      'virtual', 'new', 'delete', 'using', 'try', 'catch', 'throw', 'nullptr', 'this', 'constexpr',
    },
    types: {'char', 'short', 'int', 'long', 'float', 'double', 'void', 'signed', 'unsigned', 'bool', 'size_t', 'auto'},
    constants: {'true', 'false', 'NULL'},
    symbols: _cSymbols,
  ),
];

// ---------------------------------------------------------------------------
// CSS verisi (renklendirme + tamamlama ortak)
// ---------------------------------------------------------------------------

const _cssRules = [
  Rule(r'#[0-9a-fA-F]{3,8}\b', Tok.number),
  Rule(r'-?(?:\d+\.?\d*|\.\d+)(?:px|em|rem|%|vh|vw|vmin|vmax|svh|dvh|s|ms|deg|rad|turn|fr|ch|ex|pt|pc|cm|mm|in|dpi|dppx|x)?\b%?', Tok.number),
  Rule(r'@[\w-]+', Tok.keyword, bold: true),
  Rule(r'--[\w-]+', Tok.variable),
  Rule(r'!important', Tok.keyword, bold: true),
  Rule(r'[A-Za-z-]+(?=\s*:(?!:)[^{};\n]*[;}\n])', Tok.function),
  Rule(r'::?[A-Za-z-]+(?:\([^)\n]*\))?', Tok.tag),
  Rule(r'[.#][A-Za-z_-][\w-]*', Tok.tag),
];

const _cssValues = {
  'inherit', 'initial', 'unset', 'revert', 'none', 'auto', 'block', 'inline', 'inline-block', 'flex',
  'inline-flex', 'grid', 'inline-grid', 'contents', 'hidden', 'visible', 'scroll', 'absolute', 'relative',
  'fixed', 'sticky', 'static', 'center', 'left', 'right', 'top', 'bottom', 'bold', 'normal', 'italic',
  'solid', 'dashed', 'dotted', 'transparent', 'currentColor', 'pointer', 'row', 'column', 'wrap', 'nowrap',
  'space-between', 'space-around', 'space-evenly', 'flex-start', 'flex-end', 'stretch', 'baseline', 'cover',
  'contain', 'no-repeat', 'repeat', 'ease', 'ease-in', 'ease-out', 'ease-in-out', 'linear', 'infinite',
  'uppercase', 'lowercase', 'capitalize', 'underline', 'white', 'black', 'red', 'blue', 'green', 'gray',
  'border-box', 'content-box', 'important',
};

const _cssSnippets = {
  'flexc': 'display: flex;\njustify-content: center;\nalign-items: center;',
  'grid': 'display: grid;\ngrid-template-columns: repeat(§, 1fr);\ngap: 1rem;',
  'media': '@media (max-width: §px) {\n    \n}',
  'keyframes': '@keyframes § {\n    from {}\n    to {}\n}',
  'root': ':root {\n    --§: ;\n}',
  'import': "@import url('§');",
  'fontface': "@font-face {\n    font-family: '§';\n    src: url('') format('woff2');\n}",
};

/// CSS özellikleri (tamamlama).
const cssProperties = [
  'align-content', 'align-items', 'align-self', 'animation', 'animation-delay', 'animation-duration',
  'animation-name', 'aspect-ratio', 'backdrop-filter', 'background', 'background-color', 'background-image',
  'background-position', 'background-repeat', 'background-size', 'border', 'border-bottom', 'border-color',
  'border-left', 'border-radius', 'border-right', 'border-style', 'border-top', 'border-width', 'bottom',
  'box-shadow', 'box-sizing', 'clear', 'clip-path', 'color', 'column-gap', 'content', 'cursor', 'display',
  'filter', 'flex', 'flex-basis', 'flex-direction', 'flex-grow', 'flex-shrink', 'flex-wrap', 'float', 'font',
  'font-family', 'font-size', 'font-style', 'font-weight', 'gap', 'grid-area', 'grid-column',
  'grid-template-areas', 'grid-template-columns', 'grid-template-rows', 'height', 'inset', 'justify-content',
  'justify-items', 'left', 'letter-spacing', 'line-height', 'list-style', 'margin', 'margin-bottom',
  'margin-left', 'margin-right', 'margin-top', 'max-height', 'max-width', 'min-height', 'min-width',
  'object-fit', 'opacity', 'order', 'outline', 'overflow', 'overflow-x', 'overflow-y', 'padding',
  'padding-bottom', 'padding-left', 'padding-right', 'padding-top', 'place-items', 'pointer-events',
  'position', 'right', 'row-gap', 'scroll-behavior', 'text-align', 'text-decoration', 'text-overflow',
  'text-shadow', 'text-transform', 'top', 'transform', 'transition', 'user-select', 'vertical-align',
  'visibility', 'white-space', 'width', 'word-break', 'z-index',
];

/// Özelliğe göre değer önerileri.
const cssValueMap = <String, List<String>>{
  'display': ['block', 'inline', 'inline-block', 'flex', 'inline-flex', 'grid', 'none', 'contents'],
  'position': ['static', 'relative', 'absolute', 'fixed', 'sticky'],
  'justify-content': ['flex-start', 'flex-end', 'center', 'space-between', 'space-around', 'space-evenly'],
  'align-items': ['flex-start', 'flex-end', 'center', 'stretch', 'baseline'],
  'flex-direction': ['row', 'row-reverse', 'column', 'column-reverse'],
  'flex-wrap': ['wrap', 'nowrap', 'wrap-reverse'],
  'text-align': ['left', 'right', 'center', 'justify'],
  'font-weight': ['normal', 'bold', '300', '400', '500', '600', '700', '800'],
  'overflow': ['visible', 'hidden', 'scroll', 'auto'],
  'cursor': ['pointer', 'default', 'text', 'move', 'not-allowed', 'grab'],
  'box-sizing': ['border-box', 'content-box'],
  'visibility': ['visible', 'hidden'],
  'text-transform': ['uppercase', 'lowercase', 'capitalize', 'none'],
  'object-fit': ['cover', 'contain', 'fill', 'none'],
  'white-space': ['normal', 'nowrap', 'pre', 'pre-wrap'],
  '*': ['inherit', 'initial', 'auto', 'none', 'var(--§)', 'calc(§)', 'rgba(§)', 'url(§)', 'linear-gradient(§)', 'transparent'],
};

/// HTML etiketleri (tamamlama).
const htmlTags = [
  'a', 'abbr', 'article', 'aside', 'audio', 'b', 'blockquote', 'body', 'br', 'button', 'canvas', 'caption',
  'code', 'col', 'datalist', 'dd', 'details', 'dialog', 'div', 'dl', 'dt', 'em', 'embed', 'fieldset',
  'figcaption', 'figure', 'footer', 'form', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'head', 'header', 'hr', 'html',
  'i', 'iframe', 'img', 'input', 'label', 'legend', 'li', 'link', 'main', 'mark', 'meta', 'nav', 'noscript',
  'object', 'ol', 'optgroup', 'option', 'output', 'p', 'picture', 'pre', 'progress', 'section', 'select',
  'slot', 'small', 'source', 'span', 'strong', 'style', 'sub', 'summary', 'sup', 'svg', 'table', 'tbody', 'td',
  'template', 'textarea', 'tfoot', 'th', 'thead', 'time', 'title', 'tr', 'track', 'u', 'ul', 'video',
];
const htmlVoidTags = {'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'source', 'track', 'wbr'};

const htmlAttributes = [
  'id', 'class', 'style', 'href', 'src', 'alt', 'title', 'type', 'name', 'value', 'placeholder', 'action',
  'method', 'target', 'rel', 'for', 'checked', 'disabled', 'readonly', 'required', 'selected', 'multiple',
  'autocomplete', 'autofocus', 'width', 'height', 'loading', 'lang', 'charset', 'content', 'role', 'tabindex',
  'hidden', 'colspan', 'rowspan', 'min', 'max', 'step', 'pattern', 'maxlength', 'accept', 'enctype', 'download',
  'defer', 'async', 'crossorigin', 'integrity', 'srcset', 'sizes', 'controls', 'autoplay', 'loop', 'muted',
  'poster', 'onclick', 'onchange', 'onsubmit', 'oninput', 'onload', 'data-', 'aria-label', 'aria-hidden',
];

/// PHP süper global değişkenleri (tamamlama).
const phpSuperGlobals = [
  r'$_GET', r'$_POST', r'$_REQUEST', r'$_SERVER', r'$_SESSION', r'$_COOKIE', r'$_FILES', r'$_ENV',
  r'$GLOBALS', r'$this',
];
