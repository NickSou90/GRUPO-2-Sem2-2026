/// CU 2.1 (plan móvil 1, §2.1) — textos de la pantalla "Registrarse" móvil.
/// Port de F1 (`Mock-Ups-mediSync/src/Paciente/movil/Registrarse/index.html`
/// + `script.js`): TODOS los textos viven acá (regla AGENTS.md: nada
/// hardcodeado en las vistas).
abstract final class TextosRegistrarseMovil {
  // ─── Tarjeta (logo + títulos) ────────────────────────────────────────────
  static const titulo = 'Cree su cuenta';
  static const subtitulo =
      'Regístrese con la cédula y el correo dados de alta en la institución';

  // ─── Campo cédula ────────────────────────────────────────────────────────
  static const etiquetaCedula = 'Cédula';
  static const hintCedula =
      'Complétela, incluido el dígito verificador. Puede usar puntos y guion.';
  static const placeholderCedula = '4.821.934-2';

  // ─── Campo correo ────────────────────────────────────────────────────────
  static const etiquetaCorreo = 'Correo electrónico';
  static const placeholderCorreo = 'tunombre@dominio.com';

  // ─── Campo contraseña ────────────────────────────────────────────────────
  static const etiquetaContrasenia = 'Contraseña';
  static const placeholderContrasenia = '••••••••';

  // ─── Acciones y links ────────────────────────────────────────────────────
  static const botonCrearCuenta = 'Crear cuenta';
  static const promptYaTenesCuenta = '¿Ya tiene cuenta?';
  static const linkIniciarSesion = 'Inicie sesión';

  // ─── Cartel de éxito (alert-verde del mock, `alertExito`) ────────────────
  static const cartelExito = '¡Cuenta creada con éxito! Redirigiendo...';

  // ─── Validación preventiva local (`submit` con campos vacíos, script.js) ─
  static const bannerCamposObligatorios =
      'Por favor, complete todos los campos obligatorios.';
}
