/// Textos del CU 1.1 — LITERALES del mock-up `Iniciar_Sesion/index.html`.
/// Los mensajes de error del backend (`detail`) se muestran tal cual en el
/// banner; estos constantes son para textos de página, validación local y
/// fallos sin detalle (transporte / 5xx sin JSON).
abstract final class TextosIniciarSesion {
  static const titulo = 'Te damos la bienvenida';
  static const tituloVentana = 'Iniciar sesión';
  static const subtitulo = 'Ingresa tus datos para iniciar sesión';
  static const etiquetaCorreo = 'Correo electrónico';
  static const placeholderCorreo = 'tunombre@dominio.com';
  static const etiquetaClave = 'Contraseña';
  static const olvidePassword = '¿Olvidaste tu contraseña?';
  static const accionLogin = 'Iniciar sesión';

  // Tarjeta embebida en la pantalla pública (hero).
  static const tituloTarjeta = 'Iniciar sesión';
  static const etiquetaCorreoTarjeta = 'Correo electrónico';
  static const accionIngresar = 'Ingresar';
  static const mostrarClave = 'Mostrar contraseña';
  static const ocultarClave = 'Ocultar contraseña';
  static const pieRegistro = '¿Todavía no tienes cuenta?';
  static const accionRegistro = 'Regístrate';
  static const validacionCorreo = 'Ingresa un correo válido.';
  static const validacionClave = 'Ingresa una contraseña.';
  static const bannerValidacion =
      'Ingresa tu correo y contraseña para continuar.';
  static const errorServidor = 'No es posible iniciar sesión en este momento.';

  /// Login con un perfil que la pantalla no admite (hoy: el login móvil,
  /// exclusivo de pacientes).
  static const bannerPerfilNoPermitido =
      'El uso de la aplicación móvil es exclusivo de los pacientes. '
      'Para ingresar con este usuario, usa la versión web.';

  // Verificación en dos pasos (paso del código).
  static const tituloCodigo = 'Verificación en dos pasos';
  static String explicacionCodigo(String correo) =>
      'Enviamos un código de 6 dígitos a $correo. Vence en 10 minutos.';
  static const etiquetaCodigo = 'Código';
  static const accionVerificar = 'Verificar';
  static const reenviarCodigo = 'Reenviar código';
  static const volver = 'Volver';
  static const validacionCodigo =
      'Ingresa el código de 6 dígitos que te enviamos por correo.';
  static const codigoReenviado = 'Te enviamos un código nuevo.';
}
