/// Padrón DEMO de pacientes habilitados para registrarse (CU 2.1) y cuentas
/// demo ya existentes — portados 1:1 del mockup (F2, `src/usuarios.js`).
///
/// Patrón "datos demo" como `datos_demo_paciente.dart`: cero red, cero
/// backend; el día de la conexión estos datos desaparecen y entra el repo
/// HTTP a través de la interfaz `RegistroRepo` congelada.
///
library;
///
/// - [padronDemoPacientes] simula `medisync_padron_pacientes` de localStorage:
///   las altas que el administrador hizo antes de que el paciente se
///   registrara (el mock exige que cédula Y correo coincidan con una misma
///   entrada del padrón para dar el alta).
/// - [cuentasDemoRegistradas] simula `medisync_usuarios` (solo lo que el
///   registro necesita: correo y cédula para detectar duplicados). Los
///   usuarios internos del mock (médico/funcionario/admin) no tienen cédula;
///   la representamos como cadena vacía y el repo la ignora (igual que
///   `usuarios.js.validarDuplicados`, que salta cuentas sin cédula).

import '../../domain/models/sesion.dart';

/// Entrada del padrón demo: paciente dado de alta por la institución.
///
/// [cedula] guarda SOLO DÍGITOS (7 u 8), como `darAltaPaciente` del mock que
/// normaliza la cédula antes de guardarla en el padrón.
class EntradaPadronDemo {
  const EntradaPadronDemo({
    required this.cedula,
    required this.correo,
    required this.nombre,
    required this.apellido,
  });

  /// Cédula normalizada (7 u 8 dígitos, sin `.` ni `-`).
  final String cedula;

  /// Correo del alta (comparado normalizado: trim + minúsculas).
  final String correo;

  final String nombre;
  final String apellido;
}

/// Cuenta demo ya registrada (solo campos que el registro necesita para
/// detectar duplicados; la contraseña demo del mock es `123` y no interviene).
class CuentaDemoRegistrada {
  const CuentaDemoRegistrada({required this.correo, this.cedula = ''});

  final String correo;

  /// Vacía para las cuentas internas del mock (médico/funcionario/admin),
  /// igual que en `USUARIOS_INICIALES` de `usuarios.js`.
  final String cedula;
}

/// Padrón demo (`medisync_padron_pacientes` del mock):
/// - Romina Oliveira: cédula `4.821.934-2` (la del placeholder del mockup y
///   de la cuenta demo paciente de `USUARIOS_INICIALES`).
/// - Los demás pacientes: altas plausibles con formato uruguayo (cédula de
///   7 u 8 dígitos sin punto ni guion; la cédula de 8 dígitos es válida).
const List<EntradaPadronDemo> padronDemoPacientes = [
  EntradaPadronDemo(
    cedula: '48219342', // 4.821.934-2 (mockup Romina Oliveira)
    correo: 'paciente@medisync.com',
    nombre: 'Romina',
    apellido: 'Oliveira',
  ),
  EntradaPadronDemo(
    cedula: '39452168', // 3.945.216-8
    correo: 'lucia.fernandez@example.com',
    nombre: 'Lucía',
    apellido: 'Fernández',
  ),
  EntradaPadronDemo(
    cedula: '17529043', // 1.752.904-3
    correo: 'andres.perez@example.com',
    nombre: 'Andrés',
    apellido: 'Pérez',
  ),
  EntradaPadronDemo(
    cedula: '64823715', // 6.482.371-5
    correo: 'sofia.gonzalez@example.com',
    nombre: 'Sofía',
    apellido: 'González',
  ),
  EntradaPadronDemo(
    cedula: '91238456', // 9.123.845-6
    correo: 'martin.diaz@example.com',
    nombre: 'Martín',
    apellido: 'Díaz',
  ),
];

/// Cuentas demo ya registradas (`medisync_usuarios`, `USUARIOS_INICIALES`).
const List<CuentaDemoRegistrada> cuentasDemoRegistradas = [
  CuentaDemoRegistrada(correo: 'paciente@medisync.com', cedula: '48219342'),
  CuentaDemoRegistrada(correo: 'admin@medisync.com', cedula: '34158921'),
  // Los usuarios internos del mock no tienen cédula → '' (se salta en la
  // comparación de duplicados, como hace `validarDuplicados` de usuarios.js).
  CuentaDemoRegistrada(correo: 'medico@medisync.com'),
  CuentaDemoRegistrada(correo: 'funcionario@medisync.com'),
];

/// Normaliza la cédula quitando `.`/`-`/espacios (port de
/// `usuarios.js.normalizarCedula`: `String(cedula).replace(/[.\-\s]/g, '')`).
String normalizarCedulaDemo(String cedula) =>
    cedula.replaceAll(RegExp(r'[.\-\s]'), '');

/// true si la cédula normalizada tiene 7 u 8 dígitos (port de
/// `usuarios.js.validarCedula`: `/^\d{7,8}$/`).
bool validarCedulaDemo(String cedula) =>
    RegExp(r'^\d{7,8}$').hasMatch(normalizarCedulaDemo(cedula));

/// Normaliza el correo: trim + minúsculas (port de
/// `usuarios.js.normalizarEmail`).
String normalizarCorreoDemo(String email) => email.trim().toLowerCase();

/// true si el correo tiene `algo@algo.algo` (port del regex de
/// `usuarios.js.validarEmail`: `/^[^\s@]+@[^\s@]+\.[^\s@]+$/`).
bool validarCorreoDemo(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalizarCorreoDemo(email));

/// Nombre demo derivado del CORREO (nunca hardcodear usuarios del mockup):
/// primera parte del correo antes de la `@`, como hace `SesionRepoDemo`
/// para la sesión simulada (`D-FE1`).
String nombreDemoDeCorreo(String correo) {
  final normalizado = normalizarCorreoDemo(correo);
  return normalizado.split('@').first;
}

/// Sesión demo del registro: tokens simulados, perfil PACIENTE (el registro
/// móvil solo crea pacientes) y nombre derivable del correo (`D-FE1`).
Sesion sesionDemoDeRegistro({
  required String cedula,
  required String correo,
}) => Sesion(
  tokenAcceso: 'token-demo-no-real',
  tokenRefresco: null,
  // Id demo derivado de la cédula normalizada (único por cuenta nueva).
  usuarioId: 'paciente-${normalizarCedulaDemo(cedula)}',
  correo: normalizarCorreoDemo(correo),
  nombreCompleto: nombreDemoDeCorreo(correo),
  perfil: Perfil.PACIENTE,
);
