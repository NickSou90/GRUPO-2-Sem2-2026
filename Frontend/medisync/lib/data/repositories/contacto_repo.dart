import '../services/api_client.dart';

/// Formulario público «Contacto»: manda el mensaje a la casilla del centro y
/// una confirmación (texto fijo, sin el mensaje) al correo de quien escribió.
abstract interface class ContactoRepo {
  Future<void> enviar({
    required String nombre,
    required String correo,
    required String mensaje,
  });
}

/// `POST /api/contacto` (público, sin token). Los errores salen como
/// `ApiError`: 400 con datos inválidos y 429 si se superó el límite de
/// mensajes, ambos con el mensaje del backend en `mensajeDeBackend`.
class ContactoRepoHttp implements ContactoRepo {
  // ignore: prefer_initializing_formals
  ContactoRepoHttp({required ApiClient api}) : _api = api;

  final ApiClient _api;

  @override
  Future<void> enviar({
    required String nombre,
    required String correo,
    required String mensaje,
  }) async {
    await _api.post(
      '/api/contacto',
      sinToken: true,
      cuerpo: {
        'nombre': nombre.trim(),
        'email': correo.trim(),
        'mensaje': mensaje.trim(),
      },
    );
  }
}
