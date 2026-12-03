import '../../../../l10n/idioma_app.dart';

/// CU 2.1 (plan móvil 1, §2.1) — textos de la pantalla "Registrarse" móvil.
/// Port de F1 (`Mock-Ups-mediSync/src/Paciente/movil/Registrarse/index.html`
/// + `script.js`): TODOS los textos viven acá (nada
/// hardcodeado en las vistas).
abstract final class TextosRegistrarseMovil {
  // ─── Tarjeta (logo + títulos) ────────────────────────────────────────────
  static String get titulo => textosActuales.pacCreaTuCuenta;
  static String get subtitulo => textosActuales.pacRegistroMovilIntro;

  // ─── Campo cédula ────────────────────────────────────────────────────────
  static String get etiquetaCedula => textosActuales.pacCedula;
  static String get hintCedula => textosActuales.pacCedulaMovilAyuda;
  static const placeholderCedula = '4.821.934-2';

  // ─── Campo correo ────────────────────────────────────────────────────────
  static String get etiquetaCorreo => textosActuales.comunCorreoElectronico;
  static String get placeholderCorreo => textosActuales.pacCorreoEjemploTuNombre;

  // ─── Campo contraseña ────────────────────────────────────────────────────
  static String get etiquetaContrasenia => textosActuales.comunContrasena;
  static const placeholderContrasenia = '••••••••';

  // ─── Acciones y links ────────────────────────────────────────────────────
  static String get botonCrearCuenta => textosActuales.pacCrearCuenta;
  static String get promptYaTenesCuenta => textosActuales.pacYaTienesCuenta;
  static String get linkIniciarSesion => textosActuales.pacIniciaSesion;

  // ─── Cartel de éxito (alert-verde del mock, `alertExito`) ────────────────
  static String get cartelExito => textosActuales.pacCuentaCreadaRedirigiendo;

  // ─── Validación preventiva local (`submit` con campos vacíos, script.js) ─
  static String get bannerCamposObligatorios => textosActuales.pacCompletaObligatorios;
}
