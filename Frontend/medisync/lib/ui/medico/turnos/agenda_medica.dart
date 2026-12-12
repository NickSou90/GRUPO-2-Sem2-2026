import 'package:flutter/foundation.dart';

import '../../../domain/models/agenda.dart';
import '../../../domain/models/antecedentes_paciente.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/consulta.dart';
import '../../../domain/models/pase_consulta.dart';
import '../../../data/repositories/agenda_medica_repo.dart';
import '../../../data/repositories/consulta_repo.dart';
import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/historia_clinica_medico_repo.dart';
import '../../../data/repositories/pase_repo.dart';

class AgendaMedica {
  AgendaMedica({
    this.medicoId,
    this.turnos = const [],
    this.reservas = const [],
    this.especialidades = const [],
    this.repositorio,
    this.repositorioConsultas,
    this.repositorioPases,
    this.repositorioParaConsulta,
    this.repositorioRealizadas,
    this.repositorioEspecialidades,
    this.repositorioHistoria,
    SeleccionAgendaMedica? seleccion,
  }) : seleccion = seleccion ?? SeleccionAgendaMedica();

  /// Historia clínica de los pacientes del médico; null → la real (HTTP).
  final HistoriaClinicaMedicoRepository? repositorioHistoria;

  /// «Otorgar pase»: de dónde salen las consultas que registró el médico.
  final ConsultasRealizadasRepository? repositorioRealizadas;

  /// Especialidades para elegir a cuál va un pase; null → la fábrica real.
  final EspecialidadRepository? repositorioEspecialidades;

  /// Última lista de «Otorgar pase» con su filtro (la ruta del detalle busca
  /// acá la consulta elegida y al volver se conserva la búsqueda).
  List<ConsultaRealizada> realizadas = const [];
  int totalRealizadas = 0;
  String busquedaRealizadas = '';
  DateTime? fechaRealizadas;
  OrdenConsultasRealizadas ordenRealizadas = OrdenConsultasRealizadas.fecha;
  bool realizadasAscendente = false;

  /// La consulta [consultaId] de «Otorgar pase»; null si no está en la lista.
  ConsultaRealizada? buscarRealizada(int? consultaId) {
    if (consultaId == null) return null;
    for (final consulta in realizadas) {
      if (consulta.consultaId == consultaId) return consulta;
    }
    return null;
  }

  /// Reemplaza en la lista la consulta con el mismo id (p. ej. con más pases).
  void actualizarRealizada(ConsultaRealizada consulta) {
    realizadas = [
      for (final actual in realizadas)
        actual.consultaId == consulta.consultaId ? consulta : actual,
    ];
  }

  /// «Crear consulta»: de dónde salen las reservas emitidas sin consulta.
  final ReservasParaConsultaRepository? repositorioParaConsulta;

  /// Última lista de «Crear consulta» (la ruta del formulario busca acá la
  /// reserva elegida).
  List<ReservaOrden> paraConsulta = const [];

  /// La reserva [reservaId] de «Crear consulta»; null si no está en la lista.
  ReservaOrden? buscarParaConsulta(int? reservaId) {
    if (reservaId == null) return null;
    for (final reserva in paraConsulta) {
      if (reserva.id == reservaId) return reserva;
    }
    return null;
  }

  int? medicoId;
  List<TurnoSemanal> turnos;
  List<ReservaOrden> reservas;
  List<Especialidad> especialidades;
  final AgendaMedicaRepository? repositorio;
  final ConsultaRepository? repositorioConsultas;
  final PaseRepository? repositorioPases;
  final SeleccionAgendaMedica seleccion;
  final _borradores = <int, BorradorConsulta>{};

  TurnoSemanal? buscarTurno(int? id) {
    for (final turno in turnos) {
      if (turno.id == id &&
          turno.medicoId == medicoId &&
          turno.estado == EstadoTurno.habilitado) {
        return turno;
      }
    }
    return null;
  }

  ReservaOrden? buscarReserva(int? turnoId, int? reservaId) {
    if (reservaId == null || buscarTurno(turnoId) == null) return null;
    for (final reserva in reservas) {
      if (reserva.id == reservaId && reserva.turnoId == turnoId) {
        return reserva;
      }
    }
    return null;
  }

  BorradorConsulta borrador(int reservaId) =>
      _borradores.putIfAbsent(reservaId, BorradorConsulta.new);

  void limpiar() {
    _borradores.clear();
    medicoId = null;
    turnos = const [];
    reservas = const [];
    especialidades = const [];
    paraConsulta = const [];
    realizadas = const [];
    totalRealizadas = 0;
    busquedaRealizadas = '';
    fechaRealizadas = null;
    ordenRealizadas = OrdenConsultasRealizadas.fecha;
    realizadasAscendente = false;
  }
}

class SeleccionAgendaMedica extends ChangeNotifier {
  SeleccionAgendaMedica({DateTime? fecha})
    : _fecha = DateUtilsAgenda.soloFecha(fecha ?? DateTime.now());

  DateTime _fecha;
  DateTime? _diaSeleccionado;

  DateTime get fecha => _fecha;
  DateTime? get diaSeleccionado => _diaSeleccionado;
  DateTime get inicioSemana => DateUtilsAgenda.inicioSemana(_fecha);
  DateTime get finSemana =>
      DateTime(inicioSemana.year, inicioSemana.month, inicioSemana.day + 6);

  void cambiarSemana(DateTime fecha) {
    final nueva = DateUtilsAgenda.soloFecha(fecha);
    if (DateUtilsAgenda.inicioSemana(nueva) == inicioSemana) return;
    _fecha = nueva;
    _diaSeleccionado = null;
    notifyListeners();
  }

  void seleccionarDia(DateTime fecha) {
    final nueva = DateUtilsAgenda.soloFecha(fecha);
    if (nueva == _diaSeleccionado) return;
    _fecha = nueva;
    _diaSeleccionado = nueva;
    notifyListeners();
  }

  void mostrarReserva(ReservaOrden reserva) => seleccionarDia(reserva.fecha);
}

abstract final class DateUtilsAgenda {
  static DateTime inicioSemana(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day - fecha.weekday % 7);

  static String fechaCorta(DateTime fecha) =>
      '${fecha.day}/${fecha.month}/${fecha.year}';

  static DateTime soloFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  static bool mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// Estado temporal de la interfaz, identificado por la reserva real.
// No asigna identificadores de consulta ni simula persistencia en el servidor.
class BorradorConsulta {
  String motivo = '';
  String diagnostico = '';
  String tratamiento = '';
  String seguimiento = '';
  String otrosDatos = '';
  Consulta? consultaRegistrada;

  /// Pases agregados al formulario; se otorgan al confirmar la consulta.
  List<PaseSolicitado> pases = [];

  /// Enfermedades y alergias agregadas o quitadas en el formulario; se
  /// guardan al confirmar la consulta.
  final enfermedades = CambiosAntecedentes();
  final alergias = CambiosAntecedentes();

  CambiosAntecedentes cambios(TipoAntecedente tipo) => switch (tipo) {
    TipoAntecedente.enfermedad => enfermedades,
    TipoAntecedente.alergia => alergias,
  };
}
