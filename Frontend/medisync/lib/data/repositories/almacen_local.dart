// Seam propio del plan-movil-7 (D3): abstrae QUÉ persistencia soporta el
// caché del catálogo de reserva (CU 2.2) sin acoplar al decorator. Hoy lo
// implementa `shared_preferences` (cubre Android/iOS/Web con UNA
// implementación — la web corre este mismo codebase, §5 del plan); mañana la
// persistencia de `SesionActual` (D-FE4) puede reusar la interfaz tal cual.
//
// Convención del repo: los repos son el único responsable de convertir
// JSON → modelos, así que la interfaz solo mueve STRINGS crudos — la
// codificación/decodificación del sobre vive en el decorator
// (`reserva_repo_cache.dart`).
//
// Los errores del plugin (storage fuera de línea, plataforma) propagan tal
// cual: NADA de catch acá (mismo criterio RNF-09 que el resto de la capa de
// datos — un error de storage no se puede «inventar» a un ApiError).
import 'package:shared_preferences/shared_preferences.dart';

/// Persistencia clave→valor de strings que la capa de datos usa vía seam
/// (D3). Claves DENTRO del namespace del llamador (v. clave versionada del
/// decorator: `medisync.cache.catalogo_reserva.v1`).
abstract interface class AlmacenLocal {
  /// Lee la clave; `null` si no existe (o fue borrada) — MISS del caché.
  Future<String?> leer(String clave);

  /// Escribe (o sobrescribe) la clave con el valor dado.
  Future<void> escribir(String clave, String valor);

  /// Elimina la clave; borrar una clave inexistente no debe lanzar.
  Future<void> borrar(String clave);
}

/// Implementación real sobre `shared_preferences` (D3): las tres operaciones
/// delegan a la instancia del plugin. El `getInstance()` es lazy — nada se
/// toca al CONSTRUIR, solo al invocar (mismo criterio lazy que el decorator:
/// crear el repo en tests sin backend del plugin/lecturas de plataforma es
/// seguro).
class AlmacenLocalSharedPreferences implements AlmacenLocal {
  @override
  Future<String?> leer(String clave) async =>
      (await SharedPreferences.getInstance()).getString(clave);

  @override
  Future<void> escribir(String clave, String valor) async {
    await (await SharedPreferences.getInstance()).setString(clave, valor);
  }

  @override
  Future<void> borrar(String clave) async {
    await (await SharedPreferences.getInstance()).remove(clave);
  }
}
