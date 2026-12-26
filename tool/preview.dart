// A loopback-only server for the compiled Flutter web preview.
// No packages, remote services, admin privileges or installation required.
import 'dart:io';

const port = 7361;
const host = '127.0.0.1';
const url = 'http://$host:$port/';
const types = <String, String>{
  'pdf': 'application/pdf',
  'html': 'text/html; charset=utf-8',
  'css': 'text/css',
  'js': 'text/javascript; charset=utf-8',
  'wasm': 'application/wasm',
  'json': 'application/json',
  'png': 'image/png',
  'webp': 'image/webp',
  'svg': 'image/svg+xml',
  'ttf': 'font/ttf',
  'woff2': 'font/woff2',
  'otf': 'font/otf',
  'txt': 'text/plain; charset=utf-8',
};

Future<void> serve(HttpRequest request, Map<String, File> files) async {
  final out = request.response;
  try {
    final path = request.uri.pathSegments.join('/');
    final file = files[path.isEmpty ? 'index.html' : path];
    if (request.headers.value('host') != '$host:$port' ||
        !['GET', 'HEAD'].contains(request.method)) {
      out.statusCode = HttpStatus.forbidden;
    } else if (file == null) {
      out.statusCode = HttpStatus.notFound;
    } else {
      out.headers.set(
        'Content-Type',
        types[file.path.split('.').last] ?? 'application/octet-stream',
      );
      out.headers.set('Cache-Control', 'no-store');
      out.headers.set('X-Content-Type-Options', 'nosniff');
      out.headers.set('Cross-Origin-Opener-Policy', 'same-origin');
      out.headers.set('Cross-Origin-Embedder-Policy', 'require-corp');
      out.headers.set('Cross-Origin-Resource-Policy', 'same-origin');
      out.headers.set('X-Frame-Options', 'DENY');
      // Keep font fallbacks and fetch requests on the local preview.
      out.headers.set(
        'Content-Security-Policy',
        "connect-src 'self' data: blob:; font-src 'self' data: blob:",
      );
      out.contentLength = await file.length();
      if (request.method == 'GET') await out.addStream(file.openRead());
    }
  } on FileSystemException {
    if (!out.headers.chunkedTransferEncoding) {
      stderr.writeln('A preview file could not be read.');
    }
  } on IOException {
    // Reloading or closing a tab may interrupt an in-flight asset request.
  } finally {
    try {
      await out.close();
    } on IOException {
      /* The client disconnected. */
    }
  }
}

Future<void> main(List<String> args) async {
  final root = Platform.script.resolve('../');
  final dir = Directory.fromUri(
    root.resolve(args.contains('--build') ? 'build/web/' : 'preview/'),
  );
  if (!File.fromUri(dir.uri.resolve('index.html')).existsSync()) {
    stderr.writeln('Extract the entire ZIP first. Preview files are missing.');
    exitCode = 1;
    return;
  }
  final files = <String, File>{};
  for (final entry
      in dir.listSync(recursive: true, followLinks: false).whereType<File>()) {
    files[entry.uri.pathSegments
            .skip(dir.uri.pathSegments.where((s) => s.isNotEmpty).length)
            .join('/')] =
        entry;
  }
  if (!files.containsKey('index.html')) {
    stderr.writeln('Invalid preview directory.');
    exitCode = 1;
    return;
  }
  HttpServer server;
  try {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  } on SocketException {
    stderr.writeln(
      'Port $port is already in use. Close the previous preview and try again.',
    );
    exitCode = 1;
    return;
  }
  server.listen((request) => serve(request, files));
  stdout.writeln('AGAH is ready at $url');
  stdout.writeln('Keep this window open. Press Ctrl+C to stop.');
  if (Platform.isWindows && !args.contains('--no-open')) {
    try {
      await Process.start('explorer.exe', [
        url,
      ], mode: ProcessStartMode.detached);
    } on ProcessException {
      stdout.writeln('Open $url in your browser.');
    }
  }
}
