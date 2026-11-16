import '../services/api_client.dart';
import '../../domain/models/agenda.dart';
import '../../domain/models/url_foto.dart';

/// Lectura de pacientes del médico asignado (RF-14).
abstract interface class AgendaMedicaRepository {
  Future<List<ReservaOrden>> pacientes(TurnoSemanal turno, DateTime fecha);
}

class AgendaMedicaRepositoryHttp implements AgendaMedicaRepository {
  const AgendaMedicaRepositoryHttp(this.api);

  final ApiClient api;

  @override
  Future<List<ReservaOrden>> pacientes(
    TurnoSemanal turno,
    DateTime fecha,
  ) async {
    final dia = fecha.toIso8601String().split('T').first;
    final respuesta = await api.getList(
      '/api/turnos/${turno.id}/pacientes',
      query: {'fecha': dia},
    );
    return [for (final item in respuesta) _reserva(item, turno, fecha)];
  }

  ReservaOrden _reserva(Object? item, TurnoSemanal turno, DateTime fecha) {
    if (item is! Map ||
        item['reservaId'] is! num ||
        item['numeroEnTurno'] is! num ||
        item['nombrePaciente'] is! String ||
        item['cedulaPaciente'] is! String) {
      throw const FormatException('El servidor devolvió un paciente inválido.');
    }
    return ReservaOrden(
      id: (item['reservaId'] as num).toInt(),
      turnoId: turno.id,
      fecha: fecha,
      numero: (item['numeroEnTurno'] as num).toInt(),
      paciente: item['nombrePaciente'] as String,
      cedulaPaciente: item['cedulaPaciente'] as String,
      hora: item['hora'] as String?,
      especialidad: turno.especialidad,
      consultorio: turno.consultorio,
      urlFotoPaciente: urlFotoDe(item['urlFotoPaciente']),
    );
  }
}
