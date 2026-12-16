import 'language.dart';

/// Belgede kullanılan bir kütüphane / framework.
/// Algılanınca o kütüphanenin fonksiyonları, sınıfları, üyeleri ve CSS sınıfları
/// otomatik tamamlamaya eklenir.
class LibraryDef {
  const LibraryDef({
    required this.id,
    required this.name,
    required this.detect,
    required this.langs,
    this.words = const [],
    this.classes = const [],
    this.members = const {},
    this.snippets = const {},
    this.cssClasses = const [],
  });

  final String id;
  final String name;

  /// Belgede bunlardan biri geçerse kütüphane algılanır (regex).
  final List<String> detect;

  /// Önerilerin geçerli olduğu dil kimlikleri (`html` = işaretleme / class="").
  final Set<String> langs;

  final List<String> words; // fonksiyon / yardımcılar
  final List<String> classes;
  final Map<String, List<String>> members;
  final Map<String, String> snippets;
  final List<String> cssClasses;
}

class Libraries {
  static final Map<String, RegExp> _re = {};

  /// Metinde geçen kütüphaneleri bulur.
  static List<LibraryDef> detect(String text) {
    final sample = text.length > 300000 ? text.substring(0, 300000) : text;
    final out = <LibraryDef>[];
    for (final lib in all) {
      for (final d in lib.detect) {
        final re = _re.putIfAbsent(d, () => RegExp(d, caseSensitive: false));
        if (re.hasMatch(sample)) {
          out.add(lib);
          break;
        }
      }
    }
    return out;
  }

