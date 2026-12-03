import '../../../../l10n/idioma_app.dart';
import '../../../compartidas/iniciar_sesion/textos_iniciar_sesion.dart';

/// CU 1.1 móvil (plan móvil 1, M3) — textos de la pantalla de inicio de
/// sesión EN móvil. La auth card es LA MISMA de los mockups
/// `Iniciar_Sesion` (F2) y de Registrarse móvil (F1), así que los literales
/// `TextosIniciarSesion` (única fuente; nada hardcodeado en la
/// vista). Solo los textos propios del bloque de pie de la
/// tarjeta móvil viven acá. Salen del idioma en uso ([textosActuales]).
abstract final class TextosIniciarSesionMovil {
  // ─── Reuso de la fuente web (mismos literales de la auth card) ──────────
  static String get titulo => TextosIniciarSesion.titulo;
  static String get subtitulo => TextosIniciarSesion.subtitulo;
  static String get etiquetaCorreo => TextosIniciarSesion.etiquetaCorreo;
  static String get placeholderCorreo => TextosIniciarSesion.placeholderCorreo;
  static String get etiquetaClave => TextosIniciarSesion.etiquetaClave;
  static String get botonIniciarSesion => TextosIniciarSesion.accionLogin;

  /// RF-04: enlace a la pantalla móvil «Recuperar contraseña».
  static String get olvidePassword => TextosIniciarSesion.olvidePassword;

  // ─── Contraseña (máscara de puntos del mock móvil de Registrarse, F1) ──
  static const placeholderContrasenia = '••••••••';

  // ─── Validación preventiva local (port de los validadores del web view) ─
  static String get validacionCorreo => TextosIniciarSesion.validacionCorreo;
  static String get validacionClave => TextosIniciarSesion.validacionClave;

  // ─── App móvil exclusiva de pacientes ──────────────────────────────────
  static String get bannerSoloPacientes =>
      TextosIniciarSesion.bannerPerfilNoPermitido;

  // ─── Pie de la tarjeta móvil ────────────────────────────────────────────
  /// Link "¿Primera vez? **Crear cuenta**" (espejo del "¿Ya tienes cuenta?
  /// **Inicia sesión**" de la tarjeta móvil de registro, F1).
  static String get preguntaRegistro => textosActuales.loginPrimeraVez;
  static String get linkCrearCuenta => textosActuales.loginCrearCuenta;

  /// Encabezado del bloque de chips demo (mock `Acceso rápido de prueba:`).
  static String get tituloAccesoRapido => textosActuales.loginAccesoRapido;
}
