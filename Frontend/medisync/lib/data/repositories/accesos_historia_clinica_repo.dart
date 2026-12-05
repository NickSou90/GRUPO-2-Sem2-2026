import '../../domain/models/acceso_historia_clinica.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

/// Registro de accesos a la historia clínica (V19).
abstract interface class AccesosHistoriaClinicaRepository {
  /// Administrador: una página de accesos que cumplen [filtro], lo más
  /// reciente primero. Los `ApiError` propagan tal cual.
  Future<PaginaAccesosHistoriaClinica> listar(
    FiltroAccesosHistoriaClinica filtro, {
    int pagina = 0,
    int tamano = 20,
  });

  /// Paciente autenticado: quién consultó su historia (solo accesos
  /// permitidos).
  Future<PaginaAccesosHistoriaClinica> listarMios({
    int pagina = 0,
    int tamano = 20,
  });
}

class AccesosHistoriaClinicaRepositoryHttp
    implements AccesosHistoriaClinicaRepository {
  const AccesosHistoriaClinicaRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<PaginaAccesosHistoriaClinica> listar(
    FiltroAccesosHistoriaClinica filtro, {
    int pagina = 0,
    int tamano = 20,
  }) async => _pagina(
    await _api.get(
      '/api/historia-clinica/accesos',
      query: {...queryDe(filtro), 'pagina': '$pagina', 'tamano': '$tamano'},
    ),
  );

  @override
  Future<PaginaAccesosHistoriaClinica> listarMios({
    int pagina = 0,
    int tamano = 20,
  }) async => _pagina(
    await _api.get(
      '/api/historia-clinica/mia/accesos',
      query: {'pagina': '$pagina', 'tamano': '$tamano'},
    ),
  );

  /// Query de los filtros: `pacienteCi`, `permitido` y `desde`/`hasta` como
  /// `yyyy-MM-dd` (días inclusivos, hora de Uruguay).
  static Map<String, String> queryDe(FiltroAccesosHistoriaClinica filtro) {
    final cedula = filtro.cedula.trim();
    return {
      if (cedula.isNotEmpty) 'pacienteCi': cedula,
      if (filtro.permitido != null) 'permitido': '${filtro.permitido}',
      if (filtro.desde != null) 'desde': _fecha(filtro.desde!),
      if (filtro.hasta != null) 'hasta': _fecha(filtro.hasta!),
    };
  }

  static PaginaAccesosHistoriaClinica _pagina(Map<String, Object?> respuesta) {
    final contenido = respuesta['contenido'];
    final total = respuesta['totalElementos'];
    if (contenido is! List || total is! num) {
      throw const FormatException(
        'El servidor devolvió un registro de accesos inválido.',
      );
    }
    return PaginaAccesosHistoriaClinica(
      accesos: List.unmodifiable([
        for (final elemento in contenido)
          if (elemento is Map)
            AccesoHistoriaClinica.fromJson(Map<String, Object?>.from(elemento))
          else
            throw const FormatException(
              'El servidor devolvió un registro de accesos inválido.',
            ),
      ]),
      total: total.toInt(),
    );
  }

  static String _fecha(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-'
      '${fecha.month.toString().padLeft(2, '0')}-'
      '${fecha.day.toString().padLeft(2, '0')}';
}

/// La sesión del app es la fuente del token. `null` sin sesión real (tests,
/// demo con `--dart-define=MEDISYNC_DEMO=true`): la pantalla del paciente no
/// muestra el botón.
AccesosHistoriaClinicaRepository? crearAccesosHistoriaClinicaRepository(
  SesionActual? sesion, {
  bool demo = const bool.fromEnvironment('MEDISYNC_DEMO'),
}) {
  if (demo || sesion?.sesion == null) return null;
  return AccesosHistoriaClinicaRepositoryHttp(
    ApiClient(tokenProvider: TokenProviderSesion(sesion!)),
  );
}
