// Agenda legible del CU 2.2 (pantalla V2). Los nombres de
// médico/especialidad/consultorio son OPCIONALES: en el modo demo llegan del
// mock; con HTTP el `TurnoDTO` del listado por consultorio trae el nombre y
// la foto del médico (`nombreMedico`, `urlFotoMedico`); si faltan se muestra
// «Médico #<id>» y sus iniciales.
import 'turno.dart'; // DiaSemana / EstadoTurno — ya existen (CU 4.1)

class TurnoReservable {
  const TurnoReservable({
    required this.id,
    required this.medicoId,
    required this.especialidadId,
    required this.consultorioId,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    required this.estado,
    this.capacidadMaxima,
    this.nombreMedico,
    this.nombreEspecialidad,
    this.nombreConsultorio,
    this.urlFotoMedico,
  });

  final int id;
  final int medicoId;
  final int especialidadId;
  final int consultorioId;
  final DiaSemana diaSemana;
  final String horaInicio; // 'HH:mm:ss' (transporte); presentación «09:00»
  final String horaFin;
  final EstadoTurno estado; // solo se listan/reciben turnos HABILITADO
  final int? capacidadMaxima;
  final String? nombreMedico;
  final String? nombreEspecialidad;
  final String? nombreConsultorio;

  /// URL firmada (dura pocos minutos) de la foto del médico; `null` sin foto.
  final String? urlFotoMedico;

  String get horaInicioCorta => horaInicio.split(':').take(2).join(':');
}

/// Un horario concreto reservable (o elegido) del mock-up V2.
class HorarioDisponible {
  const HorarioDisponible({
    required this.turnoId,
    required this.fecha, // DateTime con zona local (yyyy-MM-dd en transporte)
    required this.hora, // 'HH:mm'
    required this.numero, // 1..capacidadMaxima (numeración del mock)
  });

  final int turnoId;
  final DateTime fecha;
  final String hora;
  final int numero;

  /// La hora en el formato de transporte del contrato (D-5): `'HH:mm:ss'` —
  /// conversión única y mecánica (D-2: la grilla viva alineada a :00/:30,
  /// así que los segundos siempre cayeron en cero). Si algún día un backend
  /// devuelve slots con segundos ≠ 00, se ajusta acá (un solo lugar).
  String get horaTransporte => '$hora:00';

  /// ADICIÓN ÚNICA porteada del modelo móvil (unificación de firmas de la
  /// consolidación §2.1 del plan Móvil 4): fecha y hora completas de la
  /// franja (lo que viajaba como `fechaISO` del horario elegido en
  /// `turnos.js`). El wizard/tarjetas móviles y la agenda demo la usan para
  /// ordenar y presentar «Lunes __ de ___ · __:__ h».
  DateTime get fechaHora {
    final partes = hora.split(':');
    final h = int.tryParse(partes.first) ?? 0;
    final m = partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0;
    return DateTime(fecha.year, fecha.month, fecha.day, h, m);
  }
}

/// Fecha con sus horarios agrupados por consultorio (tarjeta del mock).
class DiaDisponible {
  const DiaDisponible({
    required this.fecha,
    required this.grupos, // List<GrupoHorarios>, ordenados por hora
    required this.total,
  });

  final DateTime fecha;
  final List<GrupoHorarios> grupos;
  final int total;

  /// Fecha de atención con TODOS sus horarios ya reservados: llega sin
  /// grupos y con `total == 0` (el calendario la pinta en rojo).
  bool get completo => total == 0;
}

class GrupoHorarios {
  const GrupoHorarios({
    required this.consultorio, // nombre cuando está resuelto; si no, null
    required this.consultorioId,
    required this.horarios,
  });

  final String? consultorio;
  final int consultorioId;
  final List<HorarioDisponible> horarios;
}
