import '../../../../l10n/idioma_app.dart';

/// Textos del flujo «Reservar Orden» y de la confirmación (plan móvil 2,
/// mockups `Paciente/movil/Reservar_Orden` + `Confirmacion_Reserva`).
/// Centralizados —no repetidos en las vistas— siguiendo el patrón de
/// `TextosAltaTurno`/`TextosIniciarSesion`: las pruebas reutilizan las
/// constantes y ningún texto visible cambia.
abstract final class TextosReservaOrden {
  // ─── Wizard (Reservar_Orden) ──────────────────────────────────────────────

  /// Etiqueta y placeholder del paso 1 (dropdown readonly).
  static String get etiquetaEspecialidad => textosActuales.comunEspecialidad;
  static String get hintSelectorEspecialidad => textosActuales.pacSeleccionarEspecialidad;
  static String get tooltipSelectorEspecialidad => textosActuales.pacElegirEspecialidad;

  /// Paso 2 (tarjetas de médicos).
  static String get etiquetaMedico => textosActuales.rolMedico;
  static String get prefijoProximoDisponible =>
      '${textosActuales.pacProximoDisponibleEtiqueta} ';
  static String get sinDisponibilidadProximas => textosActuales.pacSinDisponibilidad;
  static String get sufijoHorariosLibres =>
      ' ${textosActuales.pacSufijoHorariosLibres}';

  /// Paso 3 (acordeones por fecha y chips por consultorio).
  static String get etiquetaHorariosDisponibles => textosActuales.pacHorariosDisponibles;
  static String get sufijoDiaPlural => ' ${textosActuales.pacSufijoHorarios}';
  static String get sufijoDiaSingular => ' ${textosActuales.pacSufijoHorario}';
  /// Indicación bajo el calendario mientras no hay día elegido.
  static String get elegirDiaCalendario => textosActuales.pacEligeDiaVerde;

  static String get sinHorariosDelMedico => textosActuales.pacSinHorariosMedico;

  /// Paso 4.1 (resumen) y submit.
  static String get etiquetaResumen => textosActuales.pacFechaHorarioElegidos;
  static String get botonConfirmar => textosActuales.pacConfirmarReserva;
  static String get mensajeSinSeleccion => textosActuales.pacSeleccionaParaConfirmar;

  /// Banner de éxito temporal de la vista (fallback sin pantalla de M4).
  static String bannerExitoFallback(String codigoReserva) =>
      textosActuales.pacReservaCodigoConfirmada(codigoReserva);

  /// Semántica del check de la tarjeta de médico (aria-pressed del mock).
  static String get semanticsMedicoSeleccionado => textosActuales.pacMedicoSeleccionado;

  // ─── Confirmación (Confirmacion_Reserva) ─────────────────────────────────

  static String get confirmacionTitulo => textosActuales.pacReservaConfirmada;
  static String get confirmacionSubtitulo => textosActuales.pacReservaConfirmadaDetalle;
  static String get semanticsReservaConfirmada => textosActuales.pacReservaConfirmadaSemantica;

  /// Prefijo del badge de código (`script.js`: `'#' + reserva.id`).
  static String get prefijoCodigo => textosActuales.pacPrefijoCodigo;

  // Datos del Paciente (los datos ausentes muestran «Sin dato», mock).
  static String get tituloDatosPaciente => textosActuales.pacDatosPaciente;
  static String get campoNombreCompleto => textosActuales.comunNombreCompleto;
  static String get campoCedula => textosActuales.comunCedula;
  static String get campoEmail => textosActuales.pacCorreoContacto;
  static String get datoAusente => textosActuales.pacSinDato;

  // Detalles de la Reserva.
  static String get tituloDetallesReserva => textosActuales.pacDetallesReserva;
  static String get campoEspecialidad => textosActuales.comunEspecialidad;
  static String get campoMedico => textosActuales.rolMedico;
  static String get campoDiaHora => textosActuales.pacDiaYHora;
  static String get campoEstado => textosActuales.comunEstado;
  static String get estadoConfirmada => textosActuales.pacConfirmada;
  static String get campoConsultorio => textosActuales.comunConsultorio;
  static String get campoNumeroAtencion => textosActuales.pacNumeroAtencion;

  /// Nota informativa de ventanilla del mockup (alert-info, 15 minutos).
  static String notaVentanilla(String codigoReserva) =>
      textosActuales.pacNotaVentanilla(codigoReserva);

  // Acciones.
  static String get accionNuevaReserva => textosActuales.pacNuevaReserva;
  static String get accionIrAlInicio => textosActuales.comunIrAlInicio;
}
