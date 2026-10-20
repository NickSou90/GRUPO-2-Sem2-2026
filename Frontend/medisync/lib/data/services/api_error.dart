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
  final String mensajeDeBackend;

  /// Estado HTTP, si la respuesta existió (`null` para [ErrorConexion]).
  final int? status;

  const ApiError(this.mensajeDeBackend, [this.status]);

  @override
  String toString() => '$runtimeType(status: $status): $mensajeDeBackend';
}

/// 400–422: datos inválidos o confirmación inconsistente.
class ErrorDatosInvalidos extends ApiError {
  const ErrorDatosInvalidos(super.mensajeDeBackend, [super.status]);
}

/// 401/403: sin token, token inválido o rol sin permiso.
class ErrorSesion extends ApiError {
  const ErrorSesion([super.mensajeDeBackend = 'No se pudo validar la sesión.', super.status]);
}

/// 404: recurso inexistente (p. ej. `TurnoInexistenteException`).
class ErrorNoEncontrado extends ApiError {
  const ErrorNoEncontrado(super.mensajeDeBackend, [super.status]);
}

/// 409: conflicto de agenda (p. ej. `SolapamientoTurnoException`).
class ErrorConflicto extends ApiError {
  const ErrorConflicto(super.mensajeDeBackend, [super.status]);
}

/// 500+: falla del backend (el `detail` español no está garantizado fuera
/// de los controllers con handler propio).
class ErrorServidor extends ApiError {
  const ErrorServidor([super.mensajeDeBackend = 'Ocurrió un problema del servidor.', super.status]);
}

/// Timeout, sin conexión o respuesta con formato inesperado. La
/// clasificación por código no aplica: el transporte falló antes.
/// No hay reintentos automáticos: la política de reintento vive en el
/// repositorio o en el ViewModel.
class ErrorConexion extends ApiError {
  const ErrorConexion([super.mensajeDeBackend = 'No se pudo conectar con el servidor.']);
}
