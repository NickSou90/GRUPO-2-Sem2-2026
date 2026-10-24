// Semilla demo del CU 2.2 — fiel a `Mock-Ups-mediSync/src/turnos.js` (seed
// `MEDICOS_TURNO` + `obtenerTurnos`/`obtenerReservasTurno`) y al check de
// `pases.js · obtenerPasesPaciente`/`tienePaseVigente`, pero con los TIPOS del
// contrato del backend (ids int, `DiaSemana`/`EstadoTurno`, `TurnoReservable`).
//
// Ajustes demo del comportamiento definidos en la semilla (plan §6.1) para
// poder probar cada banner SIN backend:
//   1. Psiquiatría `requierePase: true` y NO hay pases demo vigentes → el
//      POST demo lanza el 409 de pase.
//   2. Oftalmología con `capacidadMaxima` reducida a 1 y una reserva demo
//      de OTRO paciente ocupando la fecha → el slot se ve «libre» en la
//      agenda (su numero/hora no coinciden con las franjas, como en
//      `turnos.js`) y el POST demo reprueba por cupo (409).
//   3. Duplicado en vivo: la reserva confirmada queda en el estado del mock;
//      la segunda del mismo turno+fecha dispara el 409 de duplicado.
//   4. Corte RN-06: las franjas de HOY a menos de 15 minutos no se ofrecen
//      y confirmarlas tras el corte responde 404 («ventanilla»).
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva.dart';
import '../../domain/models/turno.dart';

// ---------------------------------------------------------------------------
// Catálogo (§6.4 del plan) — lo expone el mock (si la fase de lógica lo
// necesita como modelo compartido, se mueve a domain/models sin cetear nada).
// ---------------------------------------------------------------------------

/// Especialidad con flag de pase (`EspecialidadDTO.requierePase`).
class ReferenciaEspecialidad {
  const ReferenciaEspecialidad({
    required this.id,
    required this.nombre,
    required this.requierePase,
  });
  final int id;
  final String nombre;
  final bool requierePase;
}

/// Consultorio con nombre de presentación («Consultorio N» o ubicación).
class ReferenciaConsultorio {
  const ReferenciaConsultorio({required this.id, required this.nombre});
  final int id;
  final String nombre;
}

/// Catálogo para el dropdown y la resolución de nombres del mock-up V2.
class CatalogoReserva {
  const CatalogoReserva({
    required this.especialidades,
    required this.consultorios,
  });
  final List<ReferenciaEspecialidad> especialidades;
  final List<ReferenciaConsultorio> consultorios;
}

// ---------------------------------------------------------------------------
// Reservas demo (fechas resueltas contra el reloj del mock)
// ---------------------------------------------------------------------------

/// Reserva demo del estado del mock (patrón `medisync_reservas` de
/// `turnos.js`). La hora es la de su franja (`turnos.js` guarda
/// `fechaISO` con hora); solo se usa para las exclusiones de la agenda.
class ReservaDemo {
  const ReservaDemo({
    required this.id,
    required this.turnoId,
    required this.pacienteId,
    required this.fecha,
    required this.hora,
    required this.numero,
  });

  final int id;
  final int turnoId;
  final int pacienteId;
  final DateTime fecha; // solo fecha (medianoche local)
  final String hora; // 'HH:mm'
  final int numero;
}

/// Pase demo con la forma mínima de `pases.js` (para el flag requierePase).
class PaseDemo {
  const PaseDemo({
    required this.pacienteId,
    required this.especialidadDestino,
    required this.fechaVencimiento,
  });

  final int pacienteId;
  final String especialidadDestino;
  final DateTime fechaVencimiento;
}

/// `tienePaseVigente` de `pases.js`: pase de la especialidad con
/// vencimiento hoy o posterior (comparación por fecha, no hora).
bool tienePaseTipado(
  List<PaseDemo> pases, {
  required int pacienteId,
  required String especialidad,
  required DateTime ahora,
}) {
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  return pases.any(
    (pase) =>
        pase.pacienteId == pacienteId &&
        pase.especialidadDestino.trim().toLowerCase() ==
            especialidad.trim().toLowerCase() &&
        !pase.fechaVencimiento.isBefore(hoy),
  );
}

// ---------------------------------------------------------------------------
// Contenedor del seed
// ---------------------------------------------------------------------------

