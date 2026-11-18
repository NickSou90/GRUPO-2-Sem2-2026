import 'package:flutter/material.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/banner_mensaje.dart';

/// Textos de banner que fija el ViewModel al validar y al confirmar el alta
/// (fuente: mock-up F2 + `turnos.js`). Van aquí —no repetidos en la vista—
/// para que los textos que produce la lógica del alta vivan junto a ella;
/// la vista los reutiliza en sus tests.
abstract final class TextosAltaTurno {
  /// Banner de validación preventiva (`turnos.js · altaTurno`, paso 4.1A).
  static const bannerValidacion =
      'Complete los campos, indique un horario de fin posterior al inicio y '
      'horas en punto o y media.';

  /// Banner de éxito tras `201` (paso 4.2A).
  static const bannerExito =
      'Turno dado de alta. Ya está disponible para reservar órdenes.';

  /// Línea informativa de solo lectura de la vista: prefijo antes del número
  /// calculado (el cupo se muestra con el formato «$textoNumeros$numero
  /// $textoNumerosDetalle» cuando ya es calculable).
  static const textoNumeros = 'Números que se asignarán: ';

  /// Línea informativa: guión que muestra el hueco del número mientras el
  /// horario aún no cierra (ver [AltaTurnoViewModel.numerosCalculados]).
  static const textoNumerosPendiente = '—';

  /// Línea informativa: sufijo tras el número, la regla del cupo automático.
  static const textoNumerosDetalle = '(1 cada 30 minutos)';
}

/// Estados del alta: cargando los catálogos del formulario, listo para
/// operar (con o sin datos) y enviando el alta al backend.
enum EstadoAlta { cargandoFormulario, listo, enviando }

/// ViewModel de «Alta de turno» (CU 4.1, actor 📋 Funcionario).
///
/// `ChangeNotifier` puro: cero HTTP en la vista — la vista le pasa la
/// selección del usuario (pickers y selects) y este delega en [TurnoRepo].
/// Los errores `ApiError` nunca se ocultan como JSON: los banners llevan
/// `mensajeDeBackend` (RNF-09, español).
class AltaTurnoViewModel extends ChangeNotifier {
  AltaTurnoViewModel(this._repo);

  final TurnoRepo _repo;

  // Guarda para no notificar con la vista ya descartada (p. ej. carga con
  // red lenta + cierre de la pantalla).
  bool _descartado = false;

  EstadoAlta _estado = EstadoAlta.cargandoFormulario;
  (TipoBanner, String)? _banner;
  Turno? _exito;
  DatosFormularioAlta? _datosFormulario;

  // Cascada especialidad → médico (mock-up).
  int? _especialidadSeleccionada;

  // Horarios elegidos con el picker nativo (la vista pasa el TimeOfDay).
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFin;

  EstadoAlta get estado => _estado;
  (TipoBanner, String)? get banner => _banner;
  Turno? get exito => _exito;
  DatosFormularioAlta? get datosFormulario => _datosFormulario;

  TimeOfDay? get horaInicio => _horaInicio;
  TimeOfDay? get horaFin => _horaFin;

  /// Cupo automático para la línea informativa de la vista (el cálculo del
  /// client es SOLO presentación, D-1: la verdad operativa la calcula el
  /// server). `null` si el horario aún no es válido; notifica gratis porque
  /// se recalcula sobre `_horaInicio`/`_horaFin`, que ya notifican al cambiar.
  int? get numerosCalculados => calcularCapacidad(_horaInicio, _horaFin);

  int? get especialidadSeleccionada => _especialidadSeleccionada;

  /// Notifica a la vista; a no ser que el ViewModel ya esté descartado.
  void _aviso() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  /// Médicos de la especialidad elegida, en el orden del catálogo. Vacío sin
  /// especialidad seleccionada.
  List<Referencia> get medicosFiltrados {
    final datos = _datosFormulario;
    final especialidadId = _especialidadSeleccionada;
    if (datos == null || especialidadId == null) return const [];
    return [
      for (final medico in datos.medicos)
        if (medico.especialidadId == especialidadId) medico,
    ];
  }

  /// El select de médico se habilita solo con una especialidad que tenga
  /// médicos; sin ella muestra «Seleccione una especialidad primero».
  bool get puedeElegirMedico =>
      _especialidadSeleccionada != null && medicosFiltrados.isNotEmpty;

  /// Carga los catálogos del formulario (pasos 1–2 del CU 4.1). Con un
  /// `ApiError` queda en estado `listo` SIN datos y muestra el banner con
  /// `mensajeDeBackend`: la vista ofrece el botón «Reintentar».
  Future<void> cargarFormulario() async {
    _estado = EstadoAlta.cargandoFormulario;
    _banner = null;
    _aviso();
    try {
      _datosFormulario = await _repo.obtenerDatosFormularioAlta();
    } on ApiError catch (error) {
      _datosFormulario = null;
      _banner = (TipoBanner.error, error.mensajeDeBackend);
    }
    _estado = EstadoAlta.listo;
    _aviso();
  }

