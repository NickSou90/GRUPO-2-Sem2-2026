// Visor de agenda reserbable del wizard móvil (plan móvil 2 §5, M2): port de
// la lógica del mockup `Mock-Ups-mediSync/src/Paciente/movil/Reservar_Orden/
// script.js` — `especialidadesReservables` (derivada de los turnos, NO del
// catálogo), `medicosDeEspecialidad` + `proximoTurnoMedico` (tarjetas
// ordenadas por próximo disponible, sin disponibilidad al final) y
// `fechasMedico` (fechas unidas de todos los turnos del médico, agrupadas
// por consultorio, horas por franja `obtenerHorariosReservables`).
//
// Es un DATO demo (data layer): vive junto a las semillas y la fase de
// conexión lo sustituye por los listados del backend (helper TODO del plan
// web CU 2.2). Consumo: el ViewModel del wizard la recibe por constructor
// (default: turnos + ocupación demo, reloj inyectable para los tests).
import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva_paciente.dart';
import 'datos_demo_paciente.dart';
import 'datos_demo_turnos.dart';

/// Médico demo con su agenda derivada de los turnos (foto para las
/// tarjetas del wizard como la construye `renderMedicos` del mockup).
/// La identidad es el NOMBRE (los turnos demo no llevan id de médico; sin
/// nombres inventados — regla 1 del AGENTS.md).
class MedicoAgenda {
  const MedicoAgenda({
    required this.id,
    required this.nombre,
    required this.consultorios,
    required this.turnos,
    required this.proximo,
    required this.totalHorarios,
  });

  /// Identificador estable en el modo demo (el nombre del mockup).
  final String id;

  final String nombre;

  /// Consultorios de sus turnos, asc (etiqueta «Consultorios» de la tarjeta).
  final List<String> consultorios;

  /// Turnos semanales del médico que alimenta la agenda.
  final List<TurnoDemo> turnos;

  /// Primer horario disponible en las próximas 4 semanas (null: sin
  /// disponibilidad; las tarjetas sin disponibilidad saben el texto).
  final HorarioDisponible? proximo;

  /// Suma de horarios libres de todos sus turnos (meta de la tarjeta).
  final int totalHorarios;
}

/// Horas de UN consultorio dentro de una fecha (bloque `grupo-horas` del
/// mockup; etiqueta visible solo cuando hay más de un grupo).
class GrupoHorasAgenda {
  const GrupoHorasAgenda({required this.consultorio, required this.horarios});

  final String consultorio;

  /// Slots libres del consultorio ese día, asc por fecha-hora.
  final List<HorarioDisponible> horarios;
}

/// Fecha con sus horarios unidos de todos los turnos del médico, agrupados
/// por consultorio (tarjeta acordeón del mockup, `fechasMedico` de script.js).
class DiaAgenda {
  const DiaAgenda({required this.fecha, required this.grupos});

  final DateTime fecha;
  final List<GrupoHorasAgenda> grupos;

  /// Total de horarios libres del día («· N horarios» del acordeón).
  int get total => grupos.fold(0, (suma, grupo) => suma + grupo.horarios.length);
}

/// Orden de tarjetas de médicos (`script.js`): con próximo disponible
/// primero, asc por fecha-hora; los sin disponibilidad van al final.
int compararProximo(MedicoAgenda a, MedicoAgenda b) {
  final proximoA = a.proximo;
  final proximoB = b.proximo;
  if (proximoA == null && proximoB == null) return 0;
  if (proximoA == null) return 1;
  if (proximoB == null) return -1;
  return proximoA.fechaHora.compareTo(proximoB.fechaHora);
}

/// Agenda del wizard en el modo demo. La ocupación puede ser un SNAPSHOT
/// ([ocupadas], variante de test estática) o un PROVIDER VIVO
/// ([ocupadasViva], wiring del app): con el viva cada cálculo consulta el
/// estado actual del `ReservaRepoMock` compartido, así lo ya reservado —o
/// lo agregado por cualquier flujo— deja de ofrecerse como libre al
/// re-renderizar (revisión F1: agenda y mock LECTURAN el MISMO estado).
class DisponibilidadDemo {
  DisponibilidadDemo({
    List<TurnoDemo>? turnos,
    List<ReservaPaciente>? ocupadas,
    List<ReservaPaciente> Function()? ocupadasViva,
    DateTime Function()? ahora,
  }) : _turnos = turnos ?? turnosDemo,
       // `ignore` por línea: el initializing formal cambiaría el NOMBRE del
       // parámetro público (`ocupadas:`/`ocupadasViva:` → `_x:`, que rompe
       // la API usada desde las vistas y los tests).
       // ignore: prefer_initializing_formals
       _ocupadas = ocupadas,
       // ignore: prefer_initializing_formals
       _ocupadasViva = ocupadasViva,
       _ahora = ahora ?? DateTime.now;

