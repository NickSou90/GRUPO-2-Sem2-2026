import '../services/api_client.dart';
import '../services/sesion_actual.dart';

/// Totales del inicio del administrador. Un valor `null` indica que ese
/// total no se pudo obtener (los demás se muestran igual).
typedef ResumenAdmin = ({
  int? pacientes,
  int? consultorios,
  int? especialidades,
  int? usuarios,
});

/// Lee `totalElementos` de un listado paginado del backend pidiendo una
/// página de un solo elemento. Devuelve `null` si falla o la respuesta no
/// trae un total válido.
Future<int?> leerTotalPaginado(
  ApiClient api,
  String ruta, [
  Map<String, String>? filtros,
]) async {
  try {
    final respuesta = await api.get(
      ruta,
      query: {...?filtros, 'page': '0', 'size': '1'},
    );
    final total = respuesta['totalElementos'];
    return total is num && total >= 0 ? total.toInt() : null;
  } catch (_) {
    return null;
  }
}

abstract interface class ResumenAdminRepository {
  Future<ResumenAdmin> obtener();
}

/// Lee los totales de los listados paginados que ya expone el backend
/// (`totalElementos` con una página de un solo elemento).
class ResumenAdminRepositoryHttp implements ResumenAdminRepository {
  const ResumenAdminRepositoryHttp(this._api);

  final ApiClient _api;

  Future<int?> _total(String ruta, [Map<String, String>? filtros]) =>
      leerTotalPaginado(_api, ruta, filtros);

  @override
  Future<ResumenAdmin> obtener() async {
    final resultados = await Future.wait([
      _total('/api/usuarios', {'perfil': 'PACIENTE'}),
      _total('/api/consultorios'),
      _total('/api/especialidades'),
      _total('/api/usuarios'),
    ]);
    final pacientes = resultados[0];
    final todos = resultados[3];
    return (
      pacientes: pacientes,
      consultorios: resultados[1],
      especialidades: resultados[2],
      // Usuarios del sistema = cuentas internas (todas menos pacientes).
      usuarios: todos == null || pacientes == null || todos < pacientes
          ? null
          : todos - pacientes,
    );
  }
}

/// Obtiene el JWT desde la sesión actual, sin mantener tokens fijos.
ResumenAdminRepository crearResumenAdminRepository({
  ApiClient? api,
  SesionActual? sesion,
}) => ResumenAdminRepositoryHttp(
  api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
