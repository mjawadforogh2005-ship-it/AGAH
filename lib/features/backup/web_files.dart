import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

const useDocuments = false;
Future<Uint8List?> openDocument() => throw UnsupportedError('Use file picker');

Future<bool> save(String name, Uint8List bytes) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(
      type: name.endsWith('.csv')
          ? 'text/csv;charset=utf-8'
          : 'application/octet-stream',
    ),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  try {
    web.document.body!.append(anchor);
    anchor.click();
    return true;
  } finally {
    anchor.remove();
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
  }
}
