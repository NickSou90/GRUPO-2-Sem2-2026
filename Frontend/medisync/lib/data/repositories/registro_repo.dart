import '../../domain/models/sesion.dart';

/// CU 2.1 (plan móvil 1, §5) — interfaz de registro de paciente.
///
/// CONGELADA: la única implementación hoy es `RegistroRepoMock` (mock-only);
/// en la fase de conexión entra `RegistroRepoHttp` (anotado en-plane:
/// `POST /api/auth/registro`) reemplazando el mock en UNA línea — las vistas
/// y los ViewModels no cambian.
///
/// El registro LOGUEA DIRECTO (como el mockup `usuarios.js.registrarPaciente`):
/// el éxito devuelve la sesión creada, lista para guardar en `SesionActual`
/// y redirigir al portal; los errores saltan como `ApiError` con el mensaje
/// en español listo para el banner (`ApiError.mensajeDeBackend`).
///
abstract interface class RegistroRepo {
  /// Devuelve la sesión creada (loguea directo, como el mockup).
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  });
}
