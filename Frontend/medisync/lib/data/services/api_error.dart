import '../../l10n/idioma_app.dart';

/// Errores tipados que produce el [ApiClient].
///
/// La clasificación es por código de estado HTTP (los `title`/`detail`
/// cambian por controller); [mensajeDeBackend] conserva el `detail` del
/// ProblemDetail RFC 7807 cuando el backend lo envía, para mostrarlo tal
/// cual en la UI (RNF-09: mensajes en español).
///
/// Ejemplo de consumo en el ViewModel:
/// ```dart
/// try {
///   final turno = await repositorio.darAlta(request);
/// } on ApiError catch (error) {
///   switch (error) {
///     case ErrorConflicto(:var mensajeDeBackend):      // 409 solapamiento
///     case ErrorDatosInvalidos(:var mensajeDeBackend): // 400
///     case ErrorSesion(:var mensajeDeBackend):         // 401/403
///   }
/// }
/// ```
sealed class ApiError implements Exception {
  /// Mensaje recibido (el `detail` del backend, ya traducido si trajo
  /// `codigo`); null usa [mensajePorDefecto].
  final String? _mensaje;

  /// Estado HTTP, si la respuesta existió (`null` para [ErrorConexion]).
  final int? status;

  const ApiError(this._mensaje, [this.status]);

  /// Mensaje para mostrar en la UI.
  String get mensajeDeBackend => _mensaje ?? mensajePorDefecto;

  /// Mensaje genérico de la familia, en el idioma activo.
  String get mensajePorDefecto => textosActuales.datProblemaServidor;

  @override
  String toString() => '$runtimeType(status: $status): $mensajeDeBackend';
}

/// 400–422: datos inválidos o confirmación inconsistente.
class ErrorDatosInvalidos extends ApiError {
  const ErrorDatosInvalidos(String super.mensajeDeBackend, [super.status]);
}

/// 401/403: sin token, token inválido o rol sin permiso.
class ErrorSesion extends ApiError {
  const ErrorSesion([super.mensajeDeBackend, super.status]);

  @override
  String get mensajePorDefecto => textosActuales.datSesionNoValidada;
}

/// 404: recurso inexistente (p. ej. `TurnoInexistenteException`).
class ErrorNoEncontrado extends ApiError {
  const ErrorNoEncontrado(String super.mensajeDeBackend, [super.status]);
}

/// 409: conflicto de agenda (p. ej. `SolapamientoTurnoException`).
class ErrorConflicto extends ApiError {
  const ErrorConflicto(String super.mensajeDeBackend, [super.status]);
}

/// 500+: falla del backend (el `detail` español no está garantizado fuera
/// de los controllers con handler propio).
class ErrorServidor extends ApiError {
  const ErrorServidor([super.mensajeDeBackend, super.status]);
}

/// Timeout, sin conexión o respuesta con formato inesperado. La
/// clasificación por código no aplica: el transporte falló antes.
/// No hay reintentos automáticos: la política de reintento vive en el
/// repositorio o en el ViewModel.
class ErrorConexion extends ApiError {
  /// Detalle técnico del fallo (p. ej. `ClientException: Failed to fetch`),
  /// solo para depurar: la UI muestra siempre [mensajeDeBackend].
  final String? causa;

  const ErrorConexion([super.mensajeDeBackend]) : causa = null;

  /// Fallo del transporte: guarda la excepción como [causa] y deja el
  /// mensaje traducido por defecto, para no mostrar el texto técnico.
  ErrorConexion.porFallo(Object excepcion)
      : causa = excepcion.toString(),
        super(null);

  @override
  String toString() =>
      causa == null ? super.toString() : '${super.toString()} (causa: $causa)';

  @override
  String get mensajePorDefecto => textosActuales.datSinConexion;
}