  /// Cascada especialidad → médicos (mock-up): al cambiar de especialidad la
  /// selección de médico queda inválida; la vista limpia su campo de médico.
  void seleccionarEspecialidad(int? id) {
    _especialidadSeleccionada = id;
    _aviso();
  }

  /// `showTimePicker` devuelve `TimeOfDay`: el VM la retiene y la convierte
  /// a `HH:mm:ss` al enviar (sin UTC).
  void seleccionarHoraInicio(TimeOfDay hora) {
    _horaInicio = hora;
    _aviso();
  }

  void seleccionarHoraFin(TimeOfDay hora) {
    _horaFin = hora;
    _aviso();
  }

  /// Texto corto «HH:mm» para el campo de solo lectura del picker.
  static String textoDeHora(TimeOfDay? hora) {
    if (hora == null) return '';
    return '${hora.hour.toString().padLeft(2, '0')}:'
        '${hora.minute.toString().padLeft(2, '0')}';
  }

  /// Botón «Limpiar» del mock-up: reinicia el formulario, oculta el banner y
  /// la sección de éxito, y re-deshabilita el médico (cascada a cero). Los
  /// catálogos cargados no se descartan.
  void limpiarFormulario() {
    _especialidadSeleccionada = null;
    _horaInicio = null;
    _horaFin = null;
    _exito = null;
    _banner = null;
    _aviso();
  }

  /// Envío del alta (pasos 3–5 del CU 4.1).
  ///
  /// Validación preventiva del brief y del mock (`turnos.js · altaTurno`):
  /// todos los campos obligatorios, horas alineadas `:00`/`:30` (D-2) y
  /// `horaInicio < horaFin` (dos horas iguales son inválidas). En fallo
  /// muestra el banner del mock y NO llama a la API. Los validators por
  /// campo (mensajes cortos) son responsabilidad de la vista.
  ///
  /// Con `201` guarda el `Turno` en [exito] y deja el estado listo para un
  /// próximo alta (la vista limpia sus campos). Con `ApiError` muestra el
  /// `mensajeDeBackend`:
  /// - `ErrorConflicto` (409, RN-03): el formulario NO se limpia — el
  ///   funcionario corrige franja/consultorio/médico y reintenta.
  /// - `ErrorDatosInvalidos` (400): la vista ya marcó los campos.
  /// - El resto (`ErrorSesion`, `ErrorNoEncontrado`, `ErrorConexion`,
  ///   `ErrorServidor`): aviso; el reintento es siempre manual.
  Future<void> enviar({
    required DiaSemana? dia,
    required int? especialidadId,
    required int? medicoId,
    required int? consultorioId,
    required TimeOfDay? horaInicio,
    required TimeOfDay? horaFin,
  }) async {
    final datosValidos =
        dia != null &&
        especialidadId != null &&
        medicoId != null &&
        consultorioId != null &&
        horaInicio != null &&
        horaFin != null &&
        alineada(horaInicio) &&
        alineada(horaFin) &&
        _minutosDe(horaInicio) < _minutosDe(horaFin);

    if (!datosValidos) {
      _banner = (TipoBanner.error, TextosAltaTurno.bannerValidacion);
      _aviso();
      return;
    }

    _estado = EstadoAlta.enviando;
    _aviso();
    try {
      final turno = await _repo.crearTurno(
        diaSemana: dia,
        horaInicio: _horaCompleta(horaInicio),
        horaFin: _horaCompleta(horaFin),
        medicoId: medicoId,
        especialidadId: especialidadId,
        consultorioId: consultorioId,
      );
      _exito = turno;
      _banner = (TipoBanner.exito, TextosAltaTurno.bannerExito);
      // Formulario limpio para el próximo alta (la vista limpia sus campos
      // al ver `exito != null`); los catálogos siguen cargados.
      _especialidadSeleccionada = null;
      _horaInicio = null;
      _horaFin = null;
    } on ApiError catch (error) {
      _banner = (TipoBanner.error, error.mensajeDeBackend);
    }
    _estado = EstadoAlta.listo;
    _aviso();
  }

  /// `LocalTime` backend: «HH:mm» + «:00», con ceros a la izquierda
  /// (p. ej. `09:00` → `09:00:00`).
  static String _horaCompleta(TimeOfDay hora) {
    final horas = hora.hour.toString().padLeft(2, '0');
    final minutos = hora.minute.toString().padLeft(2, '0');
    return '$horas:$minutos:00';
  }

  /// Hora alineada a la grilla de 30 minutos (D-2): minutos `:00` o `:30`.
  static bool alineada(TimeOfDay hora) => hora.minute == 0 || hora.minute == 30;

  /// 1 número cada 30 minutos; null si el horario aún no es válido.
  static int? calcularCapacidad(TimeOfDay? inicio, TimeOfDay? fin) {
    if (inicio == null || fin == null || !alineada(inicio) || !alineada(fin)) {
      return null;
    }
    final minutos = _minutosDe(fin) - _minutosDe(inicio);
    if (minutos <= 0 || minutos % 30 != 0) return null;
    return minutos ~/ 30; // 09:00–12:00 → 6
  }

  static int _minutosDe(TimeOfDay hora) => hora.hour * 60 + hora.minute;
}