  static const all = <LibraryDef>[
    // ----------------------------------------------------------- JavaScript
    LibraryDef(
      id: 'jquery',
      name: 'jQuery',
      detect: [r'jquery[\w.-]*\.js', r'''from\s+['"]jquery['"]''', r'''require\(\s*['"]jquery['"]''', r'\$\(\s*document\s*\)\.ready', r'jQuery\('],
      langs: {'javascript', 'typescript', 'html'},
      words: ['jQuery'],
      members: {
        r'$': ['ajax', 'get', 'post', 'getJSON', 'each', 'extend', 'map', 'grep', 'inArray', 'isArray', 'trim', 'parseJSON', 'when', 'Deferred', 'fn', 'noConflict', 'param', 'proxy'],
        'jQuery': ['ajax', 'get', 'post', 'getJSON', 'each', 'extend', 'map', 'fn', 'noConflict'],
        r'$()': [
          'on', 'off', 'click', 'change', 'submit', 'keyup', 'keydown', 'hover', 'ready', 'val', 'text', 'html',
          'attr', 'removeAttr', 'prop', 'data', 'css', 'addClass', 'removeClass', 'toggleClass', 'hasClass', 'show',
          'hide', 'toggle', 'fadeIn', 'fadeOut', 'fadeToggle', 'slideUp', 'slideDown', 'slideToggle', 'animate',
          'append', 'prepend', 'after', 'before', 'remove', 'empty', 'find', 'closest', 'parent', 'parents',
          'children', 'siblings', 'next', 'prev', 'first', 'last', 'eq', 'each', 'trigger', 'serialize',
          'serializeArray', 'load', 'width', 'height', 'offset', 'scrollTop', 'focus', 'blur', 'is', 'not',
          'filter', 'clone', 'wrap', 'replaceWith', 'index', 'length',
        ],
      },
      snippets: {
        'ready': r'$(function () {' '\n    §\n});',
        'jqajax': "\$.ajax({\n    url: '§',\n    method: 'POST',\n    data: {},\n    dataType: 'json',\n    success: function (res) {\n        \n    },\n    error: function (xhr) {\n        console.error(xhr);\n    }\n});",
        'jqon': "\$('§').on('click', function (e) {\n    e.preventDefault();\n    \n});",
      },
    ),
    LibraryDef(
      id: 'react',
      name: 'React',
      detect: [r'''from\s+['"]react['"]''', r'''require\(\s*['"]react['"]''', r'React\.createElement', r'react(?:\.production|\.development)?(?:\.min)?\.js'],
      langs: {'javascript', 'typescript'},
      words: [
        'useState', 'useEffect', 'useRef', 'useMemo', 'useCallback', 'useContext', 'useReducer', 'useLayoutEffect',
        'useId', 'useTransition', 'useDeferredValue', 'createContext', 'forwardRef', 'memo', 'lazy', 'Suspense',
        'Fragment', 'StrictMode', 'createRoot', 'className', 'onClick', 'onChange', 'onSubmit', 'props', 'children',
      ],
      members: {
        'React': ['useState', 'useEffect', 'useRef', 'useMemo', 'useCallback', 'useContext', 'createElement', 'Fragment', 'StrictMode', 'memo', 'forwardRef', 'lazy', 'Suspense', 'createContext'],
        'ReactDOM': ['createRoot', 'render', 'createPortal', 'hydrateRoot'],
      },
      snippets: {
        'rfc': 'export default function §() {\n    return (\n        <div></div>\n    );\n}',
        'us': 'const [§, set] = useState();',
        'ue': 'useEffect(() => {\n    §\n}, []);',
      },
    ),
    LibraryDef(
      id: 'vue',
      name: 'Vue.js',
      detect: [r'''from\s+['"]vue['"]''', r'vue(?:\.global|\.esm-browser)?(?:\.prod)?(?:\.min)?\.js', r'createApp\(', r'<template>'],
      langs: {'javascript', 'typescript', 'html'},
      words: [
        'ref', 'reactive', 'computed', 'watch', 'watchEffect', 'onMounted', 'onUnmounted', 'onBeforeMount',
        'onUpdated', 'nextTick', 'defineProps', 'defineEmits', 'defineExpose', 'provide', 'inject', 'createApp',
        'toRefs', 'toRef', 'v-if', 'v-else', 'v-for', 'v-model', 'v-show', 'v-bind', 'v-on',
      ],
      snippets: {
        'vsetup': "<script setup>\nimport { ref } from 'vue'\n\nconst § = ref()\n</script>",
      },
    ),
    LibraryDef(
      id: 'angular',
      name: 'Angular',
      detect: [r'''from\s+['"]@angular/'''],
      langs: {'typescript', 'html'},
      words: ['Component', 'NgModule', 'Injectable', 'OnInit', 'OnDestroy', 'Input', 'Output', 'EventEmitter', 'HttpClient', 'Router', 'ActivatedRoute', 'signal', 'computed', 'effect', 'inject', 'ngOnInit', 'ngOnDestroy', '*ngIf', '*ngFor', '[(ngModel)]', 'routerLink'],
      snippets: {
        'component': "@Component({\n    selector: 'app-§',\n    templateUrl: './.component.html',\n})\nexport class Component implements OnInit {\n    ngOnInit(): void {}\n}",
      },
    ),
    LibraryDef(
      id: 'express',
      name: 'Node.js / Express',
      detect: [r'''require\(\s*['"]express['"]''', r'''from\s+['"]express['"]''', r'''require\(\s*['"](?:node:)?(?:fs|path|http)['"]'''],
      langs: {'javascript', 'typescript'},
      words: ['express', 'require', 'module', 'exports', '__dirname', '__filename', 'process'],
      members: {
        'app': ['get', 'post', 'put', 'patch', 'delete', 'use', 'listen', 'set', 'route', 'all', 'static', 'locals'],
        'router': ['get', 'post', 'put', 'patch', 'delete', 'use', 'route', 'param'],
        'req': ['body', 'params', 'query', 'headers', 'cookies', 'method', 'path', 'url', 'ip', 'get', 'session', 'user', 'file', 'files'],
        'res': ['send', 'json', 'status', 'render', 'redirect', 'sendFile', 'set', 'cookie', 'clearCookie', 'end', 'download', 'locals', 'sendStatus', 'type'],
        'express': ['Router', 'static', 'json', 'urlencoded'],
        'fs': ['readFile', 'writeFile', 'readFileSync', 'writeFileSync', 'existsSync', 'mkdirSync', 'readdirSync', 'unlink', 'promises', 'createReadStream', 'createWriteStream', 'appendFile', 'stat'],
        'path': ['join', 'resolve', 'basename', 'dirname', 'extname', 'sep', 'parse', 'relative'],
      },
      snippets: {
        'express': "const express = require('express');\nconst app = express();\n\napp.use(express.json());\n\napp.get('/', (req, res) => {\n    res.send('§');\n});\n\napp.listen(3000, () => console.log('http://localhost:3000'));",
        'route': "app.get('/§', async (req, res) => {\n    res.json({});\n});",
      },
    ),
    LibraryDef(
      id: 'axios',
      name: 'Axios',
      detect: [r'''from\s+['"]axios['"]''', r'''require\(\s*['"]axios['"]''', r'axios(?:\.min)?\.js'],
      langs: {'javascript', 'typescript'},
      members: {'axios': ['get', 'post', 'put', 'patch', 'delete', 'create', 'request', 'defaults', 'interceptors', 'isAxiosError', 'all']},
    ),
    LibraryDef(
      id: 'lodash',
      name: 'Lodash',
      detect: [r'''from\s+['"]lodash''', r'''require\(\s*['"]lodash''', r'lodash(?:\.min)?\.js'],
      langs: {'javascript', 'typescript'},
      members: {'_': ['map', 'filter', 'find', 'groupBy', 'sortBy', 'orderBy', 'uniq', 'uniqBy', 'debounce', 'throttle', 'cloneDeep', 'merge', 'get', 'set', 'pick', 'omit', 'isEmpty', 'isEqual', 'chunk', 'flatten', 'range', 'keyBy', 'sumBy']},
    ),
    LibraryDef(
      id: 'chartjs',
      name: 'Chart.js',
      detect: [r'chart(?:\.umd)?(?:\.min)?\.js', r'''from\s+['"]chart\.js''', r'new\s+Chart\('],
      langs: {'javascript', 'typescript'},
      classes: ['Chart'],
      snippets: {'chart': "new Chart(document.getElementById('§'), {\n    type: 'bar',\n    data: {\n        labels: [],\n        datasets: [{ label: '', data: [] }]\n    }\n});"},
    ),

    // ----------------------------------------------------------- CSS framework'leri
    LibraryDef(
      id: 'bootstrap',
      name: 'Bootstrap',
      detect: [r'bootstrap(?:\.bundle)?(?:\.min)?\.(?:css|js)', r'''from\s+['"]bootstrap''', r'class="[^"]*\b(?:container-fluid|col-md-\d|btn-primary|navbar-expand)'],
      langs: {'html', 'javascript'},
      cssClasses: [
        'container', 'container-fluid', 'row', 'col', 'col-12', 'col-sm-6', 'col-md-4', 'col-md-6', 'col-lg-3',
        'col-lg-4', 'col-lg-8', 'btn', 'btn-primary', 'btn-secondary', 'btn-success', 'btn-danger', 'btn-warning',
        'btn-info', 'btn-light', 'btn-dark', 'btn-outline-primary', 'btn-sm', 'btn-lg', 'card', 'card-body',
        'card-title', 'card-text', 'card-header', 'card-footer', 'navbar', 'navbar-expand-lg', 'navbar-brand',
        'navbar-nav', 'nav-item', 'nav-link', 'navbar-toggler', 'collapse', 'navbar-collapse', 'form-control',
        'form-label', 'form-select', 'form-check', 'form-check-input', 'input-group', 'mb-3', 'mt-3', 'my-4',
        'p-3', 'px-4', 'py-2', 'd-flex', 'd-none', 'd-block', 'justify-content-between', 'justify-content-center',
        'align-items-center', 'text-center', 'text-end', 'text-muted', 'fw-bold', 'table', 'table-striped',
        'table-hover', 'table-bordered', 'alert', 'alert-success', 'alert-danger', 'alert-warning', 'badge',
        'bg-primary', 'bg-light', 'bg-dark', 'text-white', 'shadow', 'rounded', 'img-fluid', 'modal',
        'modal-dialog', 'modal-content', 'modal-header', 'modal-body', 'modal-footer', 'dropdown',
        'dropdown-menu', 'dropdown-item', 'list-group', 'list-group-item', 'pagination', 'page-item',
        'page-link', 'g-3', 'gap-2', 'w-100', 'h-100', 'visually-hidden', 'spinner-border', 'breadcrumb',
      ],
      snippets: {
        'bsnav': '<nav class="navbar navbar-expand-lg bg-body-tertiary">\n  <div class="container">\n    <a class="navbar-brand" href="#">§</a>\n    <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#nav">\n      <span class="navbar-toggler-icon"></span>\n    </button>\n    <div class="collapse navbar-collapse" id="nav">\n      <ul class="navbar-nav ms-auto">\n        <li class="nav-item"><a class="nav-link" href="#">Ana sayfa</a></li>\n      </ul>\n    </div>\n  </div>\n</nav>',
        'bscard': '<div class="card">\n  <div class="card-body">\n    <h5 class="card-title">§</h5>\n    <p class="card-text"></p>\n  </div>\n</div>',
        'bsmodal': '<div class="modal fade" id="§" tabindex="-1">\n  <div class="modal-dialog">\n    <div class="modal-content">\n      <div class="modal-header"><h5 class="modal-title"></h5></div>\n      <div class="modal-body"></div>\n      <div class="modal-footer">\n        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Kapat</button>\n      </div>\n    </div>\n  </div>\n</div>',
      },
    ),
    LibraryDef(
      id: 'tailwind',
      name: 'Tailwind CSS',
      detect: [r'tailwindcss', r'@tailwind\s', r'cdn\.tailwindcss\.com', r'@import\s+"tailwindcss"'],
      langs: {'html', 'css', 'javascript', 'typescript'},
      cssClasses: [
        'flex', 'inline-flex', 'grid', 'hidden', 'block', 'items-center', 'items-start', 'justify-center',
        'justify-between', 'flex-col', 'flex-row', 'flex-wrap', 'gap-2', 'gap-4', 'grid-cols-2', 'grid-cols-3',
        'p-2', 'p-4', 'px-4', 'py-2', 'm-2', 'mx-auto', 'mt-4', 'mb-4', 'w-full', 'h-full', 'min-h-screen',
        'max-w-md', 'max-w-4xl', 'text-sm', 'text-lg', 'text-xl', 'text-2xl', 'font-bold', 'font-semibold',
        'text-center', 'text-white', 'text-gray-500', 'text-gray-900', 'bg-white', 'bg-gray-100', 'bg-blue-500',
        'bg-blue-600', 'hover:bg-blue-700', 'rounded', 'rounded-lg', 'rounded-full', 'shadow', 'shadow-lg',
        'border', 'border-gray-200', 'overflow-hidden', 'relative', 'absolute', 'fixed', 'inset-0', 'z-10',
        'transition', 'duration-200', 'cursor-pointer', 'sm:', 'md:', 'lg:', 'dark:', 'space-y-4',
      ],
    ),
    LibraryDef(
      id: 'fontawesome',
      name: 'Font Awesome',
      detect: [r'font-?awesome', r'class="[^"]*\bfa-(?:solid|regular|brands)'],
      langs: {'html'},
      cssClasses: ['fa-solid', 'fa-regular', 'fa-brands', 'fa-house', 'fa-user', 'fa-envelope', 'fa-phone', 'fa-magnifying-glass', 'fa-bars', 'fa-xmark', 'fa-check', 'fa-trash', 'fa-pen', 'fa-plus', 'fa-gear', 'fa-heart', 'fa-star', 'fa-cart-shopping', 'fa-arrow-right', 'fa-download', 'fa-lg', 'fa-2x', 'fa-spin'],
    ),

    // ----------------------------------------------------------- PHP
    LibraryDef(
      id: 'laravel',
      name: 'Laravel',
      detect: [r'use\s+Illuminate\\', r'Route::(?:get|post|resource|group)', r'@extends\(', r'namespace\s+App\\'],
      langs: {'phpcode'},
      words: ['view', 'route', 'redirect', 'request', 'response', 'config', 'env', 'auth', 'collect', 'dd', 'dump', 'abort', 'back', 'old', 'session', 'url', 'asset', 'csrf_token', 'now', 'bcrypt', 'app', 'trans', '__', 'storage_path', 'public_path', 'base_path', 'logger', 'cache'],
      classes: ['Route', 'DB', 'Auth', 'Request', 'Controller', 'Model', 'Schema', 'Blueprint', 'Migration', 'Hash', 'Validator', 'Storage', 'Cache', 'Log', 'Mail', 'Session', 'Str', 'Arr', 'Carbon', 'Collection', 'Http'],
      members: {
        'Route': ['get', 'post', 'put', 'patch', 'delete', 'resource', 'apiResource', 'group', 'middleware', 'prefix', 'name', 'view', 'redirect', 'controller', 'match', 'any'],
        'DB': ['table', 'select', 'insert', 'update', 'delete', 'statement', 'raw', 'transaction', 'beginTransaction', 'commit', 'rollBack', 'connection'],
        'Auth': ['user', 'id', 'check', 'guest', 'attempt', 'login', 'logout', 'guard'],
        'Schema': ['create', 'table', 'drop', 'dropIfExists', 'hasTable', 'hasColumn', 'rename'],
        'Hash': ['make', 'check', 'needsRehash'],
        'Storage': ['disk', 'put', 'get', 'exists', 'delete', 'url', 'download', 'path'],
        'Str': ['slug', 'random', 'uuid', 'limit', 'contains', 'startsWith', 'endsWith', 'upper', 'lower', 'title', 'camel', 'snake'],
        r'$table': ['id', 'string', 'text', 'integer', 'bigInteger', 'boolean', 'decimal', 'timestamps', 'softDeletes', 'foreignId', 'foreign', 'unique', 'nullable', 'default', 'index', 'json', 'date', 'dateTime', 'enum', 'constrained', 'cascadeOnDelete'],
        r'$request': ['input', 'all', 'only', 'except', 'has', 'filled', 'validate', 'file', 'hasFile', 'user', 'ip', 'method', 'query', 'route', 'boolean', 'string'],
        '*': ['where', 'orWhere', 'whereIn', 'first', 'firstOrFail', 'find', 'findOrFail', 'get', 'all', 'paginate', 'orderBy', 'latest', 'with', 'create', 'update', 'delete', 'save', 'pluck', 'count', 'exists', 'hasMany', 'belongsTo', 'belongsToMany', 'hasOne', 'toArray', 'toJson', 'each', 'map', 'filter'],
      },
      snippets: {
        'lroute': "Route::get('/§', [Controller::class, 'index'])->name('');",
        'lcontroller': 'namespace App\\Http\\Controllers;\n\nuse Illuminate\\Http\\Request;\n\nclass §Controller extends Controller\n{\n    public function index()\n    {\n        return view(\'\');\n    }\n}',
        'lvalidate': "\$data = \$request->validate([\n    '§' => 'required|string|max:255',\n]);",
      },
    ),
    LibraryDef(
      id: 'wordpress',
      name: 'WordPress',
      detect: [r'add_action\s*\(', r'add_filter\s*\(', r'ABSPATH', r'get_header\s*\(', r'wp_enqueue_', r'Plugin Name:', r'Theme Name:'],
      langs: {'phpcode'},
      words: [
        'add_action', 'add_filter', 'do_action', 'apply_filters', 'get_option', 'update_option', 'delete_option',
        'wp_enqueue_script', 'wp_enqueue_style', 'wp_register_script', 'get_header', 'get_footer', 'get_sidebar',
        'get_template_part', 'have_posts', 'the_post', 'the_title', 'the_content', 'the_excerpt', 'the_permalink',
        'get_the_title', 'get_permalink', 'the_post_thumbnail', 'get_post_meta', 'update_post_meta', 'wp_query',
        'esc_html', 'esc_attr', 'esc_url', 'sanitize_text_field', 'wp_nonce_field', 'wp_verify_nonce',
        'current_user_can', 'is_user_logged_in', 'wp_get_current_user', 'get_template_directory_uri',
        'home_url', 'site_url', 'admin_url', 'wp_redirect', 'register_post_type', 'register_taxonomy',
        'add_shortcode', 'wp_insert_post', 'get_posts', 'is_admin', 'wp_die', 'wp_send_json', '__', '_e',
      ],
      classes: ['WP_Query', 'WP_Error', 'WP_User', 'WP_Post', 'wpdb'],
      members: {r'$wpdb': ['prefix', 'get_results', 'get_row', 'get_var', 'query', 'insert', 'update', 'delete', 'prepare', 'insert_id', 'posts', 'users', 'options']},
      snippets: {
        'wploop': "<?php if (have_posts()) : while (have_posts()) : the_post(); ?>\n    <h2><?php the_title(); ?></h2>\n    <?php the_content(); ?>\n<?php endwhile; endif; ?>§",
        'wpaction': "add_action('§', function () {\n    \n});",
      },
    ),
    LibraryDef(
      id: 'symfony',
      name: 'Symfony',
      detect: [r'use\s+Symfony\\'],
      langs: {'phpcode'},
      classes: ['AbstractController', 'Response', 'JsonResponse', 'Request', 'Route', 'EntityManagerInterface'],
      words: ['render', 'json', 'redirectToRoute', 'createForm', 'getUser', 'addFlash', 'denyAccessUnlessGranted'],
    ),

    // ----------------------------------------------------------- .NET
    LibraryDef(
      id: 'linq',
      name: 'System.Linq',
      detect: [r'using\s+System\.Linq'],
      langs: {'csharp', 'vbnet'},
      members: {'*': ['Where', 'Select', 'SelectMany', 'OrderBy', 'OrderByDescending', 'ThenBy', 'GroupBy', 'Join', 'First', 'FirstOrDefault', 'Single', 'SingleOrDefault', 'Last', 'Any', 'All', 'Count', 'Sum', 'Average', 'Min', 'Max', 'Distinct', 'Skip', 'Take', 'ToList', 'ToArray', 'ToDictionary', 'Contains', 'Aggregate', 'Zip', 'Except', 'Intersect', 'Union', 'AsQueryable']},
    ),
    LibraryDef(
      id: 'aspnetcore',
      name: 'ASP.NET Core MVC / Web API',
      detect: [r'using\s+Microsoft\.AspNetCore', r'WebApplication\.CreateBuilder', r'\[ApiController\]', r':\s*Controller\b', r'@model\s', r'asp-action='],
      langs: {'csharp', 'html'},
      classes: ['Controller', 'ControllerBase', 'IActionResult', 'ActionResult', 'JsonResult', 'ViewResult', 'WebApplication', 'IConfiguration', 'ILogger', 'HttpContext', 'IFormFile', 'ModelState', 'TempData', 'ViewBag', 'ViewData'],
      words: ['View', 'PartialView', 'Ok', 'NotFound', 'BadRequest', 'Created', 'CreatedAtAction', 'NoContent', 'Redirect', 'RedirectToAction', 'Json', 'Unauthorized', 'Forbid', 'Content', 'File', 'asp-action', 'asp-controller', 'asp-for', 'asp-route-id', 'asp-validation-for'],
      members: {
        'builder': ['Services', 'Configuration', 'Build', 'Environment', 'Logging', 'WebHost'],
        'builder.Services': ['AddControllers', 'AddControllersWithViews', 'AddRazorPages', 'AddDbContext', 'AddScoped', 'AddSingleton', 'AddTransient', 'AddAuthentication', 'AddAuthorization', 'AddCors', 'AddEndpointsApiExplorer', 'AddSwaggerGen', 'AddSession'],
        'app': ['UseHttpsRedirection', 'UseStaticFiles', 'UseRouting', 'UseAuthentication', 'UseAuthorization', 'MapControllers', 'MapControllerRoute', 'MapGet', 'MapPost', 'MapRazorPages', 'Run', 'UseSwagger', 'UseSwaggerUI', 'UseCors', 'UseSession', 'Environment'],
        'ModelState': ['IsValid', 'AddModelError', 'Clear'],
      },
      snippets: {
        'apicontroller': '[ApiController]\n[Route("api/[controller]")]\npublic class §Controller : ControllerBase\n{\n    [HttpGet]\n    public IActionResult Get()\n    {\n        return Ok();\n    }\n}',
        'mvcaction': 'public IActionResult §()\n{\n    return View();\n}',
        'minimalapi': 'var builder = WebApplication.CreateBuilder(args);\nvar app = builder.Build();\n\napp.MapGet("/", () => "§");\n\napp.Run();',
      },
    ),
    LibraryDef(
      id: 'efcore',
      name: 'Entity Framework Core',
      detect: [r'using\s+Microsoft\.EntityFrameworkCore', r':\s*DbContext\b', r'DbSet<'],
      langs: {'csharp'},
      classes: ['DbContext', 'DbSet', 'ModelBuilder', 'DbContextOptions', 'EntityState'],
      members: {'*': ['Include', 'ThenInclude', 'AsNoTracking', 'FindAsync', 'FirstOrDefaultAsync', 'ToListAsync', 'AnyAsync', 'CountAsync', 'SaveChanges', 'SaveChangesAsync', 'Add', 'AddAsync', 'Update', 'Remove', 'Attach', 'Entry', 'Set', 'Database', 'Migrate', 'FromSqlRaw', 'ExecuteSqlRaw']},
    ),
    LibraryDef(
      id: 'adonet',
      name: 'ADO.NET (SqlClient)',
      detect: [r'using\s+(?:System\.Data|Microsoft\.Data)\.SqlClient', r'new\s+SqlConnection', r'ADODB\.'],
      langs: {'csharp', 'vbnet', 'vbscript'},
      classes: ['SqlConnection', 'SqlCommand', 'SqlDataReader', 'SqlParameter', 'SqlDataAdapter', 'DataTable', 'DataSet', 'DataRow', 'CommandType'],
      members: {'*': ['Open', 'Close', 'ExecuteReader', 'ExecuteNonQuery', 'ExecuteScalar', 'Parameters', 'AddWithValue', 'Read', 'GetString', 'GetInt32', 'Fill', 'Rows', 'Columns', 'CommandText', 'Connection', 'Dispose']},
    ),

    // ----------------------------------------------------------- Java
    LibraryDef(
      id: 'servlet',
      name: 'Java Servlet / JSP',
      detect: [r'import\s+(?:javax|jakarta)\.servlet', r'<%@\s*page', r'HttpServletRequest'],
      langs: {'java'},
      classes: ['HttpServlet', 'HttpServletRequest', 'HttpServletResponse', 'HttpSession', 'ServletException', 'RequestDispatcher', 'Cookie', 'PrintWriter', 'WebServlet'],
      words: ['request', 'response', 'session', 'out', 'application', 'pageContext'],
      members: {
        'request': ['getParameter', 'getParameterValues', 'getAttribute', 'setAttribute', 'getSession', 'getRequestDispatcher', 'getMethod', 'getRequestURI', 'getContextPath', 'getHeader', 'getCookies', 'setCharacterEncoding', 'getPart'],
        'response': ['getWriter', 'setContentType', 'sendRedirect', 'setStatus', 'addCookie', 'setHeader', 'sendError', 'setCharacterEncoding'],
        'session': ['getAttribute', 'setAttribute', 'removeAttribute', 'invalidate', 'getId', 'setMaxInactiveInterval'],
        'out': ['println', 'print', 'write', 'flush'],
      },
      snippets: {
        'servlet': '@WebServlet("/§")\npublic class MyServlet extends HttpServlet {\n    @Override\n    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {\n        resp.setContentType("text/html;charset=UTF-8");\n        resp.getWriter().println("");\n    }\n}',
      },
    ),
    LibraryDef(
      id: 'spring',
      name: 'Spring Boot',
      detect: [r'import\s+org\.springframework', r'@SpringBootApplication', r'@RestController'],
      langs: {'java', 'kotlin'},
      classes: ['ResponseEntity', 'HttpStatus', 'SpringApplication', 'JpaRepository', 'CrudRepository', 'Model', 'RestTemplate', 'WebClient'],
      words: ['@RestController', '@Controller', '@Service', '@Repository', '@Component', '@Autowired', '@GetMapping', '@PostMapping', '@PutMapping', '@DeleteMapping', '@RequestMapping', '@RequestParam', '@PathVariable', '@RequestBody', '@Entity', '@Id', '@GeneratedValue', '@Column', '@Table', '@Value', '@Bean', '@Configuration', '@Transactional'],
      members: {'ResponseEntity': ['ok', 'status', 'notFound', 'badRequest', 'created', 'noContent', 'internalServerError']},
      snippets: {
        'restcontroller': '@RestController\n@RequestMapping("/api/§")\npublic class ApiController {\n\n    @GetMapping\n    public ResponseEntity<?> list() {\n        return ResponseEntity.ok().build();\n    }\n}',
      },
    ),
    LibraryDef(
      id: 'jdbc',
      name: 'JDBC',
      detect: [r'import\s+java\.sql', r'DriverManager\.getConnection'],
      langs: {'java'},
      classes: ['Connection', 'DriverManager', 'PreparedStatement', 'Statement', 'ResultSet', 'SQLException'],
      members: {
        'DriverManager': ['getConnection'],
        '*': ['prepareStatement', 'createStatement', 'executeQuery', 'executeUpdate', 'setString', 'setInt', 'setLong', 'getString', 'getInt', 'getLong', 'getDate', 'next', 'close', 'setAutoCommit', 'commit', 'rollback'],
      },
    ),

    // ----------------------------------------------------------- Python / Ruby
    LibraryDef(
      id: 'flask',
      name: 'Flask',
      detect: [r'from\s+flask\s+import', r'import\s+flask'],
      langs: {'python', 'jinjacode'},
      words: ['Flask', 'render_template', 'request', 'jsonify', 'redirect', 'url_for', 'session', 'abort', 'flash', 'Blueprint', 'make_response', 'send_file', 'g'],
      members: {
        'app': ['route', 'run', 'config', 'get', 'post', 'before_request', 'errorhandler', 'register_blueprint', 'secret_key'],
        'request': ['args', 'form', 'json', 'files', 'method', 'headers', 'cookies', 'get_json', 'values'],
      },
      snippets: {'froute': "@app.route('/§', methods=['GET'])\ndef index():\n    return render_template('index.html')"},
    ),
    LibraryDef(
      id: 'django',
      name: 'Django',
      detect: [r'from\s+django', r'import\s+django', r'\{%\s*(?:load|csrf_token|url)\b'],
      langs: {'python', 'jinjacode'},
      words: ['render', 'redirect', 'get_object_or_404', 'HttpResponse', 'JsonResponse', 'path', 'include', 'reverse', 'csrf_token', 'url', 'static', 'load'],
      members: {
        'models': ['Model', 'CharField', 'TextField', 'IntegerField', 'BooleanField', 'DateTimeField', 'DateField', 'ForeignKey', 'ManyToManyField', 'OneToOneField', 'EmailField', 'SlugField', 'DecimalField', 'ImageField', 'FileField', 'CASCADE'],
        'objects': ['all', 'filter', 'get', 'create', 'exclude', 'order_by', 'first', 'last', 'count', 'exists', 'update', 'delete', 'values', 'select_related', 'prefetch_related', 'get_or_create'],
      },
    ),
    LibraryDef(
      id: 'rails',
      name: 'Ruby on Rails',
      detect: [r'ApplicationController', r'ActiveRecord::', r'Rails\.', r'<%=\s*link_to'],
      langs: {'ruby'},
      words: ['render', 'redirect_to', 'params', 'before_action', 'has_many', 'belongs_to', 'validates', 'link_to', 'form_with', 'image_tag', 'respond_to', 'where', 'find', 'find_by', 'order', 'limit', 'create', 'update', 'destroy', 'permit', 'require'],
    ),
  ];
}

/// Dil + kütüphanelerden tamamlama listelerini birleştiren yardımcı.
extension LibraryApplies on LibraryDef {
  bool appliesTo(LanguageDef lang) =>
      langs.contains(lang.id) || (lang.markup && langs.contains('html'));
}