/// Seed demo completo del CU 2.2. La demo por defecto es [DatosDemoReserva.demo];
/// los tests pueden instanciar variantes (p. ej. con suspensión o con pases)
/// sin tocar la semilla demo.
class DatosDemoReserva {
  const DatosDemoReserva({
    required this.especialidades,
    required this.consultorios,
    required this.turnos,
    required this.reservasDemo,
    required this.pases,
    required this.suspensiones,
    required this.paciente,
    required this.idPaciente,
    required this.idPrimeraReservaNueva,
  });

  final List<ReferenciaEspecialidad> especialidades;
  final List<ReferenciaConsultorio> consultorios;
  final List<TurnoReservable> turnos;

  /// Reservas demo con fechas resueltas contra el reloj del mock.
  final List<ReservaDemo> reservasDemo;

  /// Pases demo (vacía por defecto → el 409 de pase es demo-producible).
  final List<PaseDemo> pases;

  /// Datos del paciente para el ticket del mock (los nombres de presentación
  /// vienen acá; la sesión real del CU 1.1 reemplaza la fuente sin tocar vistas).
  final DatosPacienteReserva paciente;

  /// Suspensión demo por turnoId (`desde`, fecha incluida): las fechas
  /// iguales o posteriores se descartan (plan §6.2 paso 2). El seed demo no
  /// trae suspensiones; disponible para variantes de test.
  final Map<int, DateTime> suspensiones;

  /// El paciente demo al que pertenecen las reservas y los datos del ticket.
  final int idPaciente;

  /// Primer id para las reservas que el mock confirma (autoincremental).
  final int idPrimeraReservaNueva;

  /// Catálogo listo para el dropdown/UX del mock-up.
  CatalogoReserva get catalogo =>
      CatalogoReserva(especialidades: especialidades, consultorios: consultorios);

  // -- Semilla demo ---------------------------------------------------------

