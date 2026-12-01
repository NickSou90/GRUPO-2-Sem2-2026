import '../../domain/models/sesion.dart';
import '../services/api_error.dart';
import 'datos_demo_padron.dart';
import 'registro_repo.dart';

/// Registro mock del paciente (CU 2.1) — porta 1:1 la lógica demo de
/// `usuarios.js.registrarPaciente` (F2), con el ORDEN de validaciones del
/// mock: primero los datos básicos, después los DUPLICADOS contra las
/// cuentas ya registradas y al final el padrón de pacientes.
///
/// Familia de errores (§8.3; todos con mensaje en ESPAÑOL listo para el
/// banner, tomados EXACTOS de `usuarios.js` y su pantalla de alta):
/// - `ErrorDatosInvalidos` (400): cédula fuera de 7–8 dígitos o correo
///   inválido (textos de `validarDatosAlta`), contraseña vacía (texto
///   combinado de `registrarPaciente`).
/// - `ErrorConflicto` (409): correo/cédula ya registrados
///   (`validarDuplicados`).
/// - `ErrorSesion` (403): la cédula+correo no coinciden con el padrón demo
///   ("No estás habilitado para registrarte…").
///
/// Éxito (§8.2): crea y devuelve la `Sesion` demo (perfil PACIENTE, tokens
/// simulados, nombre derivado del correo — nunca hardcodear usuarios del
/// mockup). El caller la guarda en `SesionActual` y redirige al portal.
///
/// Constructor inyectable para tests: padrón y cuentas demo reemplazables.
class RegistroRepoMock implements RegistroRepo {
  const RegistroRepoMock({
    this.padron = padronDemoPacientes,
    this.cuentas = cuentasDemoRegistradas,
  });

  /// Altas del padrón demo (cédula+correo deben coincidir con UNA entrada).
  final List<EntradaPadronDemo> padron;

  /// Cuentas demo ya registradas, para detectar duplicados.
  final List<CuentaDemoRegistrada> cuentas;

  @override
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  }) async {
    // ---- 1. Datos básicos (mock: `registrarPaciente` exige los 3) --------
    // Contraseña sin recortar espacios vacía → texto combinado del mock.
    if (password.trim().isEmpty) {
      throw const ErrorDatosInvalidos(
        'Ingrese una cédula completa, un correo válido y una contraseña.',
        400,
      );
    }
    if (!validarCedulaDemo(cedula)) {
      throw const ErrorDatosInvalidos(
        'Ingrese la cédula completa, incluido el dígito verificador '
        '(7 u 8 dígitos).',
        400,
      );
    }
    if (!validarCorreoDemo(email)) {
      throw const ErrorDatosInvalidos(
        'Ingresa un correo electrónico válido.',
        400,
      );
    }

    // ---- 2. Duplicados contra las cuentas demo (mock: validarDuplicados) --
    final correoNormalizado = normalizarCorreoDemo(email);
    final cedulaNormalizada = normalizarCedulaDemo(cedula);
    if (cuentas.any(
      (cuenta) => normalizarCorreoDemo(cuenta.correo) == correoNormalizado,
    )) {
      throw const ErrorConflicto(
        'Ya existe un registro con este correo electrónico.',
        409,
      );
    }
    if (cuentas.any(
      (cuenta) =>
          cuenta.cedula.isNotEmpty &&
          normalizarCedulaDemo(cuenta.cedula) == cedulaNormalizada,
    )) {
      throw const ErrorConflicto(
        'Ya existe un registro con esta cédula.',
        409,
      );
    }

    // ---- 3. Padrón demo: cédula Y correo deben coincidir en UNA entrada --
    final entradaPadron = padron.where(
      (entrada) =>
          normalizarCedulaDemo(entrada.cedula) == cedulaNormalizada &&
          normalizarCorreoDemo(entrada.correo) == correoNormalizado,
    );
    if (entradaPadron.isEmpty) {
      throw const ErrorSesion(
        'No está habilitado para registrarse. La cédula y el correo deben '
        'coincidir con el padrón de la institución. Comuníquese con la '
        'institución para revisar sus datos.',
        403,
      );
    }

    // ---- 4. Éxito: la cuenta queda creada y la sesión se devuelve ---------
    return sesionDemoDeRegistro(cedula: cedulaNormalizada, correo: email);
  }
}
