import '../../../l10n/idioma_app.dart';

/// Textos del CU 1.1 — LITERALES del mock-up `Iniciar_Sesion/index.html`.
/// Los mensajes de error del backend (`detail`) se muestran tal cual en el
/// banner; estos textos son para la página, validación local y fallos sin
/// detalle (transporte / 5xx sin JSON). Salen del idioma en uso
/// ([textosActuales]).
abstract final class TextosIniciarSesion {
  static String get titulo => textosActuales.loginTitulo;
  static String get tituloVentana => textosActuales.loginAccion;
  static String get subtitulo => textosActuales.loginSubtitulo;
  static String get etiquetaCorreo => textosActuales.comunCorreoElectronico;
  static String get placeholderCorreo => textosActuales.loginPlaceholderCorreo;
  static String get etiquetaClave => textosActuales.comunContrasena;
  static String get olvidePassword => textosActuales.loginOlvidePassword;
  static String get accionLogin => textosActuales.loginAccion;

  // Tarjeta embebida en la pantalla pública (hero).
  static String get tituloTarjeta => textosActuales.loginAccion;
  static String get etiquetaCorreoTarjeta =>
      textosActuales.comunCorreoElectronico;
  static String get accionIngresar => textosActuales.loginIngresar;
  static String get mostrarClave => textosActuales.comunMostrarContrasena;
  static String get ocultarClave => textosActuales.comunOcultarContrasena;
  static String get pieRegistro => textosActuales.loginPieRegistro;
  static String get accionRegistro => textosActuales.loginAccionRegistro;
  static String get validacionCorreo => textosActuales.loginValidacionCorreo;
  static String get validacionClave => textosActuales.loginValidacionClave;
  static String get bannerValidacion => textosActuales.loginBannerValidacion;
  static String get errorServidor => textosActuales.loginErrorServidor;

  /// Login con un perfil que la pantalla no admite (hoy: el login móvil,
  /// exclusivo de pacientes).
  static String get bannerPerfilNoPermitido =>
      textosActuales.loginPerfilNoPermitido;

  // Verificación en dos pasos (paso del código).
  static String get tituloCodigo => textosActuales.comunVerificacionDosPasos;
  static String explicacionCodigo(String correo) =>
      textosActuales.loginExplicacionCodigo(correo);
  static String get etiquetaCodigo => textosActuales.loginEtiquetaCodigo;
  static String get accionVerificar => textosActuales.loginVerificar;
  static String get reenviarCodigo => textosActuales.loginReenviarCodigo;
  static String get volver => textosActuales.comunVolver;
  static String get validacionCodigo => textosActuales.loginValidacionCodigo;
  static String get codigoReenviado => textosActuales.loginCodigoReenviado;
}
