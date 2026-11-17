/// Textos del flujo «Reservar Orden» y de la confirmación (plan móvil 2,
/// mockups `Paciente/movil/Reservar_Orden` + `Confirmacion_Reserva`).
/// Centralizados —no repetidos en las vistas— siguiendo el patrón de
/// `TextosAltaTurno`/`TextosIniciarSesion`: las pruebas reutilizan las
/// constantes y ningún texto visible cambia.
abstract final class TextosReservaOrden {
  // ─── Wizard (Reservar_Orden) ──────────────────────────────────────────────

  /// Etiqueta y placeholder del paso 1 (dropdown readonly).
  static const etiquetaEspecialidad = 'Especialidad';
  static const hintSelectorEspecialidad = 'Seleccionar especialidad';
  static const tooltipSelectorEspecialidad = 'Elegir especialidad';

  /// Paso 2 (tarjetas de médicos).
  static const etiquetaMedico = 'Médico';
  static const prefijoProximoDisponible = 'Próximo disponible: ';
  static const sinDisponibilidadProximas = 'Sin disponibilidad en las próximas cuatro semanas';
  static const sufijoHorariosLibres = ' horarios libres';

  /// Paso 3 (acordeones por fecha y chips por consultorio).
  static const etiquetaHorariosDisponibles = 'Horarios disponibles';
  static const sufijoDiaPlural = ' horarios';
  static const sufijoDiaSingular = ' horario';
  /// Indicación bajo el calendario mientras no hay día elegido.
  static const elegirDiaCalendario =
      'Elegí un día en verde para ver sus horarios.';

  static const sinHorariosDelMedico =
      'No hay horarios disponibles para este médico '
      'en las próximas cuatro semanas.';

  /// Paso 4.1 (resumen) y submit.
  static const etiquetaResumen = 'Fecha y horario elegidos';
  static const botonConfirmar = 'Confirmar Reserva';
  static const mensajeSinSeleccion =
      'Seleccioná especialidad, médico y horario para confirmar la reserva.';

  /// Banner de éxito temporal de la vista (fallback sin pantalla de M4).
  static String bannerExitoFallback(String codigoReserva) =>
      'Reserva $codigoReserva confirmada.';

  /// Semántica del check de la tarjeta de médico (aria-pressed del mock).
  static const semanticsMedicoSeleccionado = 'Médico seleccionado';

  // ─── Confirmación (Confirmacion_Reserva) ─────────────────────────────────

  static const confirmacionTitulo = '¡Reserva Confirmada!';
  static const confirmacionSubtitulo =
      'Tu consulta médica fue agendada correctamente.';
  static const semanticsReservaConfirmada = 'Reserva confirmada';

  /// Prefijo del badge de código (`script.js`: `'#' + reserva.id`).
  static const prefijoCodigo = 'Código: #';

  // Datos del Paciente (los datos ausentes muestran «Sin dato», mock).
  static const tituloDatosPaciente = 'Datos del Paciente';
  static const campoNombreCompleto = 'Nombre completo';
  static const campoCedula = 'Cédula de Identidad';
  static const campoEmail = 'Email de contacto';
  static const datoAusente = 'Sin dato';

  // Detalles de la Reserva.
  static const tituloDetallesReserva = 'Detalles de la Reserva';
  static const campoEspecialidad = 'Especialidad';
  static const campoMedico = 'Médico';
  static const campoDiaHora = 'Día y Hora';
  static const campoEstado = 'Estado';
  static const estadoConfirmada = 'Confirmada';
  static const campoConsultorio = 'Consultorio';
  static const campoNumeroAtencion = 'Número de atención';

  /// Nota informativa de ventanilla del mockup (alert-info, 15 minutos).
  static String notaVentanilla(String codigoReserva) =>
      'Guardá el código #$codigoReserva y presentalo en ventanilla '
      'al menos 15 minutos antes de la consulta.';

  // Acciones.
  static const accionNuevaReserva = 'Nueva Reserva';
  static const accionIrAlInicio = 'Ir al Inicio';
}
