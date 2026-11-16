// Fake de `AlmacenLocal` en memoria (helper de tests SIN sufijo _test: no
// corre solo, lo importan los suites). Los tests de M2/M3 del decorator
// (`reserva_repo_cache_test.dart`, plan-movil-7) y el contrato de la
// interfaz (`almacen_local_test.dart`) lo inyectan así NO dependen del
// backend del plugin shared_preferences (el impl REAL se humea con
// device/web en M4).
//
// Comportamiento idéntico al contrato: `leer` de clave inexistente → null;
// `escribir` sobrescribe; `borrar` de clave inexistente es no-op.
import 'package:medisync/data/repositories/almacen_local.dart';

class AlmacenLocalEnMemoria implements AlmacenLocal {
  final _valores = <String, String>{};

  @override
  Future<String?> leer(String clave) async => _valores[clave];

  @override
  Future<void> escribir(String clave, String valor) async {
    _valores[clave] = valor;
  }

  @override
  Future<void> borrar(String clave) async {
    _valores.remove(clave);
  }
}
