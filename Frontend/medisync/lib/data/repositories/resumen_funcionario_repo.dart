import '../../domain/models/turno.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';
import 'resumen_admin_repo.dart';
import 'turno_repo.dart';
import 'turno_repo_http.dart';

/// Totales del inicio del funcionario. Un valor `null` indica que ese total
/// no se pudo obtener (los demás se muestran igual).
typedef ResumenFuncionario = ({
  int? consultorios,
  int? turnosHabilitados,
  int? turnosSuspendidos,
  int? ordenesPorEmitir,
});

abstract interface class ResumenFuncionarioRepository {
  Future<ResumenFuncionario> obtener();
}

/// Arma los totales con lo que ya expone el backend:
/// - consultorios y turnos: el backend no tiene un total de turnos por
///   estado, así que se cuentan los turnos de cada consultorio
///   ([TurnoRepo.listarTurnosDeConsultorio]);
/// - órdenes por emitir: `totalElementos` de las reservas pendientes de
///   emisión.
class ResumenFuncionarioRepositoryHttp implements ResumenFuncionarioRepository {
  const ResumenFuncionarioRepositoryHttp(this._api, this._turnos);

  final ApiClient _api;
  final TurnoRepo _turnos;

  Future<({int consultorios, int habilitados, int suspendidos})?>
  _contarTurnos() async {
    try {
      final formulario = await _turnos.obtenerDatosFormularioAlta();
      final porConsultorio = await Future.wait([
        for (final consultorio in formulario.consultorios)
          _turnos.listarTurnosDeConsultorio(consultorio.id),
      ]);
      var habilitados = 0;
      var suspendidos = 0;
      for (final turno in porConsultorio.expand((turnos) => turnos)) {
        if (turno.estado == EstadoTurno.HABILITADO) {
          habilitados++;
        } else {
          suspendidos++;
        }
      }
      return (
        consultorios: formulario.consultorios.length,
        habilitados: habilitados,
        suspendidos: suspendidos,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ResumenFuncionario> obtener() async {
    final (turnos, ordenes) = await (
      _contarTurnos(),
      leerTotalPaginado(_api, '/api/reservas/pendientes-emision'),
    ).wait;
    return (
      consultorios: turnos?.consultorios,
      turnosHabilitados: turnos?.habilitados,
      turnosSuspendidos: turnos?.suspendidos,
      ordenesPorEmitir: ordenes,
    );
  }
}

/// Obtiene el JWT desde la sesión actual, sin mantener tokens fijos.
ResumenFuncionarioRepository crearResumenFuncionarioRepository({
  ApiClient? api,
  TurnoRepo? turnos,
  SesionActual? sesion,
}) {
  final cliente =
      api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual()));
  return ResumenFuncionarioRepositoryHttp(
    cliente,
    turnos ?? TurnoRepoHttp(cliente),
  );
}
