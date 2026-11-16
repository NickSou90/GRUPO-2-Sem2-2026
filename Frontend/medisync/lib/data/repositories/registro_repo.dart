import '../../domain/models/sesion.dart';
import '../services/api_client.dart';
import '../services/api_error.dart';
import '../services/token_provider.dart';
import 'registro_paciente_repo.dart';
import 'sesion_repo.dart';

/// CU 2.1 (plan móvil 1, §5) — interfaz de registro de paciente de la app
/// móvil. Implementaciones: [RegistroRepoHttp] (backend real) y
/// `RegistroRepoMock` (demo sin backend).
///
/// El registro LOGUEA DIRECTO (como el mockup `usuarios.js.registrarPaciente`):
/// el éxito devuelve la sesión creada, lista para guardar en `SesionActual`
/// y redirigir al portal; los errores saltan como `ApiError` con el mensaje
/// en español listo para el banner (`ApiError.mensajeDeBackend`).
abstract interface class RegistroRepo {
  /// Devuelve la sesión creada (loguea directo, como el mockup).
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  });
}

/// Registro real de la app móvil. El backend crea la cuenta con
/// `POST /api/pacientes/registro` (público) pero no abre sesión, así que,
/// creada la cuenta, se inicia sesión con el mismo correo y contraseña
/// (`POST /api/auth/login`) para mantener el «registrarse y entrar directo».
///
/// La web usa el mismo endpoint por `RegistroPacienteRepositoryHttp` desde
/// `RegistroView` (allí el usuario inicia sesión después).
class RegistroRepoHttp implements RegistroRepo {
  RegistroRepoHttp({
    required SesionRepo sesion,
    ApiClient? api,
    RegistroPacienteRepository? registro,
  }) : _login = sesion,
       _registro =
           registro ??
           RegistroPacienteRepositoryHttp(
             api ?? ApiClient(tokenProvider: const TokenProviderAnonimo()),
           );

  /// La cuenta quedó creada pero el inicio de sesión automático falló: el
  /// usuario ya puede entrar desde «Iniciar sesión».
  static const mensajeCuentaCreadaSinSesion =
      'Tu cuenta se creó, pero no se pudo iniciar sesión. '
      'Inicia sesión con tu correo y contraseña.';

  /// Inicio de sesión que sigue al alta (CU 1.1).
  final SesionRepo _login;
  final RegistroPacienteRepository _registro;

  @override
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  }) async {
    // La pantalla acepta la cédula con puntos/guion («1.234.567-8»); el
    // backend la espera solo con dígitos. Los errores del alta (padrón,
    // cuenta ya registrada, datos inválidos) salen tal cual del backend.
    await _registro.registrar(
      cedula: cedula.replaceAll(RegExp(r'[.\-\s]'), ''),
      email: email,
      password: password,
    );
    try {
      return await _login.iniciarSesion(correo: email.trim(), clave: password);
    } on ApiError {
      throw const ErrorServidor(mensajeCuentaCreadaSinSesion);
    }
  }
}