  /// Semilla fiel a `turnos.js` con los ajustes demo del plan §6.1.
  ///
  /// [ahora] resuelve las fechas de las reservas demo (en turnos.js son
  /// «próximas fechas» del turno-1 y del turno-2).
  static DatosDemoReserva demo({DateTime Function()? ahora}) {
    final reloj = ahora ?? DateTime.now;
    final ahoraResuelto = reloj();

    // `MEDICOS_TURNO` de turnos.js, mismos 8 médicos con ids int 1..8.
    const especialidades = <ReferenciaEspecialidad>[
      ReferenciaEspecialidad(id: 1, nombre: 'Terapia', requierePase: false),
      ReferenciaEspecialidad(
          id: 2, nombre: 'Oftalmología', requierePase: false),
      ReferenciaEspecialidad(id: 3, nombre: 'Pediatría', requierePase: false),
      // Ajuste demo 1: Psiquiatría requiere pase y no hay pases demo.
      ReferenciaEspecialidad(id: 4, nombre: 'Psiquiatría', requierePase: true),
      ReferenciaEspecialidad(id: 5, nombre: 'Psicología', requierePase: false),
      ReferenciaEspecialidad(id: 6, nombre: 'Urología', requierePase: false),
      // Cardiología del brief: requiere pase y SIN turnos — el dropdown del
      // mock-up solo lista especialidades con turnos, así que no aparece.
      ReferenciaEspecialidad(
          id: 7, nombre: 'Cardiología', requierePase: true),
    ];

    const consultorios = <ReferenciaConsultorio>[
      ReferenciaConsultorio(id: 1, nombre: 'Consultorio 1'),
      ReferenciaConsultorio(id: 2, nombre: 'Consultorio 2'),
      ReferenciaConsultorio(id: 3, nombre: 'Consultorio 3'),
      ReferenciaConsultorio(id: 4, nombre: 'Consultorio 4'),
      ReferenciaConsultorio(id: 5, nombre: 'Consultorio 5'),
      ReferenciaConsultorio(id: 6, nombre: 'Consultorio 6'),
    ];

    final turnos = <TurnoReservable>[
      _turno(
        id: 1,
        medicoId: 1,
        medico: 'Dr. Orlando Fernández',
        especialidadId: 1,
        especialidad: 'Terapia',
        consultorioId: 3,
        dia: DiaSemana.MIERCOLES,
        inicio: '09:00:00',
        fin: '12:00:00',
        capacidadMaxima: 12,
      ),
      // Ajuste demo 2: Oftalmología con capacidad 1 (en turnos.js era 16).
      _turno(
        id: 2,
        medicoId: 5,
        medico: 'Dra. Laura Méndez',
        especialidadId: 2,
        especialidad: 'Oftalmología',
        consultorioId: 5,
        dia: DiaSemana.JUEVES,
        inicio: '14:00:00',
        fin: '18:00:00',
        capacidadMaxima: 1,
      ),
      _turno(
        id: 3,
        medicoId: 3,
        medico: 'Dra. María Ortega',
        especialidadId: 3,
        especialidad: 'Pediatría',
        consultorioId: 1,
        dia: DiaSemana.VIERNES,
        inicio: '09:00:00',
        fin: '12:00:00',
        capacidadMaxima: 12,
      ),
      _turno(
        id: 4,
        medicoId: 2,
        medico: 'Dr. Felipe Benítez',
        especialidadId: 1,
        especialidad: 'Terapia',
        consultorioId: 2,
        dia: DiaSemana.JUEVES,
        inicio: '08:00:00',
        fin: '12:00:00',
        capacidadMaxima: 16,
      ),
      _turno(
        id: 5,
        medicoId: 4,
        medico: 'Dr. Enrique Ramírez',
        especialidadId: 3,
        especialidad: 'Pediatría',
        consultorioId: 1,
        dia: DiaSemana.JUEVES,
        inicio: '09:00:00',
        fin: '12:00:00',
        capacidadMaxima: 12,
      ),
      _turno(
        id: 6,
        medicoId: 6,
        medico: 'Dr. Andrés Silva',
        especialidadId: 4,
        especialidad: 'Psiquiatría',
        consultorioId: 4,
        dia: DiaSemana.VIERNES,
        inicio: '09:00:00',
        fin: '12:00:00',
        capacidadMaxima: 12,
      ),
      _turno(
        id: 7,
        medicoId: 7,
        medico: 'Dra. Sofía Castro',
        especialidadId: 5,
        especialidad: 'Psicología',
        consultorioId: 6,
        dia: DiaSemana.JUEVES,
        inicio: '09:00:00',
        fin: '12:00:00',
        capacidadMaxima: 12,
      ),
      _turno(
        id: 8,
        medicoId: 8,
        medico: 'Dr. Gonzalo Morales',
        especialidadId: 6,
        especialidad: 'Urología',
        consultorioId: 5,
        dia: DiaSemana.MIERCOLES,
        inicio: '08:00:00',
        fin: '12:00:00',
        capacidadMaxima: 16,
      ),
    ];

    // Reservas demo (fechas resueltas contra el reloj, como `turnos.js` que
    // las sembró sobre la «próxima fecha» de cada turno):
    //  · MS-74921 → turno-1, próximo Miércoles 10:30, número 7.
    //  · MS-74922 → turno-1, la semana siguiente 09:00, número 1.
    //  · Oftalmología (ajuste demo 2) → próximo Jueves reservable, EXTRA del
    //    mock con paciente distinto para reproducir cupo agotado (409).
    final fecha1 = _proximaFecha(
      DiaSemana.MIERCOLES,
      '10:30',
      ahoraResuelto,
    );
    final reservasDemo = <ReservaDemo>[];
    if (fecha1 != null) {
      reservasDemo.add(
        ReservaDemo(
          id: 74921,
          turnoId: 1,
          pacienteId: _idPacienteDemo,
          fecha: fecha1,
          hora: '10:30',
          numero: 7,
        ),
      );
      reservasDemo.add(
        ReservaDemo(
          id: 74922,
          turnoId: 1,
          pacienteId: _idPacienteDemo,
          fecha: fecha1.add(const Duration(days: 7)),
          hora: '09:00',
          numero: 1,
        ),
      );
    }
    final fechaOftalmologia =
        _proximaFechaReservable(DiaSemana.JUEVES, '14:00', ahoraResuelto);
    if (fechaOftalmologia != null) {
      reservasDemo.add(
        ReservaDemo(
          // Un numero/hora que NO coinciden con la única franja del turno
          // (14:00, número 1): el slot se ve libre y el POST demo reprueba
          // por cupo (ajuste demo 2 del plan §6.1).
          id: 74923,
          turnoId: 2,
          pacienteId: _idPacienteOtroDemo,
          fecha: fechaOftalmologia,
          hora: '15:30',
          numero: 2,
        ),
      );
    }

    return DatosDemoReserva(
      especialidades: especialidades,
      consultorios: consultorios,
      turnos: turnos,
      reservasDemo: reservasDemo,
      pases: const [], // No hay pases demo vigentes (ajuste demo 1).
      suspensiones: const {}, // El seed de turnos.js no trae suspensiones.
      paciente: pacienteDemo,
      idPaciente: _idPacienteDemo,
      idPrimeraReservaNueva: 74924,
    );
  }