  final List<TurnoDemo> _turnos;

  /// Ocupación demo SNAPSHOT (tests); null → semillas del mockup
  /// (`reservasDemoPaciente`), resueltas contra el reloj inyectable.
  List<ReservaPaciente>? _ocupadas;

  /// Ocupación VIVA del wiring del app (plan móvil 2 F1): precede al
  /// snapshot; típicamente `ReservaRepoMock.reservasActuales` del mock
  /// compartido, para que agenda y alta apunten al mismo estado.
  final List<ReservaPaciente> Function()? _ocupadasViva;
  final DateTime Function() _ahora;

  List<ReservaPaciente> get _reservas =>
      _ocupadasViva?.call() ??
      (_ocupadas ??= reservasDemoPaciente(ahora: _ahora));

  /// Especialidades CON turnos derivadas de los turnos demo (no del
  /// catálogo), en el orden de los turnos (`cargarEspecialidades` del
  /// mockup: Set de los `obtenerTurnos`).
  List<String> especialidades() {
    final nombres = <String>[];
    for (final turno in _turnos) {
      if (!nombres.contains(turno.especialidad)) nombres.add(turno.especialidad);
    }
    return List.unmodifiable(nombres);
  }

  /// Médicos de la especialidad con su foto de agenda, ordenados por próximo
  /// disponible (los sin disponibilidad al final).
  List<MedicoAgenda> medicosDe(String especialidad) {
    final mapa = <String, List<TurnoDemo>>{};
    final consultoriosPorMedico = <String, Set<String>>{};
    for (final turno in _turnos) {
      if (turno.especialidad != especialidad) continue;
      (mapa[turno.medico] ??= []).add(turno);
      (consultoriosPorMedico[turno.medico] ??= {}).add(turno.consultorio);
    }
    final medicos =
        [
          for (final MapEntry(key: nombre, :value) in mapa.entries)
            MedicoAgenda(
              id: nombre,
              nombre: nombre,
              consultorios: (consultoriosPorMedico[nombre] ?? {}).toList()..sort(),
              turnos: value,
              proximo: _proximoHorario(value),
              totalHorarios: value.fold(
                0,
                (suma, turno) => suma + _totalHorariosLibres(turno),
              ),
            ),
        ]..sort(compararProximo);
    return List.unmodifiable(medicos);
  }

  /// Fechas del médico (unión de todos sus turnos) agrupadas por
  /// consultorio y con horas en asc (`fechasMedico` del mockup).
  List<DiaAgenda> diasDeMedico(MedicoAgenda medico) {
    final ahora = _ahora();
    // Map por fecha (asc) → consultorio → horario de ese consultorio.
    final porFecha = <DateTime, Map<String, List<HorarioDisponible>>>{};
    for (final turno in medico.turnos) {
      for (final fecha in fechasDeTurno(turno, ahora: ahora)) {
        final horas = horariosReservablesEn(
          turno,
          fecha,
          ahora: ahora,
          ocupadas: _reservas,
        );
        if (horas.isEmpty) continue;
        final grupo = porFecha
            .putIfAbsent(fecha, () => {})
            .putIfAbsent(turno.consultorio, () => []);
        grupo.addAll(horas);
      }
    }
    final fechas = porFecha.keys.toList()..sort();
    return [
      for (final fecha in fechas)
        DiaAgenda(
          fecha: fecha,
          grupos: [
            for (final MapEntry(key: consultorio, value: horas)
                in porFecha[fecha]!.entries)
              GrupoHorasAgenda(
                consultorio: consultorio,
                horarios: horas
                  ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora)),
              ),
          ],
        ),
    ];
  }

  /// Primer horario disponible de los turnos (`proximoTurnoMedico` del
  /// mockup: mínimo `fechaISO` entre las horas reservables de cada turno).
  HorarioDisponible? _proximoHorario(List<TurnoDemo> turnos) {
    final ahora = _ahora();
    HorarioDisponible? proximo;
    for (final turno in turnos) {
      for (final fecha in fechasDeTurno(turno, ahora: ahora)) {
        for (final horario in horariosReservablesEn(
          turno,
          fecha,
          ahora: ahora,
          ocupadas: _reservas,
        )) {
          if (proximo == null ||
              horario.fechaHora.isBefore(proximo.fechaHora)) {
            proximo = horario;
          }
        }
      }
    }
    return proximo;
  }

  int _totalHorariosLibres(TurnoDemo turno) {
    final ahora = _ahora();
    var total = 0;
    for (final fecha in fechasDeTurno(turno, ahora: ahora)) {
      total += horariosReservablesEn(
        turno,
        fecha,
        ahora: ahora,
        ocupadas: _reservas,
      ).length;
    }
    return total;
  }
}
