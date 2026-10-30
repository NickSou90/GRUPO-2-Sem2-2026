import 'dart:js_interop';

const historialClinicoEnPestanaDisponible = true;

@JS('window.open')
external JSObject? _abrirPestana(String url, String destino, String opciones);

void abrirHistorialClinico() {
  _abrirPestana('about:blank', '_blank', 'noopener,noreferrer');
}
