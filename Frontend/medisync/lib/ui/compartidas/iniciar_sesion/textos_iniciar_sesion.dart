/// Textos del CU 1.1 — LITERALES del mock-up `Iniciar_Sesion/index.html`.
/// Los mensajes de error del backend (`detail`) se muestran tal cual en el
/// banner; estos constantes son para textos de página, validación local y
/// fallos sin detalle (transporte / 5xx sin JSON).
abstract final class TextosIniciarSesion {
  static const titulo = 'Bienvenido';
  static const tituloVentana = 'Iniciar sesión';
  static const subtitulo = 'Ingresa tus datos para iniciar sesión';
  static const etiquetaCorreo = 'Email';
  static const placeholderCorreo = 'tunombre@dominio.com';
  static const etiquetaClave = 'Contraseña';
  static const olvidePassword = '¿Olvidaste tu contraseña?';
  static const accionLogin = 'Iniciar Sesión';

  // Tarjeta embebida en la pantalla pública (hero).
  static const tituloTarjeta = 'Iniciar Sesión';
  static const etiquetaCorreoTarjeta = 'Correo electrónico';
  static const accionIngresar = 'Ingresar';
  static const mostrarClave = 'Mostrar contraseña';
  static const ocultarClave = 'Ocultar contraseña';
  static const pieRegistro = '¿Todavía no tienes cuenta?';
  static const accionRegistro = 'Registrate';
  static const validacionCorreo = 'Ingresá un correo válido.';
  static const validacionClave = 'Ingresá una contraseña.';
  static const bannerValidacion =
      'Ingresa tu correo y contraseña para continuar.';
  static const errorServidor = 'No es posible iniciar sesión en este momento.';

  /// Login con un perfil que la pantalla no admite (hoy: el login móvil,
  /// exclusivo de pacientes).
  static const bannerPerfilNoPermitido =
      'El uso de la aplicación móvil es exclusivo de los pacientes. '
      'Para ingresar con este usuario, usá la versión web.';
}
