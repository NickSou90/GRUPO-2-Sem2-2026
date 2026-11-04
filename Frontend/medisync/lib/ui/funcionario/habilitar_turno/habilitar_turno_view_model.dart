import 'package:flutter/material.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/turno.dart';

class HabilitarTurnoViewModel extends ChangeNotifier {
  HabilitarTurnoViewModel(this._repo);

  final TurnoRepo _repo;
  bool _descartado = false;
  bool _cargando = false;
  int? _turnoEnProceso;
  List<Turno> _turnos = const [];
  String? _error;
  String? _mensaje;

  bool get cargando => _cargando;
  int? get turnoEnProceso => _turnoEnProceso;
  List<Turno> get turnos => _turnos;
  String? get error => _error;
  String? get mensaje => _mensaje;

  void _aviso() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true;
    _error = null;
    _mensaje = null;
    _aviso();
    try {
      _turnos = await _repo.listarTurnosSuspendidosTemporales();
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
      _turnos = const [];
    } on FormatException {
      _error = 'El servidor devolvió un listado de turnos inválido.';
      _turnos = const [];
    } on ArgumentError {
      _error = 'El servidor devolvió datos de turnos inválidos.';
      _turnos = const [];
    } finally {
      _cargando = false;
      _aviso();
    }
  }

  Future<void> habilitar({
    required int turnoId,
    required DiaSemana diaSemana,
    required TimeOfDay horaInicio,
    required TimeOfDay horaFin,
  }) async {
    _error = null;
    _mensaje = null;
    final inicioMinutos = horaInicio.hour * 60 + horaInicio.minute;
    final finMinutos = horaFin.hour * 60 + horaFin.minute;
    if (horaInicio.minute % 30 != 0 ||
        horaFin.minute % 30 != 0 ||
        inicioMinutos >= finMinutos) {
      _error =
          'El horario debe tener horas en punto o y media, y la hora de fin '
          'debe ser posterior a la de inicio.';
      _aviso();
      return;
    }

    _turnoEnProceso = turnoId;
    _aviso();
    try {
      await _repo.habilitarTurno(
        turnoId: turnoId,
        diaSemana: diaSemana,
        horaInicio: _horaCompleta(horaInicio),
        horaFin: _horaCompleta(horaFin),
      );
      _turnos = _turnos.where((turno) => turno.id != turnoId).toList();
      _mensaje = 'El turno #$turnoId quedó habilitado.';
    } on ApiError catch (error) {
      _error = error.mensajeDeBackend;
    } on FormatException {
      _error = 'El servidor devolvió una respuesta de turno inválida.';
    } on ArgumentError {
      _error = 'El servidor devolvió una respuesta de turno inválida.';
    } finally {
      _turnoEnProceso = null;
      _aviso();
    }
  }

  static String _horaCompleta(TimeOfDay hora) =>
      '${hora.hour.toString().padLeft(2, '0')}:'
      '${hora.minute.toString().padLeft(2, '0')}:00';
}
