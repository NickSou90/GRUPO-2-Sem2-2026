import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<void> descargarPdf(String nombreArchivo, Uint8List bytes) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/pdf'),
  );
  final url = web.URL.createObjectURL(blob);
  final enlace = web.HTMLAnchorElement()
    ..href = url
    ..download = nombreArchivo
    ..style.display = 'none';
  try {
    web.document.body?.append(enlace);
    enlace.click();
  } finally {
    enlace.remove();
    web.URL.revokeObjectURL(url);
  }
}
