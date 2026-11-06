import '../../domain/models/sesion.dart';
import '../services/api_client.dart';
import '../services/token_provider.dart';
import 'registro_paciente_repo.dart';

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

/// RF-04/flujo web — envoltorio HTTP del alta de pacientes para la web.
///
/// Distinto del contrato móvil [`RegistroRepo`]: no loguea directo ni devuelve
/// `Sesion`; delega en `RegistroPacienteRepositoryHttp` (`POST
/// /api/pacientes/registro`) y solo confirma que la respuesta es válida.
/// La web usa las vistas `RegistroView` / `RegistroViewModel`, que dependen de
/// `RegistroPacienteRepository` directamente.
class RegistroRepoHttp {
  RegistroRepoHttp({ApiClient? api})
    : _repositorio = RegistroPacienteRepositoryHttp(
        api ?? ApiClient(tokenProvider: const TokenProviderAnonimo()),
      );

  final RegistroPacienteRepository _repositorio;

  Future<void> registrar({
    required String ci,
    required String correo,
    required String clave,
  }) async {
    await _repositorio.registrar(cedula: ci, email: correo, password: clave);
  }
}
