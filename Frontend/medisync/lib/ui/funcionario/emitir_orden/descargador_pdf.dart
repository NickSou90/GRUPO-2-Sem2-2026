import 'dart:typed_data';

import 'descargador_pdf_stub.dart'
    if (dart.library.html) 'descargador_pdf_web.dart'
    as implementacion;

Future<void> descargarPdf(String nombreArchivo, Uint8List bytes) =>
    implementacion.descargarPdf(nombreArchivo, bytes);
