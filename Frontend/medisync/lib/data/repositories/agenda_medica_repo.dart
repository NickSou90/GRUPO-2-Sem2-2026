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
    final pacienteId = item['pacienteId'];
    return ReservaOrden(
      id: (item['reservaId'] as num).toInt(),
      pacienteId: pacienteId is num ? pacienteId.toInt() : null,
      turnoId: turno.id,
      fecha: fecha,
      numero: (item['numeroEnTurno'] as num).toInt(),
      paciente: item['nombrePaciente'] as String,
      cedulaPaciente: item['cedulaPaciente'] as String,
      hora: item['hora'] as String?,
      especialidad: turno.especialidad,
      consultorio: turno.consultorio,
      urlFotoPaciente: urlFotoDe(item['urlFotoPaciente']),
      estado: item['estado'] as String?,
    );
  }
}

/// «Crear consulta» (CU 5.1): reservas del médico a las que todavía puede
/// cargarle la consulta — orden emitida, del día de hoy, sin consulta
/// (`GET /api/consultas/pendientes`).
abstract interface class ReservasParaConsultaRepository {
  Future<List<ReservaOrden>> listar();
}

class ReservasParaConsultaRepositoryHttp
    implements ReservasParaConsultaRepository {
  const ReservasParaConsultaRepositoryHttp(this.api);

  final ApiClient api;

  @override
  Future<List<ReservaOrden>> listar() async {
    final respuesta = await api.getList('/api/consultas/pendientes');
    return [for (final item in respuesta) _reserva(item)];
  }

  ReservaOrden _reserva(Object? item) {
    if (item is! Map ||
        item['reservaId'] is! num ||
        item['turnoId'] is! num ||
        item['fecha'] is! String ||
        item['numeroEnTurno'] is! num ||
        item['nombrePaciente'] is! String ||
        item['cedulaPaciente'] is! String) {
      throw const FormatException('El servidor devolvió una reserva inválida.');
    }
    final fecha = DateTime.tryParse(item['fecha'] as String);
    if (fecha == null) {
      throw const FormatException('El servidor devolvió una reserva inválida.');
    }
    final hora = item['hora'];
    final especialidadId = item['especialidadId'];
    final pacienteId = item['pacienteId'];
    return ReservaOrden(
      pacienteId: pacienteId is num ? pacienteId.toInt() : null,
      especialidadId: especialidadId is num ? especialidadId.toInt() : null,
      id: (item['reservaId'] as num).toInt(),
      turnoId: (item['turnoId'] as num).toInt(),
      fecha: DateTime(fecha.year, fecha.month, fecha.day),
      numero: (item['numeroEnTurno'] as num).toInt(),
      // «09:30:00» → «09:30»
      hora: hora is String && hora.length >= 5 ? hora.substring(0, 5) : null,
      paciente: item['nombrePaciente'] as String,
      cedulaPaciente: item['cedulaPaciente'] as String,
      especialidad: item['especialidad'] as String?,
      consultorio: item['consultorio'] as String?,
      urlFotoPaciente: urlFotoDe(item['urlFotoPaciente']),
      estado: 'EMITIDO',
    );
  }
}