  static const int _idPacienteDemo = 1;
  static const int _idPacienteOtroDemo = 2;

  // Datos del paciente del ticket (fuente: `turnos.js`, reserva base del
  // mock; NUNCA hardcodeados en vistas — regla 1 del AGENTS.md).
  static const pacienteDemo = DatosPacienteReserva(
    nombre: 'Romina Oliveira',
    cedula: '4.821.934-2',
    correo: 'paciente@medisync.com',
  );

  /// Variedad de test: pases vigentes para el paciente demo (evita el 409).
  static DatosDemoReserva conPasesDemo({DateTime Function()? ahora}) {
    final reloj = ahora ?? DateTime.now;
    final base = demo(ahora: reloj);
    const vencLargo = Duration(days: 30);
    return DatosDemoReserva(
      especialidades: base.especialidades,
      consultorios: base.consultorios,
      turnos: base.turnos,
      reservasDemo: base.reservasDemo,
      pases: [
        PaseDemo(
          pacienteId: _idPacienteDemo,
          especialidadDestino: 'Psiquiatría',
          fechaVencimiento: reloj().add(vencLargo),
        ),
      ],
      suspensiones: base.suspensiones,
      paciente: base.paciente,
      idPaciente: base.idPaciente,
      idPrimeraReservaNueva: base.idPrimeraReservaNueva,
    );
  }

  // -- Helpers del seed ------------------------------------------------------

  /// Construye `TurnoReservable` con `estado: HABILITADO` y los nombres
  /// completos del modo demo.
  static TurnoReservable _turno({
    required int id,
    required int medicoId,
    required String medico,
    required int especialidadId,
    required String especialidad,
    required int consultorioId,
    required DiaSemana dia,
    required String inicio,
    required String fin,
    required int capacidadMaxima,
  }) {
    return TurnoReservable(
      id: id,
      medicoId: medicoId,
      especialidadId: especialidadId,
      consultorioId: consultorioId,
      diaSemana: dia,
      horaInicio: inicio,
      horaFin: fin,
      estado: EstadoTurno.HABILITADO,
      capacidadMaxima: capacidadMaxima,
      nombreMedico: medico,
      nombreEspecialidad: especialidad,
      nombreConsultorio: 'Consultorio $consultorioId',
    );
  }

  /// `proximaFechaTurno` de `turnos.js`: primera fecha desde hoy (ventana de
  /// 8 días) cuyo día coincida y cuya hora del día sea posterior a `ahora`.
  static DateTime? _proximaFecha(
    DiaSemana dia,
    String hora,
    DateTime ahora,
  ) {
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final (h, m) = _partesDeHora(hora);
    for (var i = 0; i < 8; i++) {
      final fecha = hoy.add(Duration(days: i));
      if (fecha.weekday != _diaDe(dia)) continue;
      if (DateTime(fecha.year, fecha.month, fecha.day, h, m).isAfter(ahora)) {
        return fecha;
      }
    }
    return null;
  }

  /// Primera fecha cuyo horario requiere reserva (RN-06): la franja de las
  /// [hora] debe estar a 15 minutos o más de `ahora` para que el slot se vea
  /// y el POST repruebe por cupo con la agenda visible.
  static DateTime? _proximaFechaReservable(
    DiaSemana dia,
    String hora,
    DateTime ahora,
  ) {
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final (h, m) = _partesDeHora(hora);
    final limite = ahora.add(const Duration(minutes: 15));
    for (var i = 0; i < 28; i++) {
      final fecha = hoy.add(Duration(days: i));
      if (fecha.weekday != _diaDe(dia)) continue;
      if (DateTime(fecha.year, fecha.month, fecha.day, h, m)
          .isBefore(limite)) {
        continue;
      }
      return fecha;
    }
    return null;
  }

  static (int, int) _partesDeHora(String hora) {
    final partes = hora.split(':');
    return (int.parse(partes[0]), int.parse(partes[1]));
  }

  /// Dart weekday: LUNES=1 … DOMINGO=7 — coincide con DiaSemana.index + 1.
  static int _diaDe(DiaSemana dia) => dia.index + 1;
}
