import '../../domain/models/turno.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';
import 'turno_repo.dart';
import 'turno_repo_http.dart';

/// Totales del inicio del médico. Un valor `null` indica que el total no se
/// pudo obtener (el inicio muestra «—»).
typedef ResumenMedico = ({
  int? turnosAsignados,
  int? turnosHabilitados,
  int? turnosHoy,
  int? reservasActivas,
});

abstract interface class ResumenMedicoRepository {
  Future<ResumenMedico> obtener();
}

/// Arma los totales con `GET /api/turnos/mios` ([TurnoRepo.listarMisTurnos]),
/// que trae los turnos del médico autenticado con su cantidad de reservas no
/// canceladas:
/// - turnos asignados: todos, en cualquier estado;
/// - turnos habilitados y, de ellos, los que caen en el día de hoy;
/// - reservas activas: suma de las reservas no canceladas de sus turnos.
class ResumenMedicoRepositoryHttp implements ResumenMedicoRepository {
  const ResumenMedicoRepositoryHttp(this._turnos, {DateTime Function()? hoy})
    : _hoy = hoy ?? DateTime.now;

  final TurnoRepo _turnos;
  final DateTime Function() _hoy;

  @override
  Future<ResumenMedico> obtener() async {
    final List<Turno> turnos;
    try {
      turnos = await _turnos.listarMisTurnos();
    } catch (_) {
      return (
        turnosAsignados: null,
        turnosHabilitados: null,
        turnosHoy: null,
        reservasActivas: null,
      );
    }
    // DateTime.weekday: 1 = lunes … 7 = domingo, el mismo orden de DiaSemana.
    final diaDeHoy = DiaSemana.values[_hoy().weekday - 1];
    final habilitados = [
      for (final turno in turnos)
        if (turno.estado == EstadoTurno.HABILITADO) turno,
    ];
    return (
      turnosAsignados: turnos.length,
      turnosHabilitados: habilitados.length,
      turnosHoy: habilitados.where((t) => t.diaSemana == diaDeHoy).length,
      reservasActivas: turnos.fold<int>(
        0,
        (total, turno) => total + (turno.cantidadReservas ?? 0),
      ),
    );
  }
}

/// Obtiene el JWT desde la sesión actual, sin mantener tokens fijos.
ResumenMedicoRepository crearResumenMedicoRepository({
  ApiClient? api,
  TurnoRepo? turnos,
  SesionActual? sesion,
}) {
  final cliente =
      api ??
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual()));
  return ResumenMedicoRepositoryHttp(turnos ?? TurnoRepoHttp(cliente));
}
