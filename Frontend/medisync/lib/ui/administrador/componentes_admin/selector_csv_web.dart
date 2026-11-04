import 'dart:js_interop';

const seleccionCsvDisponible = true;

@JS('document.createElement')
external _EntradaArchivo _crearEntrada(String etiqueta);

extension type _EntradaArchivo(JSObject _) implements JSObject {
  external set type(String valor);
  external set accept(String valor);
  external _Archivos? get files;
  external void addEventListener(String evento, JSFunction callback);
  external void click();
}

extension type _Archivos(JSObject _) implements JSObject {
  external int get length;
  external _Archivo? item(int indice);
}

extension type _Archivo(JSObject _) implements JSObject {
  external String get name;
}

void seleccionarCsv(void Function(String nombre) onSeleccionado) {
  final entrada = _crearEntrada('input')
    ..type = 'file'
    ..accept = '.csv,text/csv';
  entrada.addEventListener(
    'change',
    (() {
      final archivos = entrada.files;
      if (archivos != null && archivos.length > 0) {
        onSeleccionado(archivos.item(0)!.name);
      }
    }).toJS,
  );
  entrada.click();
}
