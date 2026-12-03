// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get idiomaAutomatico => 'Automático (idioma del dispositivo)';

  @override
  String get idiomaNoGuardado => 'No se pudo guardar el idioma.';

  @override
  String get temaCambiarAClaro => 'Cambiar a modo claro';

  @override
  String get temaCambiarAOscuro => 'Cambiar a modo oscuro';

  @override
  String get temaModoOscuro => 'Modo oscuro';

  @override
  String get temaModoClaro => 'Modo claro';

  @override
  String get temaNoGuardado => 'No se pudo guardar el modo de color.';

  @override
  String get temaNoCargado => 'No se pudo cargar la preferencia de color.';

  @override
  String get preferenciasTitulo => 'Preferencias';

  @override
  String get preferenciasDescripcion =>
      'Elige qué avisos recibes, cómo se ve la aplicación y en qué idioma se muestra.';

  @override
  String get preferenciasNotificaciones => 'Notificaciones';

  @override
  String get preferenciasCargando => 'Cargando preferencias';

  @override
  String get preferenciasApariencia => 'Apariencia';

  @override
  String get preferenciasModoOscuroAyuda =>
      'Muestra la aplicación con colores oscuros, más cómodos con poca luz.';

  @override
  String get preferenciasIdioma => 'Idioma';

  @override
  String get preferenciasIdiomaApp => 'Idioma de la aplicación';

  @override
  String get preferenciasIdiomaAyuda =>
      'Textos de menús, pantallas y avisos. En automático se usa el idioma del dispositivo.';

  @override
  String get comunCorreoElectronico => 'Correo electrónico';

  @override
  String get comunContrasena => 'Contraseña';

  @override
  String get comunMostrarContrasena => 'Mostrar contraseña';

  @override
  String get comunOcultarContrasena => 'Ocultar contraseña';

  @override
  String get comunVerificacionDosPasos => 'Verificación en dos pasos';

  @override
  String get comunVolver => 'Volver';

  @override
  String get comunNombre => 'Nombre';

  @override
  String get comunEnviar => 'Enviar';

  @override
  String get loginTitulo => 'Te damos la bienvenida';

  @override
  String get loginAccion => 'Iniciar sesión';

  @override
  String get loginSubtitulo => 'Ingresa tus datos para iniciar sesión';

  @override
  String get loginPlaceholderCorreo => 'tunombre@dominio.com';

  @override
  String get loginOlvidePassword => '¿Olvidaste tu contraseña?';

  @override
  String get loginIngresar => 'Ingresar';

  @override
  String get loginPieRegistro => '¿Todavía no tienes cuenta?';

  @override
  String get loginAccionRegistro => 'Regístrate';

  @override
  String get loginValidacionCorreo => 'Ingresa un correo válido.';

  @override
  String get loginValidacionClave => 'Ingresa una contraseña.';

  @override
  String get loginBannerValidacion =>
      'Ingresa tu correo y contraseña para continuar.';

  @override
  String get loginErrorServidor =>
      'No es posible iniciar sesión en este momento.';

  @override
  String get loginPerfilNoPermitido =>
      'El uso de la aplicación móvil es exclusivo de los pacientes. Para ingresar con este usuario, usa la versión web.';

  @override
  String loginExplicacionCodigo(String correo) {
    return 'Enviamos un código de 6 dígitos a $correo. Vence en 10 minutos.';
  }

  @override
  String get loginEtiquetaCodigo => 'Código';

  @override
  String get loginVerificar => 'Verificar';

  @override
  String get loginReenviarCodigo => 'Reenviar código';

  @override
  String get loginValidacionCodigo =>
      'Ingresa el código de 6 dígitos que te enviamos por correo.';

  @override
  String get loginCodigoReenviado => 'Te enviamos un código nuevo.';

  @override
  String get contactoTitulo => '¡Ponte en contacto con nosotros!';

  @override
  String get contactoSubtitulo =>
      'Déjanos tu consulta y te responderemos a la brevedad.';

  @override
  String get contactoRotuloDireccion => 'DIRECCIÓN';

  @override
  String get contactoRotuloTelefonos => 'TELÉFONOS';

  @override
  String get contactoRotuloCorreo => 'CORREO';

  @override
  String get contactoCampoMensaje => 'Comentario o mensaje';

  @override
  String get contactoAyudaNombre => 'Tu nombre y apellido';

  @override
  String get contactoAyudaCorreo => 'nombre@ejemplo.com';

  @override
  String get contactoAyudaMensaje => 'Cuéntanos en qué podemos ayudarte';

  @override
  String get contactoErrorNombre => 'Ingresa tu nombre';

  @override
  String get contactoErrorCorreoVacio => 'Ingresa tu correo electrónico';

  @override
  String get contactoErrorCorreoInvalido =>
      'Ingresa un correo electrónico válido';

  @override
  String get contactoErrorMensaje => 'Escribe tu comentario o mensaje';

  @override
  String get contactoEnvioExitoso =>
      '¡Gracias! Recibimos tu mensaje y te enviamos una confirmación a tu correo.';

  @override
  String get contactoEnvioFallido =>
      'No pudimos enviar tu mensaje. Inténtalo de nuevo.';

  @override
  String get inicioTitulo => 'Gestión médica inteligente y conectada';

  @override
  String get inicioDescripcion =>
      'Centralizamos la atención al paciente y los flujos de trabajo clínicos para clínicas y hospitales modernos. Súmate a la plataforma líder.';

  @override
  String get inicioAntetituloNovedades => 'Novedades publicadas';

  @override
  String get inicioTituloNovedades => 'Últimas novedades';

  @override
  String get inicioHistoriasClinicas => 'Historias clínicas';

  @override
  String get inicioReservarConsultas => 'Reservar consultas';

  @override
  String get inicioTelemedicina => 'Telemedicina';

  @override
  String get comunCerrar => 'Cerrar';

  @override
  String get comunCancelar => 'Cancelar';

  @override
  String get comunIrAlInicio => 'Ir al inicio';

  @override
  String get comunLogoMediSync => 'Logo de MediSync';

  @override
  String get comunCompletaTodosLosCampos => 'Completa todos los campos.';

  @override
  String get loginPrimeraVez => '¿Primera vez?';

  @override
  String get loginCrearCuenta => 'Crear cuenta';

  @override
  String get loginAccesoRapido => 'Acceso rápido de prueba:';

  @override
  String get claveNuevaEtiqueta => 'Nueva contraseña';

  @override
  String get claveNuevaPlaceholder => 'Ingresa la nueva contraseña';

  @override
  String get claveNuevaConfirmarEtiqueta => 'Confirmar nueva contraseña';

  @override
  String get claveNuevaConfirmarPlaceholder => 'Repite la nueva contraseña';

  @override
  String claveAyudaMinimo(int largo) {
    return 'Mínimo $largo caracteres.';
  }

  @override
  String claveNuevaMuyCorta(int largo) {
    return 'La nueva contraseña debe tener al menos $largo caracteres.';
  }

  @override
  String claveMuyCorta(int largo) {
    return 'La contraseña debe tener al menos $largo caracteres.';
  }

  @override
  String get claveNuevaNoCoincide =>
      'La confirmación no coincide con la nueva contraseña.';

  @override
  String get claveNoCoincide =>
      'La confirmación no coincide con la contraseña.';

  @override
  String get recuperarTitulo => 'Recuperar contraseña';

  @override
  String get recuperarSubtitulo =>
      'Ingresa el correo de tu cuenta y te enviaremos un enlace para definir una nueva contraseña.';

  @override
  String get recuperarEnlaceEnviado =>
      'Si el correo corresponde a una cuenta registrada, te enviamos un enlace para restablecer la contraseña. Revisa tu bandeja de entrada y la carpeta de correo no deseado.';

  @override
  String get recuperarVolverALogin => 'Volver a iniciar sesión';

  @override
  String get recuperarEnviarEnlace => 'Enviar enlace';

  @override
  String get recuperarErrorCorreo => 'Ingresa un correo electrónico válido.';

  @override
  String get restablecerTitulo => 'Restablecer contraseña';

  @override
  String get restablecerSubtitulo =>
      'Define la nueva contraseña de tu cuenta. Por seguridad, se cerrarán todas las sesiones abiertas.';

  @override
  String get restablecerExito =>
      'Tu contraseña se restableció correctamente. Ya puedes iniciar sesión con la nueva contraseña.';

  @override
  String get restablecerEnlaceInvalido =>
      'El enlace de recuperación es inválido. Solicita uno nuevo desde «¿Olvidaste tu contraseña?».';

  @override
  String get activarTitulo => 'Activar cuenta';

  @override
  String get activarSubtitulo =>
      'Te dieron de alta en MediSync. Define la contraseña con la que vas a iniciar sesión.';

  @override
  String get activarExito =>
      'Tu cuenta quedó activada. Ya puedes iniciar sesión con tu correo y la contraseña que definiste.';

  @override
  String get activarEnlaceInvalido =>
      'El enlace de activación es inválido. Pídele al administrador que te envíe uno nuevo.';

  @override
  String get activarPlaceholderClave => 'Ingresa tu contraseña';

  @override
  String get activarConfirmarEtiqueta => 'Confirmar contraseña';

  @override
  String get activarConfirmarPlaceholder => 'Repite la contraseña';

  @override
  String get comunGuardar => 'Guardar';

  @override
  String get comunGuardarCambios => 'Guardar cambios';

  @override
  String get comunReintentar => 'Reintentar';

  @override
  String get comunEliminar => 'Eliminar';

  @override
  String get comunOpcional => 'Opcional';

  @override
  String get comunSinEspecificar => 'Sin especificar';

  @override
  String get comunApellido => 'Apellido';

  @override
  String get comunTelefono => 'Teléfono';

  @override
  String get comunGenero => 'Género';

  @override
  String get comunDomicilio => 'Domicilio';

  @override
  String get comunSeleccionaOpcion => 'Selecciona una opción';

  @override
  String get comunIngresaTuContrasena => 'Ingresa tu contraseña.';

  @override
  String get comunTuContrasenaActual => 'Tu contraseña actual';

  @override
  String get comunSesionNoIniciada =>
      'No hay una sesión iniciada. Vuelve a iniciar sesión.';

  @override
  String get rolPaciente => 'Paciente';

  @override
  String get rolMedico => 'Médico';

  @override
  String get rolFuncionario => 'Funcionario';

  @override
  String get rolAdministrador => 'Administrador';

  @override
  String get claveCambiar => 'Cambiar contraseña';

  @override
  String get claveActualEtiqueta => 'Contraseña actual';

  @override
  String get claveActualPlaceholder => 'Ingresa tu contraseña actual';

  @override
  String claveAyudaMinimoDistinta(int largo) {
    return 'Mínimo $largo caracteres, distinta de la actual.';
  }

  @override
  String get claveNuevaIgualActual =>
      'La nueva contraseña debe ser distinta de la actual.';

  @override
  String get claveActualizada => 'La contraseña se actualizó correctamente.';

  @override
  String get dosPasosEtiqueta => 'Código por correo';

  @override
  String get dosPasosAyuda =>
      'Al iniciar sesión te pediremos un código que enviamos a tu correo.';

  @override
  String get dosPasosActivarTitulo => 'Activar verificación en dos pasos';

  @override
  String get dosPasosDesactivarTitulo => 'Desactivar verificación en dos pasos';

  @override
  String get dosPasosActivarExplicacion =>
      'Confirma tu contraseña. Te enviaremos un código a tu correo para comprobar que te llega.';

  @override
  String get dosPasosDesactivarExplicacion =>
      'Confirma tu contraseña. Al iniciar sesión ya no te pediremos el código.';

  @override
  String get dosPasosActivar => 'Activar';

  @override
  String get dosPasosDesactivar => 'Desactivar';

  @override
  String get dosPasosEnviarCodigo => 'Enviar código';

  @override
  String get dosPasosActivada =>
      'Verificación en dos pasos activada. La próxima vez que inicies sesión te pediremos un código.';

  @override
  String get dosPasosDesactivada => 'Verificación en dos pasos desactivada.';

  @override
  String get fotoSubida => 'La foto de perfil se actualizó.';

  @override
  String get fotoEliminada => 'La foto de perfil se eliminó.';

  @override
  String fotoNoSeLeyo(String archivo) {
    return 'No se pudo leer «$archivo».';
  }

  @override
  String get fotoSelectorFallo => 'No se pudo abrir el selector de imágenes.';

  @override
  String fotoSelectorFalloDetalle(String detalle) {
    return 'No se pudo abrir el selector de imágenes: $detalle.';
  }

  @override
  String get fotoEliminarPregunta => '¿Eliminar la foto de perfil?';

  @override
  String get fotoEliminarExplicacion =>
      'En su lugar se mostrarán tus iniciales.';

  @override
  String get fotoSubiendo => 'Subiendo…';

  @override
  String get fotoCambiar => 'Cambiar foto';

  @override
  String get fotoSubir => 'Subir foto';

  @override
  String get fotoEliminando => 'Eliminando…';

  @override
  String get fotoDePerfil => 'Foto de perfil';

  @override
  String get fotoSinFoto => 'Sin foto de perfil';

  @override
  String get fotoProcesando => 'Procesando foto';

  @override
  String get perfilTitulo => 'Mi perfil';

  @override
  String get perfilDescripcion => 'Consulta y actualiza tus datos personales.';

  @override
  String get perfilCargando => 'Cargando perfil';

  @override
  String get perfilErrorCarga => 'No se pudo cargar el perfil.';

  @override
  String get perfilDatosCuenta => 'Datos de la cuenta';

  @override
  String get perfilDatosCuentaAyuda =>
      'Estos datos los gestiona la institución y no se pueden editar.';

  @override
  String get perfilTipoUsuario => 'Tipo de usuario';

  @override
  String get perfilDatosContacto => 'Datos de contacto';

  @override
  String get perfilModificar => 'Modificar información';

  @override
  String get perfilTelefonoEjemplo => 'Ej. 099 123 456';

  @override
  String get perfilDomicilioEjemplo => 'Calle, número, apartamento, ciudad';

  @override
  String get perfilGuardado =>
      'Los datos del perfil se guardaron correctamente.';

  @override
  String perfilTelefonoLargo(int largo) {
    return 'El teléfono no puede superar los $largo caracteres.';
  }

  @override
  String perfilDomicilioLargo(int largo) {
    return 'El domicilio no puede superar los $largo caracteres.';
  }

  @override
  String get correoAvisosTitulo =>
      'Recibir notificaciones por correo electrónico';

  @override
  String get correoAvisosAyuda =>
      'Avisos de consultas disponibles, pases y recordatorios. Los correos de acceso y recuperación de cuenta seguirán llegando.';

  @override
  String get generoMasculino => 'Masculino';

  @override
  String get generoFemenino => 'Femenino';

  @override
  String get generoOtro => 'Otro';

  @override
  String get comunProximamente => 'Próximamente';

  @override
  String get comunSesionNoActiva => 'No hay una sesión activa.';

  @override
  String get novedadesTitulo => 'Novedades';

  @override
  String get novedadesSubtitulo => 'Noticias de la institución.';

  @override
  String get novedadesVacio => 'No hay novedades institucionales disponibles.';

  @override
  String get novedadesLeerMas => 'Leer más';

  @override
  String get novedadesMesesCortos =>
      'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic';

  @override
  String novedadesFechaCorta(int dia, String mes, int anio) {
    return '$dia $mes $anio';
  }

  @override
  String get novedadesSoloFuncionarioPublica =>
      'Solo un funcionario puede publicar anuncios.';

  @override
  String get novedadesSinSesionPublicar =>
      'No hay una sesión activa para publicar.';

  @override
  String get novedadesSoloFuncionarioEdita =>
      'Solo un funcionario puede editar o eliminar anuncios.';

  @override
  String get carruselImagenFallo =>
      'No se pudo cargar una imagen de esta novedad.';

  @override
  String carruselArchivoDe(int actual, int total) {
    return 'Archivo $actual de $total';
  }

  @override
  String get carruselAnterior => 'Imagen anterior';

  @override
  String get carruselSiguiente => 'Imagen siguiente';

  @override
  String get carruselVideoFallo => 'No se pudo reproducir el video.';

  @override
  String get carruselPausar => 'Pausar video';

  @override
  String get carruselReproducir => 'Reproducir video';

  @override
  String get carruselActivarSonido => 'Activar sonido';

  @override
  String get carruselSilenciar => 'Silenciar';

  @override
  String carruselIrAArchivo(int numero) {
    return 'Ir al archivo $numero';
  }

  @override
  String get cuentaSeguridad => 'Seguridad';

  @override
  String get cuentaSeguridadDescripcion =>
      'Administra tu contraseña y la verificación en dos pasos.';

  @override
  String get cuentaContrasenaAyuda =>
      'Usa una contraseña que no uses en otros sitios y no la compartas con nadie. Al cambiarla se cierran las demás sesiones abiertas de tu cuenta.';

  @override
  String get cuentaAvisosGuardado =>
      'Tu preferencia de avisos por correo se guardó.';

  @override
  String get publicaInicio => 'Inicio';

  @override
  String get publicaContacto => 'Contacto';

  @override
  String get publicaAbrirNavegacion => 'Abrir navegación';

  @override
  String get comunAceptar => 'Aceptar';

  @override
  String get comunBorrar => 'Borrar';

  @override
  String get comunCargando => 'Cargando';

  @override
  String get comunCerrarSesion => 'Cerrar sesión';

  @override
  String get comunAcceder => 'Acceder';

  @override
  String get comunVolverArriba => 'Volver arriba';

  @override
  String get comunPendienteImplementacion =>
      'Esta funcionalidad está pendiente de implementación.';

  @override
  String get cuentaVerMiPerfil => 'Ver mi perfil';

  @override
  String get cuentaAbrirMenu => 'Abrir menú de la cuenta';

  @override
  String get cuentaConfirmarCierre => '¿Quieres cerrar la sesión?';

  @override
  String avatarFotoDe(String nombre) {
    return 'Foto de perfil de $nombre';
  }

  @override
  String get servidorConectando =>
      'Conectando con el servidor… La primera conexión puede tardar hasta 2 minutos.';

  @override
  String get horaSeleccionar => 'Seleccionar hora';

  @override
  String get notificacionesVacio => 'No tienes notificaciones.';

  @override
  String get notificacionesError => 'No se pudieron cargar las notificaciones.';

  @override
  String get notificacionesErrorBorrar =>
      'No se pudo borrar. Inténtalo de nuevo.';

  @override
  String get notificacionesBorrarTodas => 'Borrar todas';

  @override
  String get notificacionesConfirmarBorrarTodas => '¿Borrar todas?';

  @override
  String get notificacionesBorrarUna => 'Borrar notificación';

  @override
  String notificacionesSinLeer(String titulo, int cantidad) {
    return '$titulo, $cantidad sin leer';
  }

  @override
  String get rutaNoEncontrada => 'Página no encontrada';

  @override
  String get rutaVolverInicioPublico => 'Volver al inicio público';

  @override
  String cierreSesionAvisoServidor(String detalle) {
    return 'Se cerró la sesión en este dispositivo, pero el servidor informó: $detalle';
  }
}
