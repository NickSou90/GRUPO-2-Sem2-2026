import '../../../compartidas/iniciar_sesion/textos_iniciar_sesion.dart';

/// CU 1.1 móvil (plan móvil 1, M3) — textos de la pantalla de inicio de
/// sesión EN móvil. La auth card es LA MISMA de los mockups
/// `Iniciar_Sesion` (F2) y de Registrarse móvil (F1), así que los literales
/// `TextosIniciarSesion` (única fuente; nada hardcodeado en la vista —
/// regla AGENTS.md). Solo los textos propios del bloque de pie de la
/// tarjeta móvil viven acá.
abstract final class TextosIniciarSesionMovil {
  // ─── Reuso de la fuente web (mismos literales de la auth card) ──────────
  static const titulo = TextosIniciarSesion.titulo; // 'Bienvenido'
  static const subtitulo = TextosIniciarSesion.subtitulo;
  static const etiquetaCorreo = TextosIniciarSesion.etiquetaCorreo;
  static const placeholderCorreo = TextosIniciarSesion.placeholderCorreo;
  static const etiquetaClave = TextosIniciarSesion.etiquetaClave;
  static const botonIniciarSesion = TextosIniciarSesion.accionLogin;

  /// RF-04: enlace a la pantalla móvil «Recuperar contraseña».
  static const olvidePassword = TextosIniciarSesion.olvidePassword;

  // ─── Contraseña (máscara de puntos del mock móvil de Registrarse, F1) ──
  static const placeholderContrasenia = '••••••••';

  // ─── Validación preventiva local (port de los validadores del web view) ─
  static const validacionCorreo = TextosIniciarSesion.validacionCorreo;
  static const validacionClave = TextosIniciarSesion.validacionClave;

  // ─── App móvil exclusiva de pacientes ──────────────────────────────────
  static const bannerSoloPacientes =
      TextosIniciarSesion.bannerPerfilNoPermitido;

  // ─── Pie de la tarjeta móvil ────────────────────────────────────────────
  /// Link "¿Primera vez? **Crear cuenta**" (espejo del "¿Ya tenés cuenta?
  /// **Iniciá sesión**" de la tarjeta móvil de registro, F1; la web dice
  /// "¿Todavía no tienes cuenta? / Registrate" — tono rioplatense móvil).
  static const preguntaRegistro = '¿Primera vez?';
  static const linkCrearCuenta = 'Crear cuenta';

  /// Encabezado del bloque de chips demo (mock `Acceso rápido de prueba:`).
  static const tituloAccesoRapido = 'Acceso rápido de prueba:';
}
