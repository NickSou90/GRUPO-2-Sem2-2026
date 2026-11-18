import 'package:flutter/foundation.dart';

import '../../../domain/models/agenda.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/consulta.dart';
import '../../../data/repositories/agenda_medica_repo.dart';
import '../../../data/repositories/consulta_repo.dart';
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
    SeleccionAgendaMedica? seleccion,
  }) : seleccion = seleccion ?? SeleccionAgendaMedica();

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
  int? especialidadPaseId;
  String? tipoPase;
  DateTime? vencimientoPase;
  int? paseId;
}
