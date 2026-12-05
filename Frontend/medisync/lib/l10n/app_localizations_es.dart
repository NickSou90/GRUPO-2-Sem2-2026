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
  String get servidorCargando => 'Cargando… Puede tardar unos segundos.';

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

  @override
  String get fechaDias =>
      'Lunes,Martes,Miércoles,Jueves,Viernes,Sábado,Domingo';

  @override
  String get fechaMeses =>
      'enero,febrero,marzo,abril,mayo,junio,julio,agosto,septiembre,octubre,noviembre,diciembre';

  @override
  String fechaDiaMes(int dia, String mes) {
    return '$dia de $mes';
  }

  @override
  String fechaLarga(int dia, String mes, int anio) {
    return '$dia de $mes de $anio';
  }

  @override
  String fechaConDia(String dia, String fecha) {
    return '$dia $fecha';
  }

  @override
  String pacHorarios(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad horarios',
      one: '1 horario',
    );
    return '$_temp0';
  }

  @override
  String pacHorariosLibres(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad horarios libres',
      one: '1 horario libre',
    );
    return '$_temp0';
  }

  @override
  String pacReservasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad reservas',
      one: '1 reserva',
    );
    return '$_temp0';
  }

  @override
  String pacFechaYHora(String fecha, String hora) {
    return '$fecha, $hora';
  }

  @override
  String pacPaseVence(int dias) {
    String _temp0 = intl.Intl.pluralLogic(
      dias,
      locale: localeName,
      other: 'vence en $dias días',
      one: 'vence mañana',
      zero: 'vence hoy',
    );
    return '$_temp0';
  }

  @override
  String pacPasePorVencer(String especialidad, String cuando, String fecha) {
    return 'Tu pase de $especialidad $cuando ($fecha). Si lo necesitas, pide a tu médico que lo renueve.';
  }

  @override
  String pacDiaSinPase(int dia) {
    return '$dia, no hay pase válido para este turno';
  }

  @override
  String pacDiaSinCupos(int dia) {
    return '$dia, sin cupos disponibles';
  }

  @override
  String pacDiaSinTurno(int dia) {
    return '$dia, sin turno';
  }

  @override
  String pacDiaHorarios(int dia, String horarios) {
    return '$dia, $horarios';
  }

  @override
  String get pacVerMisPases => 'Ver mis pases';

  @override
  String get pacPaseNoRequerido => 'Esta especialidad no requiere pase.';

  @override
  String get pacPaseRequerido =>
      'Esta especialidad requiere un pase vigente otorgado por tu médico.';

  @override
  String get pacPaseSinPase =>
      'Esta especialidad requiere un pase vigente y no tienes uno. Pídeselo a tu médico para poder reservar.';

  @override
  String get pacPaseEnUso =>
      'Esta especialidad requiere pase y el tuyo ya lo usa otra reserva activa. Si cancelas esa reserva, el pase vuelve a quedar disponible.';

  @override
  String pacPaseVigenteHasta(String fecha) {
    return 'Esta especialidad requiere pase. Tienes uno vigente hasta el $fecha.';
  }

  @override
  String pacPaseVenceAntes(String fecha) {
    return 'Esta especialidad requiere pase y el tuyo vence el $fecha, antes del día elegido. Elige un día hasta esa fecha.';
  }

  @override
  String get pacRequierePase => 'requiere pase';

  @override
  String get pacTienesPase => 'tienes pase';

  @override
  String get pacCancelarReserva => 'Cancelar reserva';

  @override
  String get pacConfirmarCancelacion => 'Confirmar cancelación';

  @override
  String get pacNoSePuedeCancelar => 'No se puede cancelar';

  @override
  String get comunEntendido => 'Entendido';

  @override
  String get pacInicioDescripcion =>
      'Tu espacio de atención y novedades institucionales.';

  @override
  String get pacReservarOrden => 'Reservar orden';

  @override
  String get pacReservarOrdenDescripcion =>
      'Elige especialidad, médico y horario para tu consulta.';

  @override
  String get pacHistoriaClinica => 'Historia clínica';

  @override
  String get pacHistoriaClinicaDescripcion =>
      'Consulta la información de tus consultas realizadas.';

  @override
  String get pacReservas => 'Reservas';

  @override
  String get pacReservasDescripcion =>
      'Revisa tus reservas próximas y pasadas, o cancela una.';

  @override
  String get pacMisPases => 'Mis pases';

  @override
  String get pacMisPasesDescripcion =>
      'Mira tus pases a especialidades y cuándo vencen.';

  @override
  String get pacNovedadesDescripcion => 'Avisos y novedades de la institución.';

  @override
  String get pacPerfilDescripcion =>
      'Consulta y actualiza tus datos personales.';

  @override
  String get pacPreferenciasDescripcion => 'Avisos, apariencia e idioma.';

  @override
  String get pacSeguridadDescripcion =>
      'Contraseña y verificación en dos pasos.';

  @override
  String get pacTituloPestana => 'Paciente - MediSync';

  @override
  String get pacAbrirNavegacion => 'Abrir navegación';

  @override
  String get pacOrdenCreadas => 'Creadas recientemente';

  @override
  String get pacOrdenPorFecha => 'Por fecha';

  @override
  String get pacOrdenAscendente => 'Orden ascendente';

  @override
  String get pacOrdenDescendente => 'Orden descendente';

  @override
  String get pacSinDatosReserva => 'No hay datos de la reserva para mostrar.';

  @override
  String get pacReservaConfirmada => '¡Reserva confirmada!';

  @override
  String get pacReservaConfirmadaDetalle =>
      'Tu consulta médica fue agendada correctamente.';

  @override
  String get pacDatosPaciente => 'Datos del paciente';

  @override
  String get comunNombreCompleto => 'Nombre completo';

  @override
  String get comunCedula => 'Cédula de identidad';

  @override
  String get pacCorreoContacto => 'Correo de contacto';

  @override
  String get pacDetallesReserva => 'Detalles de la reserva';

  @override
  String get comunEspecialidad => 'Especialidad';

  @override
  String get pacDiaYHora => 'Día y hora';

  @override
  String get comunEstado => 'Estado';

  @override
  String get comunConsultorio => 'Consultorio';

  @override
  String get pacNumeroAtencion => 'Número de atención';

  @override
  String get pacGuardaIdentificador =>
      'Guarda este identificador y preséntalo en ventanilla al menos 15 minutos antes de la consulta.';

  @override
  String get pacNuevaReserva => 'Nueva reserva';

  @override
  String pacCodigo(Object id) {
    return 'Código: $id';
  }

  @override
  String get pacInicioTitulo => 'Inicio de paciente';

  @override
  String get pacInicioSubtitulo =>
      'Tu espacio de atención y novedades institucionales';

  @override
  String get pacProximaConsulta => 'Próxima consulta';

  @override
  String get pacBuscandoProximaConsulta => 'Buscando tu próxima consulta…';

  @override
  String get pacSinProximasConsultas =>
      'No hay próximas consultas disponibles.';

  @override
  String pacMedicoDato(String medico) {
    return 'Médico: $medico';
  }

  @override
  String pacEspecialidadDato(String especialidad) {
    return 'Especialidad: $especialidad';
  }

  @override
  String pacFechaDato(String fecha) {
    return 'Fecha: $fecha';
  }

  @override
  String pacConsultorioDato(String consultorio) {
    return 'Consultorio: $consultorio';
  }

  @override
  String get pacVerTodasReservas => 'Ver todas mis reservas';

  @override
  String get pacPasesVigentes => 'Pases vigentes';

  @override
  String get pacReservasProximas => 'Reservas próximas';

  @override
  String get pacOrdenesEmitidas => 'Órdenes emitidas';

  @override
  String get pacConsultasRealizadas => 'Consultas realizadas';

  @override
  String get pacNovedadesTitulo => 'Novedades institucionales';

  @override
  String get pacNovedadesSubtitulo =>
      'Avisos, campañas y noticias de la institución.';

  @override
  String get pacMisPasesExplicacion =>
      'Los pases los otorga tu médico. Con un pase vigente puedes reservar en las especialidades que lo requieren, hasta su fecha de vencimiento.';

  @override
  String get pacSinPases => 'Todavía no tienes pases asignados.';

  @override
  String get pacCargandoPases => 'Cargando pases';

  @override
  String pacPaseVencio(String fecha) {
    return 'Venció el $fecha';
  }

  @override
  String get pacPaseUsado => 'Se usó en una orden emitida';

  @override
  String pacPaseEnUsoVence(String fecha) {
    return 'Lo usa una reserva activa · vence el $fecha';
  }

  @override
  String pacPaseVenceEl(String fecha) {
    return 'Vence el $fecha';
  }

  @override
  String pacOtorgadoPor(String medico) {
    return 'Otorgado por $medico';
  }

  @override
  String get pacErrorCargarPases => 'No se pudieron cargar tus pases.';

  @override
  String get pacRegistrarse => 'Registrarse';

  @override
  String get pacCuentaCreada => 'Cuenta creada';

  @override
  String get pacCuentaCreadaDetalle =>
      'Te registraste con éxito. Para acceder a tu cuenta, inicia sesión con tu correo y contraseña.';

  @override
  String get comunListo => 'Listo';

  @override
  String get pacRegistroIntro => 'Completa el formulario para crear tu cuenta.';

  @override
  String get pacCedulaAyuda => 'Ingresa 7 u 8 dígitos, sin puntos ni guiones.';

  @override
  String get pacCedulaInvalida => 'Ingresa una cédula de 7 u 8 dígitos.';

  @override
  String get pacCorreoInvalido => 'Ingresa un correo válido.';

  @override
  String get pacClaveMinimo8 => 'Ingresa al menos 8 caracteres.';

  @override
  String get pacConfirmarContrasena => 'Confirmar contraseña';

  @override
  String get pacConfirmaContrasena => 'Confirma tu contraseña.';

  @override
  String get pacContrasenasNoCoinciden => 'Las contraseñas no coinciden.';

  @override
  String get pacCreandoCuenta => 'Creando cuenta…';

  @override
  String get pacCrearCuenta => 'Crear cuenta';

  @override
  String get pacRegistroSinConfirmar =>
      'No pudimos confirmar el registro. Verifica tu conexión. Si el problema continúa, contacta a atención al usuario.';

  @override
  String get pacRegistroFallo =>
      'No pudimos completar el registro. Contacta a atención al usuario.';

  @override
  String get pacSinPaseValido => 'No hay pase válido para este turno';

  @override
  String get pacMesAnterior => 'Mes anterior';

  @override
  String get pacMesSiguiente => 'Mes siguiente';

  @override
  String get pacConCupos => 'Con cupos disponibles';

  @override
  String get pacSinCupos => 'Sin cupos disponibles';

  @override
  String get pacSinTurno => 'Sin turno';

  @override
  String get pacSeleccionarEspecialidad => 'Seleccionar especialidad';

  @override
  String pacConsultorioNumero(Object id) {
    return 'Consultorio $id';
  }

  @override
  String get pacSinDisponibilidad =>
      'Sin disponibilidad en las próximas cuatro semanas';

  @override
  String pacProximoDisponible(String proximoTexto) {
    return 'Próximo disponible: $proximoTexto';
  }

  @override
  String get pacSeleccionaConsulta => 'Selecciona tu consulta médica';

  @override
  String get pacHorariosDisponibles => 'Horarios disponibles';

  @override
  String get pacFechaHorarioElegidos => 'Fecha y horario elegidos';

  @override
  String get pacConfirmarReserva => 'Confirmar reserva';

  @override
  String get pacSinTurnosHabilitados =>
      'No hay turnos habilitados para reservar en este momento.';

  @override
  String get pacEligeDiaVerde => 'Elige un día en verde para ver sus horarios.';

  @override
  String get pacConsultorioSinDefinir => 'Consultorio sin definir';

  @override
  String get pacSeleccionaParaConfirmar =>
      'Selecciona especialidad, médico y horario para confirmar la reserva.';

  @override
  String get pacSinHorariosMedico =>
      'No hay horarios disponibles para este médico en las próximas cuatro semanas.';

  @override
  String pacMedicoNumero(Object id) {
    return 'Médico #$id';
  }

  @override
  String get pacEspecialidadDesconocida => 'Especialidad #?';

  @override
  String pacEspecialidadNumero(Object id) {
    return 'Especialidad #$id';
  }

  @override
  String get pacLimpiarFiltros => 'Limpiar filtros';

  @override
  String get comunTodas => 'Todas';

  @override
  String get comunDesde => 'Desde';

  @override
  String get comunHasta => 'Hasta';

  @override
  String get pacEtiquetaMedico => 'MÉDICO';

  @override
  String get pacEtiquetaEspecialidad => 'ESPECIALIDAD';

  @override
  String get pacEtiquetaConsultorio => 'CONSULTORIO';

  @override
  String get pacEtiquetaCodigo => 'CÓDIGO';

  @override
  String get pacEtiquetaNumeroTurno => 'NÚMERO EN TURNO';

  @override
  String get pacProximas => 'Próximas';

  @override
  String get pacPasadas => 'Pasadas';

  @override
  String get pacReservasPasadas => 'Reservas pasadas';

  @override
  String get pacSinReservasProximas => 'Todavía no tienes reservas próximas.';

  @override
  String get pacSinReservasProximasDetalle =>
      'Cuando agendes una consulta, la verás aquí.';

  @override
  String get pacSinReservasRango => 'No hay reservas en el rango seleccionado.';

  @override
  String get pacSinReservasRangoDetalle =>
      'Intenta ampliar el rango de fechas o cambiar los filtros.';

  @override
  String get pacSinReservasPasadas => 'No hay reservas pasadas todavía.';

  @override
  String get pacSinReservasPasadasDetalle =>
      'Cuando tus consultas se realicen, aparecerán aquí.';

  @override
  String get pacBuscandoReservas => 'Buscando tus reservas…';

  @override
  String get pacReservasSubtitulo =>
      'Todo el historial de tus consultas ordenadas por fecha, con filtros de especialidad y orden.';

  @override
  String get pacReservaCancelada => 'La reserva fue cancelada.';

  @override
  String get fechaDiasEnFrase =>
      'lunes,martes,miércoles,jueves,viernes,sábado,domingo';

  @override
  String pacFechaHoraTarjeta(String dia, String fecha, String hora) {
    return '$dia $fecha, $hora h';
  }

  @override
  String get pacSufijoHorario => 'horario';

  @override
  String get pacSufijoHorarios => 'horarios';

  @override
  String get pacSufijoHorariosLibres => 'horarios libres';

  @override
  String get pacProximoDisponibleEtiqueta => 'Próximo disponible:';

  @override
  String pacConsultasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad consultas',
      one: '1 consulta',
    );
    return '$_temp0';
  }

  @override
  String pacLugarReserva(String consultorio, String codigo, Object numero) {
    return '$consultorio · Orden $codigo · Número $numero';
  }

  @override
  String pacSaludo(String nombre) {
    return 'Hola, $nombre';
  }

  @override
  String get pacTabHistoria => 'Historia';

  @override
  String get pacCrearNuevaReserva => 'Crear nueva reserva';

  @override
  String get pacPortal => 'Portal del paciente';

  @override
  String get pacMisReservas => 'Mis reservas';

  @override
  String get pacMisReservasDescripcion =>
      'Gestiona tus consultas agendadas y realizadas.';

  @override
  String get pacPasesDescripcionCorta =>
      'Pases a especialidades y cuándo vencen.';

  @override
  String get pacConsultaAgendada => 'Consulta agendada';

  @override
  String get pacConsultorioDesconocido => 'Consultorio ?';

  @override
  String get pacNuevaConsultaRegistrada => 'Nueva consulta registrada';

  @override
  String get pacSinConsultasRegistradas =>
      'Todavía no hay consultas registradas.';

  @override
  String get pacSinConsultasRegistradasDetalle =>
      'Cuando un médico registre los datos de tu consulta, podrás verlos aquí.';

  @override
  String get pacMotivoConsulta => 'Motivo de la consulta';

  @override
  String get pacDiagnostico => 'Diagnóstico';

  @override
  String get pacTratamientoIndicado => 'Tratamiento indicado';

  @override
  String get pacInstruccionesSeguimiento => 'Instrucciones de seguimiento';

  @override
  String get pacOtrosDatos => 'Otros datos u observaciones';

  @override
  String get pacRealizada => 'Realizada';

  @override
  String get pacFechaYHoraEtiqueta => 'Fecha y hora';

  @override
  String get comunFecha => 'Fecha';

  @override
  String get pacOcultarDetalles => 'Ocultar detalles';

  @override
  String get pacVerDetalles => 'Ver detalles';

  @override
  String get pacSinDetallesClinicos => 'Sin detalles clínicos registrados.';

  @override
  String get pacFechaDesde => 'Fecha desde';

  @override
  String get pacFechaHasta => 'Fecha hasta';

  @override
  String get pacCualquierFecha => 'Cualquier fecha';

  @override
  String get pacBuscarConsultas => 'Buscar consultas';

  @override
  String get pacEspecialidadMedico => 'Especialidad del médico';

  @override
  String get pacTodasEspecialidades => 'Todas las especialidades';

  @override
  String pacDesdeDato(String fecha) {
    return 'Desde: $fecha';
  }

  @override
  String pacHastaDato(String fecha) {
    return 'Hasta: $fecha';
  }

  @override
  String get pacOrdenarPorFecha => 'Ordenar por fecha';

  @override
  String get pacMasRecientes => 'Más recientes primero';

  @override
  String get pacMasAntiguas => 'Más antiguas primero';

  @override
  String get pacDeMasReciente => 'De la más reciente a la más antigua';

  @override
  String get pacErrorEspecialidades =>
      'No pudimos cargar las especialidades. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get pacErrorConsultas =>
      'No pudimos cargar tus consultas. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get pacErrorBuscarConsultas =>
      'No pudimos buscar tus consultas. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get pacDetalleConsultaMal =>
      'El detalle de esta consulta no llegó bien.';

  @override
  String get pacDemoErrorCredenciales => 'Error de credenciales';

  @override
  String get pacDemoCuentaSinActivar => 'Cuenta sin activar';

  @override
  String get pacDemoFallaServicio => 'Falla de servicio';

  @override
  String get pacSinConsultasAgendadas =>
      'Todavía no tienes consultas agendadas.';

  @override
  String get pacTuProximaConsulta => 'Tu próxima consulta';

  @override
  String get pacQueNecesitas => '¿Qué necesitas hacer?';

  @override
  String get pacAgendaConsulta =>
      'Agenda una consulta con uno de nuestros médicos';

  @override
  String get pacTuResumen => 'Tu resumen';

  @override
  String get pacSinNovedades => 'No hay novedades institucionales disponibles.';

  @override
  String get pacCargandoNovedades => 'Cargando novedades';

  @override
  String get pacCargandoPerfil => 'Cargando perfil';

  @override
  String get pacErrorPerfil => 'No se pudo cargar el perfil.';

  @override
  String get pacDatosCuenta => 'Datos de la cuenta';

  @override
  String get pacDatosCuentaDetalle =>
      'Estos datos los gestiona la institución y no se pueden editar.';

  @override
  String get pacTipoUsuario => 'Tipo de usuario';

  @override
  String get pacDatosContacto => 'Datos de contacto';

  @override
  String get pacModificarInformacion => 'Modificar información';

  @override
  String get pacTelefonoEjemplo => 'Ej. 099 123 456';

  @override
  String get pacDomicilioEjemplo => 'Calle, número, apartamento, ciudad';

  @override
  String get pacRecuperarExplicacion =>
      'Ingresa el correo de tu cuenta y te enviaremos un enlace para definir una nueva contraseña.';

  @override
  String get pacVolverIniciarSesion => 'Volver a iniciar sesión';

  @override
  String get pacCorreoEjemplo => 'nombre@correo.com';

  @override
  String get pacEnviarEnlace => 'Enviar enlace';

  @override
  String get pacCreaTuCuenta => 'Crea tu cuenta';

  @override
  String get pacRegistroMovilIntro =>
      'Regístrate con la cédula y el correo dados de alta en la institución';

  @override
  String get pacCedula => 'Cédula';

  @override
  String get pacCedulaMovilAyuda =>
      'Complétala, incluido el dígito verificador. Puedes usar puntos y guion.';

  @override
  String get pacCorreoEjemploTuNombre => 'tunombre@dominio.com';

  @override
  String get pacYaTienesCuenta => '¿Ya tienes cuenta?';

  @override
  String get pacIniciaSesion => 'Inicia sesión';

  @override
  String get pacCuentaCreadaRedirigiendo =>
      '¡Cuenta creada con éxito! Redirigiendo…';

  @override
  String get pacCompletaObligatorios =>
      'Completa todos los campos obligatorios.';

  @override
  String get pacElegirEspecialidad => 'Elegir especialidad';

  @override
  String pacReservaCodigoConfirmada(String codigoReserva) {
    return 'Reserva $codigoReserva confirmada.';
  }

  @override
  String get pacMedicoSeleccionado => 'Médico seleccionado';

  @override
  String get pacReservaConfirmadaSemantica => 'Reserva confirmada';

  @override
  String get pacPrefijoCodigo => 'Código: #';

  @override
  String get pacSinDato => 'Sin dato';

  @override
  String get pacConfirmada => 'Confirmada';

  @override
  String pacNotaVentanilla(String codigoReserva) {
    return 'Guarda el código #$codigoReserva y preséntalo en ventanilla al menos 15 minutos antes de la consulta.';
  }

  @override
  String get pacTodasLasFechas => 'Todas las fechas';

  @override
  String get pacRangoConsulta => 'Rango de la consulta';

  @override
  String get pacConsultaRealizada => 'Consulta realizada';

  @override
  String get pacSinConsultasPasadas => 'No tienes consultas pasadas todavía.';

  @override
  String get pacSinReservasFiltros => 'No hay reservas con esos filtros.';

  @override
  String medConsultasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad consultas',
      one: '1 consulta',
    );
    return '$_temp0';
  }

  @override
  String medReservasPendientes(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad reservas pendientes',
      one: '1 reserva pendiente',
    );
    return '$_temp0';
  }

  @override
  String medPasesCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad pases',
      one: '1 pase',
      zero: 'Sin pases',
    );
    return '$_temp0';
  }

  @override
  String medPasesOtorgados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'Se otorgaron $cantidad pases.',
      one: 'Se otorgó 1 pase.',
    );
    return '$_temp0';
  }

  @override
  String medConsultaRegistradaConPases(Object id, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'Consulta médica #$id registrada con éxito con $cantidad pases.',
      one: 'Consulta médica #$id registrada con éxito con 1 pase.',
      zero: 'Consulta médica #$id registrada con éxito.',
    );
    return '$_temp0';
  }

  @override
  String medReservasDia(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad reservas para este día',
      one: '1 reserva para este día',
    );
    return '$_temp0';
  }

  @override
  String medReservasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad reservas',
      one: '1 reserva',
    );
    return '$_temp0';
  }

  @override
  String medTurnosCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad turnos',
      one: '1 turno',
    );
    return '$_temp0';
  }

  @override
  String medAgregarALas(String nombre, String lista) {
    return '¿Agregar «$nombre» a las $lista del paciente?';
  }

  @override
  String medQuitarDeLas(String nombre, String lista) {
    return '¿Quitar «$nombre» de las $lista del paciente?';
  }

  @override
  String medVenceEl(String fecha) {
    return 'Vence el $fecha';
  }

  @override
  String medSemanaDel(String inicio, String fin) {
    return 'Semana del $inicio al $fin';
  }

  @override
  String medCedulaDato(String ci) {
    return 'Cédula: $ci';
  }

  @override
  String medConsultaNumero(Object numero) {
    return 'Consulta · número $numero';
  }

  @override
  String get medVolverCrearConsulta => 'Volver a «Crear consulta»';

  @override
  String get medSinConsultasPaciente =>
      'El paciente no tiene consultas registradas.';

  @override
  String get medErrorDetalleConsulta =>
      'No se pudo cargar el detalle de la consulta.';

  @override
  String medDiagnosticoDato(String diagnostico) {
    return 'Diagnóstico: $diagnostico';
  }

  @override
  String get medInicioDescripcion =>
      'Módulos y funciones disponibles para médicos.';

  @override
  String get medMisTurnos => 'Mis turnos';

  @override
  String get medMisTurnosDescripcion =>
      'Consulta tu agenda semanal y quién reservó en cada turno.';

  @override
  String get medCrearConsulta => 'Crear consulta';

  @override
  String get medCrearConsultaDescripcion =>
      'Elige un paciente con la orden emitida y registra su consulta.';

  @override
  String get medOtorgarPase => 'Otorgar pase';

  @override
  String get medOtorgarPaseDescripcion =>
      'Otorga un pase a otra especialidad o renueva uno existente.';

  @override
  String get medNovedadesDescripcion =>
      'Consulta los avisos y novedades de la institución.';

  @override
  String get medPerfilDescripcion =>
      'Consulta y actualiza tu información personal.';

  @override
  String get medTituloPestana => 'Médico - MediSync';

  @override
  String get medCambiosAlConfirmar =>
      'Los cambios se guardan al confirmar la consulta.';

  @override
  String get medErrorAntecedentes =>
      'No se pudieron cargar las enfermedades y alergias.';

  @override
  String medEscribeAAgregar(String singular) {
    return 'Escribe la $singular a agregar.';
  }

  @override
  String medMaximoCaracteres(int maximo) {
    return 'Admite como máximo $maximo caracteres.';
  }

  @override
  String get medYaEnLista => 'Ya está en la lista.';

  @override
  String get comunAgregar => 'Agregar';

  @override
  String get comunQuitar => 'Quitar';

  @override
  String get medSeAgregaAlConfirmar => 'Se agrega al confirmar la consulta';

  @override
  String get medSeQuitaAlConfirmar => 'Se quita al confirmar la consulta';

  @override
  String get comunDeshacer => 'Deshacer';

  @override
  String medAgregarSingular(String singular) {
    return 'Agregar $singular';
  }

  @override
  String get medSinConfirmar => 'Sin confirmar';

  @override
  String get medAgregarPase => 'Agregar pase';

  @override
  String get medSinEspecialidadesConPase =>
      'No hay más especialidades que requieran pase.';

  @override
  String medIndicaVigencia(int minimo, int maximo) {
    return 'Indica la vigencia del pase (de $minimo a $maximo meses).';
  }

  @override
  String medVigenciaInvalida(int minimo, int maximo) {
    return 'La vigencia del pase debe ser de $minimo a $maximo meses.';
  }

  @override
  String get medErrorEspecialidades =>
      'No se pudieron cargar las especialidades.';

  @override
  String get medSeleccionaEspecialidadPase =>
      'Selecciona la especialidad del pase.';

  @override
  String get medPases => 'Pases';

  @override
  String get medPasesExplicacion =>
      'Agrega los pases que necesite el paciente. Un pase a la especialidad de la consulta es una renovación; a otra, una derivación.';

  @override
  String get medConsultaSinPases => 'La consulta no tiene pases.';

  @override
  String get medNuevoPase => 'Nuevo pase';

  @override
  String get medAgregarALista => 'Agregar a la lista';

  @override
  String get medReintentarEspecialidades => 'Reintentar especialidades';

  @override
  String get medBuscarEspecialidad => 'Buscar especialidad';

  @override
  String get medSinCoincidenciasEspecialidad =>
      'No hay especialidades que coincidan con la búsqueda.';

  @override
  String get medVigenciaPase => 'Vigencia del pase';

  @override
  String medVigenciaRango(int minimo, int maximo) {
    return 'Vigencia ($minimo a $maximo meses)';
  }

  @override
  String get medUnMesMenos => 'Un mes menos';

  @override
  String get medMeses => 'Meses';

  @override
  String get medUnMesMas => 'Un mes más';

  @override
  String get medQuitarPase => 'Quitar pase';

  @override
  String get medCrearConsultaExplicacion =>
      'Reservas de hoy con la orden emitida que todavía no tienen consulta. La consulta se registra el mismo día de la reserva. Elige al paciente para registrarla.';

  @override
  String get medSinReservasHoy =>
      'No hay reservas de hoy con la orden emitida pendientes de consulta.';

  @override
  String get medSinCoincidenciasPaciente =>
      'Ningún paciente coincide con la búsqueda.';

  @override
  String medHoyNombre(String nombre) {
    return 'Hoy · $nombre';
  }

  @override
  String medAyerNombre(String nombre) {
    return 'Ayer · $nombre';
  }

  @override
  String get medBuscarPaciente => 'Buscar paciente por nombre o cédula';

  @override
  String get medPacienteSinNombre => 'Paciente sin nombre disponible';

  @override
  String medCiDato(String ci) {
    return 'CI $ci';
  }

  @override
  String get medHorarioNoInformado => 'Horario no informado';

  @override
  String medNumeroDato(Object numero) {
    return 'Número $numero';
  }

  @override
  String get medVerHistoriaClinica => 'Ver historia clínica';

  @override
  String get medEtiquetaHistoria => 'MÉDICO · HISTORIA CLÍNICA';

  @override
  String get medTodasLasConsultas =>
      'Todas las consultas del paciente, también las de otros médicos.';

  @override
  String get medInicioTitulo => 'Inicio de médico';

  @override
  String get medInicioSubtitulo => 'Módulos y funciones disponibles';

  @override
  String get medTurnosAsignados => 'Turnos asignados';

  @override
  String get medTurnosHabilitados => 'Turnos habilitados';

  @override
  String get medTurnosHoy => 'Turnos de hoy';

  @override
  String get medReservasActivas => 'Reservas activas';

  @override
  String medOtorgarPaseExplicacion(int dias) {
    return 'Consultas que registraste, de la más reciente a la más antigua. Elige una para agregarle pases (hasta $dias días después de la consulta); los datos de la consulta no se modifican.';
  }

  @override
  String get medSinConsultasRegistradas => 'Todavía no registraste consultas.';

  @override
  String get medSinCoincidenciasFiltro =>
      'Ninguna consulta coincide con el filtro.';

  @override
  String get medFechaConsulta => 'Fecha de la consulta';

  @override
  String get medFiltrarPorFecha => 'Filtrar por fecha';

  @override
  String get medQuitarFiltroFecha => 'Quitar filtro de fecha';

  @override
  String get medCargandoPuntos => 'Cargando...';

  @override
  String get medVerMasConsultas => 'Ver más consultas';

  @override
  String get medFueraDePlazo => 'Fuera de plazo para pases';

  @override
  String get medAgregarPasesConsulta => 'Agregar pases a la consulta';

  @override
  String get medErrorOtorgarPases =>
      'No se pudieron otorgar los pases. Inténtalo de nuevo.';

  @override
  String get medVolverOtorgarPase => 'Volver a «Otorgar pase»';

  @override
  String get medEtiquetaPases => 'MÉDICO · PASES';

  @override
  String get medDatosNoModificables =>
      'Los datos de la consulta no se pueden modificar; solo puedes agregarle pases.';

  @override
  String get medDatosConsulta => 'Datos de la consulta';

  @override
  String medPasesOriginados(int dias) {
    return 'Pases que originó la consulta. Puedes agregar más (hasta $dias días después de la consulta): uno a la especialidad de la consulta es una renovación; a otra, una derivación.';
  }

  @override
  String medPasesOriginadosFueraPlazo(int dias) {
    return 'Pases que originó la consulta. Pasaron más de $dias días desde la consulta: ya no se le pueden agregar pases.';
  }

  @override
  String get medOtorgandoPases => 'Otorgando pases…';

  @override
  String get medConfirmarPases => 'Confirmar pases';

  @override
  String medErrorInesperadoRegistrar(Object error) {
    return 'Ocurrió un error inesperado al registrar la consulta: $error';
  }

  @override
  String get comunOcultar => 'Ocultar';

  @override
  String get comunVer => 'Ver';

  @override
  String get medContraerHistoria => 'Contraer historia clínica';

  @override
  String get medExpandirHistoria => 'Expandir historia clínica';

  @override
  String get medEtiquetaConsulta => 'MÉDICO · CONSULTA CLÍNICA';

  @override
  String get medRegistrarDatosTitulo => 'Registrar datos de consulta médica';

  @override
  String get medRegistrarDatosExplicacion =>
      'Registra en la historia clínica del paciente los datos de la consulta realizada e indica diagnóstico, tratamiento y seguimiento.';

  @override
  String get medDatosConsultaRealizada => 'Datos de la consulta realizada';

  @override
  String get medCedulaPacienteObligatoria =>
      'Cédula de identidad del paciente *';

  @override
  String get medCedulaEjemplo =>
      'Si la cédula es 1.234.567-8, ingresa: 12345678';

  @override
  String get medIngresaCedula => 'Ingresa la cédula del paciente';

  @override
  String get medCedulaSoloNumeros =>
      'Ingresa la cédula usando solo números, puntos o guion';

  @override
  String get medCedulaDigitos =>
      'La cédula debe contener 7 u 8 dígitos numéricos';

  @override
  String get medIdReservaObligatorio => 'Identificador de la reserva *';

  @override
  String get medIdReservaEjemplo => 'Ej. 28';

  @override
  String get medIngresaIdReserva => 'Ingresa el identificador de la reserva';

  @override
  String get medIdReservaInvalido =>
      'Ingresa un identificador de reserva válido';

  @override
  String get medMotivoObligatorio => 'Motivo de la consulta *';

  @override
  String get medMotivoAyuda =>
      'Describe el motivo expresado por el paciente o causa de la atención…';

  @override
  String get medIngresaMotivo => 'Ingresa el motivo de la consulta';

  @override
  String get medDiagnosticoObligatorio => 'Diagnóstico *';

  @override
  String get medDiagnosticoAyuda =>
      'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica…';

  @override
  String get medIngresaDiagnostico => 'Ingresa el diagnóstico';

  @override
  String get medTratamientoObligatorio => 'Tratamiento indicado *';

  @override
  String get medTratamientoAyuda =>
      'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir…';

  @override
  String get medIngresaTratamiento => 'Ingresa el tratamiento indicado';

  @override
  String get medSeguimientoObligatorio => 'Instrucciones de seguimiento *';

  @override
  String get medSeguimientoAyuda =>
      'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control…';

  @override
  String get medIngresaSeguimiento =>
      'Ingresa las instrucciones de seguimiento';

  @override
  String get medOtrosDatosOpcional => 'Otros datos u observaciones (opcional)';

  @override
  String get medOtrosDatosAyuda =>
      'Observaciones complementarias, antecedentes relevantes…';

  @override
  String get medOtorgado => 'Otorgado';

  @override
  String get medSeOtorgaAlConfirmar => 'Se otorga al confirmar';

  @override
  String medFueraPlazoPases(int dias) {
    return 'Pasaron más de $dias días desde la consulta: ya no se pueden otorgar pases a partir de ella.';
  }

  @override
  String get medConsultaRegistrada => 'Consulta registrada';

  @override
  String get medRegistrandoConsulta => 'Registrando consulta…';

  @override
  String get medConfirmarRegistrar => 'Confirmar y registrar consulta';

  @override
  String get comunLimpiar => 'Limpiar';

  @override
  String get medReservasDeEseDia => 'Reservas de ese día';

  @override
  String get medSeleccionaDia =>
      'Selecciona un día para ver quién reservó en cada turno.';

  @override
  String get medSinTurnosDia => 'No tienes turnos este día.';

  @override
  String medTurnoHorario(String horaInicio, String horaFin) {
    return 'Turno $horaInicio–$horaFin';
  }

  @override
  String get medNadieReservo => 'Nadie reservó en este turno.';

  @override
  String get medOrdenEmitida => 'Orden emitida';

  @override
  String get medReservada => 'Reservada';

  @override
  String get medTurnosSemana => 'Turnos de la semana';

  @override
  String get medSeleccionarSemana => 'Seleccionar una semana';

  @override
  String get medFechaSemana => 'Fecha de la semana';

  @override
  String get medFechaInvalida => 'Ingresa una fecha válida.';

  @override
  String get medFechaNoDisponible => 'Selecciona una fecha disponible.';

  @override
  String get medSemanaAnterior => 'Semana anterior';

  @override
  String get medElegirSemana => 'Elegir semana';

  @override
  String get medSemanaSiguiente => 'Semana siguiente';

  @override
  String get medEstaSemana => 'Esta semana';

  @override
  String get medCargandoReservasSemana => 'Cargando las reservas de la semana…';

  @override
  String get medErrorReservasSemana =>
      'No se pueden calcular las reservas de la semana. Vuelve a intentarlo.';

  @override
  String get medSinDiasRango =>
      'No hay días que cumplan el rango de reservas en esta semana.';

  @override
  String get medSinTurnosSemana =>
      'No tienes turnos habilitados para esta semana.';

  @override
  String get medMisTurnosExplicacion =>
      'Elige un día para ver quién reservó en cada turno. Las consultas se cargan desde «Crear consulta».';

  @override
  String get medErrorPacientesTurno =>
      'No se pudieron cargar los pacientes del turno.';

  @override
  String get medCantidadesInvalidas =>
      'Ingresa cantidades de reservas válidas.';

  @override
  String get medMinimoSuperaMaximo => 'El mínimo no puede superar al máximo.';

  @override
  String get medReservasPorDia => 'Reservas por día';

  @override
  String get medReservasPorDiaExplicacion =>
      'Suma las reservas de todos los turnos del día en la semana seleccionada.';

  @override
  String get medMinimoReservas => 'Mínimo de reservas';

  @override
  String get medMaximoReservas => 'Máximo de reservas';

  @override
  String get medFiltrarDias => 'Filtrar días';

  @override
  String get medLimpiarFiltro => 'Limpiar filtro';

  @override
  String get medFiltrosAplicados => 'Filtros aplicados:';

  @override
  String get medSinFiltrosReservas => 'Sin filtros de reservas';

  @override
  String medMinimoDato(Object minimo) {
    return 'Mínimo: $minimo reservas/día';
  }

  @override
  String medMaximoDato(Object maximo) {
    return 'Máximo: $maximo reservas/día';
  }

  @override
  String get medReintentarPacientes => 'Reintentar pacientes';

  @override
  String get medEspecialidades => 'Especialidades';

  @override
  String get medEspecialidadesExplicacion =>
      'Busca por nombre y consulta si se requiere pase previo.';

  @override
  String get medBuscarEspecialidadNombre => 'Buscar especialidad por nombre';

  @override
  String get medSinEspecialidades => 'No hay especialidades disponibles.';

  @override
  String get medSinEspecialidadesNombre =>
      'No se encontraron especialidades con ese nombre.';

  @override
  String get medRequierePase => 'Requiere pase';

  @override
  String get medNoRequierePase => 'No requiere pase';

  @override
  String medMesesCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad meses',
      one: '1 mes',
    );
    return '$_temp0';
  }

  @override
  String medPaseDetalle(
    String tipo,
    String meses,
    String fecha,
    String estado,
  ) {
    return '$tipo · ${meses}Vence el $fecha · $estado';
  }

  @override
  String get medEnfermedades => 'Enfermedades';

  @override
  String get medEnfermedad => 'enfermedad';

  @override
  String get medSinEnfermedades => 'Sin enfermedades registradas.';

  @override
  String get medAlergias => 'Alergias';

  @override
  String get medAlergia => 'alergia';

  @override
  String get medSinAlergias => 'Sin alergias registradas.';

  @override
  String get medRenovacion => 'Renovación de especialidad';

  @override
  String get medDerivacion => 'Derivación a otra especialidad';

  @override
  String get medPaseHabilitado => 'Habilitado';

  @override
  String get medPaseEnUso => 'En uso';

  @override
  String get medPaseConsumido => 'Consumido';

  @override
  String get funNumerosAsignaran => 'Números que se asignarán:';

  @override
  String funReservasEncontradas(int mostradas, int total, num cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'reservas encontradas',
      one: 'reserva encontrada',
    );
    return 'Reservas de hoy · $mostradas de $total $_temp0';
  }

  @override
  String funFechaALas(String fecha, String hora) {
    return '$fecha a las $hora';
  }

  @override
  String funReservasSeMantienen(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other:
          'Se mantienen $cantidad reservas confirmadas. La suspensión comienza después de la última consulta reservada.',
      one: 'Se mantiene 1 reserva confirmada. La suspensión comienza después de la última consulta reservada.',
    );
    return '$_temp0';
  }

  @override
  String funNumerosCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad números',
      one: '1 número',
    );
    return '$_temp0';
  }

  @override
  String funTurnosAtencionCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad turnos de atención',
      one: '1 turno de atención',
    );
    return '$_temp0';
  }

  @override
  String funPiso(Object piso) {
    return 'Piso $piso';
  }

  @override
  String get funEtiquetaAtencionSemanal => 'Funcionario · Atención semanal';

  @override
  String get funAltaTurno => 'Alta de turno';

  @override
  String get funAltaTurnoExplicacion =>
      'Registra un horario de atención que se repetirá cada semana.';

  @override
  String get funDatosTurno => 'Datos del turno';

  @override
  String get funTurnoRegistrado => 'Turno registrado';

  @override
  String get funDiaSemana => 'Día de la semana';

  @override
  String get funHoraInicio => 'Hora de inicio';

  @override
  String get funHoraFin => 'Hora de fin';

  @override
  String get funSeleccionarDia => 'Seleccionar día';

  @override
  String get funSeleccionarMedico => 'Seleccionar médico';

  @override
  String get funSeleccionarConsultorio => 'Seleccionar consultorio';

  @override
  String get funEspecialidadPrimero => 'Selecciona una especialidad primero';

  @override
  String get funSinMedicosEspecialidad =>
      'No hay médicos registrados para esta especialidad.';

  @override
  String get funSeleccionaDia => 'Selecciona el día';

  @override
  String get funSeleccionaEspecialidad => 'Selecciona la especialidad';

  @override
  String get funSeleccionaHora => 'Selecciona la hora';

  @override
  String get funSeleccionaMedico => 'Selecciona el médico';

  @override
  String get funSeleccionaConsultorio => 'Selecciona el consultorio';

  @override
  String get funDarDeAltaTurno => 'Dar de alta turno';

  @override
  String get funVerTurnosAtencion => 'Ver turnos de atención';

  @override
  String get funDia => 'Día';

  @override
  String get funHorario => 'Horario';

  @override
  String get funNumerosDisponibles => 'Números disponibles';

  @override
  String get funAltaTurnoInvalido =>
      'Completa los campos, indica un horario de fin posterior al inicio y horas en punto o y media.';

  @override
  String get funTurnoDadoDeAlta =>
      'Turno dado de alta. Ya está disponible para reservar órdenes.';

  @override
  String get funNumerosDetalle => '(1 cada 30 minutos)';

  @override
  String get funInicioDescripcion =>
      'Módulos y funciones disponibles para funcionarios.';

  @override
  String get funAltaTurnoDescripcion =>
      'Registra un nuevo turno semanal de atención.';

  @override
  String get funSuspenderTurno => 'Suspender turno';

  @override
  String get funSuspenderTurnoDescripcion =>
      'Suspende temporal o permanentemente un turno semanal.';

  @override
  String get funHabilitarTurno => 'Habilitar turno';

  @override
  String get funHabilitarTurnoDescripcion =>
      'Rehabilita un turno suspendido y, si es necesario, cambia el día o el horario semanal.';

  @override
  String get funTurnosPorConsultorio => 'Turnos por consultorio';

  @override
  String get funTurnosPorConsultorioDescripcion =>
      'Filtra los turnos existentes por consultorio y, opcionalmente, por día de la semana.';

  @override
  String get funEmitirOrden => 'Emitir orden';

  @override
  String get funEmitirOrdenDescripcion =>
      'Emite una orden a partir de una reserva confirmada.';

  @override
  String get funPerfilDescripcion => 'Información personal disponible.';

  @override
  String get funTituloPestana => 'Funcionario - MediSync';

  @override
  String get funPdfSoloWeb =>
      'La descarga del PDF está disponible en la versión web.';

  @override
  String get funCedulaConNumeros => 'Ingresa una cédula que contenga números.';

  @override
  String get funIdReservaInvalido =>
      'Ingresa un identificador de reserva válido.';

  @override
  String funConfirmarEmision(String paciente, String especialidad) {
    return 'Vas a emitir la orden de $paciente para $especialidad. Esta acción no se puede deshacer.';
  }

  @override
  String get funOrdenEmitidaPreparando =>
      'Orden emitida. Preparando la descarga del PDF…';

  @override
  String get funOrdenEmitidaDescargada => 'Orden emitida y PDF descargado.';

  @override
  String funPdfNoPermitido(Object error) {
    return 'La orden se emitió correctamente, pero esta plataforma no permite descargar el PDF: $error';
  }

  @override
  String funPdfNoDescargado(Object error) {
    return 'La orden se emitió correctamente, pero no se pudo descargar el PDF: $error';
  }

  @override
  String get funEtiquetaVentanilla => 'FUNCIONARIO · ATENCIÓN EN VENTANILLA';

  @override
  String get funEmitirOrdenExplicacion =>
      'Busca la reserva del paciente que se presenta en ventanilla y emite su orden de atención.';

  @override
  String get funBuscarReservasHoy => 'Buscar reservas de hoy';

  @override
  String get funIdReserva => 'ID de la reserva';

  @override
  String get funNombrePaciente => 'Nombre del paciente';

  @override
  String get funBuscarReservas => 'Buscar reservas';

  @override
  String get funSinReservasPendientes =>
      'No hay reservas pendientes de emisión que coincidan con la búsqueda.';

  @override
  String get funCargarMasReservas => 'Cargar más reservas';

  @override
  String funReservaEncontrada(Object identificador) {
    return 'Reserva encontrada · $identificador';
  }

  @override
  String get funNumero => 'Número';

  @override
  String get funEmitirDescargar => 'Emitir y descargar PDF';

  @override
  String get funEmisionExpirada => 'Emisión expirada';

  @override
  String get funListaParaEmitir => 'Lista para emitir';

  @override
  String get funExpiroEmision => 'Expiró la emisión';

  @override
  String get funHabilitarTurnoExplicacion =>
      'Selecciona un turno suspendido temporalmente. Puedes mantener o modificar su día y franja horaria semanal.';

  @override
  String get funSinTurnosSuspendidos =>
      'No hay turnos suspendidos temporalmente.';

  @override
  String funTurnoNumero(Object id) {
    return 'Turno #$id';
  }

  @override
  String funConsultorioMedico(Object consultorioId, Object medicoId) {
    return 'Consultorio $consultorioId · Médico $medicoId';
  }

  @override
  String get funDiaSemanal => 'Día semanal';

  @override
  String funInicioDato(String hora) {
    return 'Inicio: $hora';
  }

  @override
  String funFinDato(String hora) {
    return 'Fin: $hora';
  }

  @override
  String get funHorasEnPunto =>
      'Las horas deben estar en punto o y media. El sistema verificará que el médico y el consultorio estén disponibles.';

  @override
  String get funHabilitando => 'Habilitando…';

  @override
  String get funErrorListadoTurnos =>
      'El servidor devolvió un listado de turnos inválido.';

  @override
  String get funErrorDatosTurnos =>
      'El servidor devolvió datos de turnos inválidos.';

  @override
  String get funHorarioInvalido =>
      'El horario debe tener horas en punto o y media, y la hora de fin debe ser posterior a la de inicio.';

  @override
  String funTurnoHabilitado(Object turnoId) {
    return 'El turno #$turnoId quedó habilitado.';
  }

  @override
  String get funErrorRespuestaTurno =>
      'El servidor devolvió una respuesta de turno inválida.';

  @override
  String get funInicioTitulo => 'Inicio de funcionario';

  @override
  String get funConsultorios => 'Consultorios';

  @override
  String get funTurnosSuspendidos => 'Turnos suspendidos';

  @override
  String get funOrdenesPorEmitir => 'Órdenes por emitir';

  @override
  String get funNovedadPublicada => 'La novedad se publicó correctamente.';

  @override
  String get funNovedadActualizada => 'La novedad se actualizó correctamente.';

  @override
  String get funEliminarNovedad => 'Eliminar novedad';

  @override
  String funConfirmarEliminarNovedad(String titulo) {
    return '¿Quieres eliminar «$titulo»? Se borrarán también sus imágenes y videos. Esta acción no se puede deshacer.';
  }

  @override
  String get funNovedadEliminada => 'La novedad se eliminó correctamente.';

  @override
  String get funEditarNovedad => 'Editar novedad';

  @override
  String get funPublicando => 'Publicando…';

  @override
  String get funCrearNovedad => 'Crear novedad';

  @override
  String get funGestionNovedades => 'Gestión de novedades institucionales';

  @override
  String get funGestionNovedadesExplicacion =>
      'Publica, edita o elimina anuncios de la cartelera institucional.';

  @override
  String get funCompletaCampo => 'Completa este campo.';

  @override
  String get funTextoOArchivo =>
      'Escribe un texto o adjunta al menos una imagen o video.';

  @override
  String funNoSeLeyoArchivo(String name) {
    return 'No se pudo leer «$name».';
  }

  @override
  String funErrorSeleccionArchivos(Object message) {
    return 'No se pudieron seleccionar los archivos: $message';
  }

  @override
  String get funTitulo => 'Título';

  @override
  String get funTexto => 'Texto';

  @override
  String get funVideoPublicado => 'Video publicado';

  @override
  String get funImagenPublicada => 'Imagen publicada';

  @override
  String get funQuitarVideo => 'Quitar video';

  @override
  String get funQuitarImagen => 'Quitar imagen';

  @override
  String get funAgregarArchivos => 'Agregar imágenes o videos';

  @override
  String get funPublicar => 'Publicar';

  @override
  String funReglasArchivos(int cantidadMaxima) {
    return 'Hasta $cantidadMaxima archivos en total: imágenes JPG, PNG o WEBP (máximo 5 MB cada una) y videos MP4 o WEBM (máximo 50 MB cada uno).';
  }

  @override
  String get funFormatosArchivos =>
      'Selecciona imágenes JPG, PNG o WEBP, o videos MP4 o WEBM.';

  @override
  String get funVideoMaximo => 'Cada video puede pesar hasta 50 MB.';

  @override
  String get funImagenMaximo => 'Cada imagen puede pesar hasta 5 MB.';

  @override
  String funMaximoArchivos(int cantidadMaxima) {
    return 'La novedad admite hasta $cantidadMaxima archivos.';
  }

  @override
  String get funMaximoTotal =>
      'Los archivos nuevos no pueden superar los 100 MB en total. Publica los videos de a uno o en otra edición.';

  @override
  String get comunConfirmar => 'Confirmar';

  @override
  String get funTipoSuspension => 'Tipo de suspensión';

  @override
  String get funTemporal => 'Temporal';

  @override
  String get funPermanente => 'Permanente';

  @override
  String get funRevisarSuspension => 'Revisar suspensión';

  @override
  String funEntraEnVigor(String fecha) {
    return 'Entrará en vigor el $fecha.';
  }

  @override
  String get funSinReservasPendientes2 =>
      'No hay reservas confirmadas pendientes. La suspensión se aplica de forma inmediata.';

  @override
  String get funConfirmarSuspension => 'Confirmar suspensión';

  @override
  String get funHabilitar => 'Habilitar';

  @override
  String get funSuspenderExplicacion =>
      'Consulta los turnos semanales y programa una suspensión temporal o permanente.';

  @override
  String get funTurnosAtencion => 'Turnos de atención';

  @override
  String get funBuscarMedicoEspecialidad => 'Buscar médico o especialidad';

  @override
  String get funEscribeNombre => 'Escribe un nombre o especialidad…';

  @override
  String get funTodosLosDias => 'Todos los días';

  @override
  String get funEstadoTurno => 'Estado del turno';

  @override
  String get funTodosLosEstados => 'Todos los estados';

  @override
  String get funSinTurnosBusqueda =>
      'No hay turnos que coincidan con tu búsqueda.';

  @override
  String funSuspensionConfirmada(String fecha) {
    return 'Suspensión confirmada desde el $fecha. Las reservas confirmadas se mantienen.';
  }

  @override
  String get funTurnoHabilitadoOk => 'Turno habilitado correctamente.';

  @override
  String get funTurnosConsultorioExplicacion =>
      'Filtra consultorios por nombre o piso y sus turnos por día de la semana.';

  @override
  String get funSinConsultorios => 'No hay consultorios disponibles.';

  @override
  String get funBuscarConsultorio => 'Buscar consultorio';

  @override
  String get funNombreUbicacion => 'Nombre o ubicación';

  @override
  String get funPisoEtiqueta => 'Piso';

  @override
  String get funTodosLosPisos => 'Todos los pisos';

  @override
  String get funSinConsultoriosFiltros =>
      'No hay consultorios que coincidan con los filtros.';

  @override
  String get funSeleccionaUnConsultorio => 'Selecciona un consultorio';

  @override
  String get funBuscando => 'Buscando…';

  @override
  String get funBuscarTurnos => 'Buscar turnos';

  @override
  String get funSinTurnosFiltros =>
      'No hay turnos para los filtros seleccionados.';

  @override
  String funConsultorioYMedico(String nombreConsultorio, String nombreMedico) {
    return '$nombreConsultorio · Médico: $nombreMedico';
  }

  @override
  String funEstadoDato(String estado) {
    return 'Estado: $estado';
  }

  @override
  String funCuposDato(Object cupos) {
    return 'Cupos: $cupos';
  }

  @override
  String funConsultorioMinuscula(Object numero) {
    return 'consultorio $numero';
  }

  @override
  String funConsultorioConUbicacion(Object numero, String ubicacion) {
    return 'Consultorio $numero$ubicacion';
  }

  @override
  String funConsultorioNumeral(Object id) {
    return 'Consultorio #$id';
  }

  @override
  String get funSinEspecialidad => 'Sin especialidad';

  @override
  String get funErrorListadoConsultorios =>
      'El servidor devolvió un listado de consultorios inválido.';

  @override
  String get funErrorDatosConsultorios =>
      'El servidor devolvió datos de consultorios inválidos.';

  @override
  String admAccionesCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad acciones registradas',
      one: '1 acción registrada',
    );
    return '$_temp0';
  }

  @override
  String admAccionesCorto(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad acciones',
      one: '1 acción',
    );
    return '$_temp0';
  }

  @override
  String admConsultoriosEncontrados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad consultorios encontrados',
      one: '1 consultorio encontrado',
    );
    return '$_temp0';
  }

  @override
  String admEspecialidadesEncontradas(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad especialidades encontradas',
      one: '1 especialidad encontrada',
    );
    return '$_temp0';
  }

  @override
  String admUsuariosEncontrados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad usuarios encontrados',
      one: '1 usuario encontrado',
    );
    return '$_temp0';
  }

  @override
  String get admPlantaBaja => 'Planta Baja';

  @override
  String admConfirmarCambioPase(String especialidad, String activar) {
    String _temp0 = intl.Intl.selectLogic(activar, {
      'true':
          '¿Quieres activar el pase previo para $especialidad? Este cambio solo se aplica a nuevas reservas.',
      'other':
          '¿Quieres desactivar el pase previo para $especialidad? Este cambio solo se aplica a nuevas reservas.',
    });
    return '$_temp0';
  }

  @override
  String admCambioPaseGuardado(String especialidad, String requiere) {
    String _temp0 = intl.Intl.selectLogic(requiere, {
      'true':
          '$especialidad: requiere pase previo. Cambio guardado; aplica a nuevas reservas.',
      'other':
          '$especialidad: no requiere pase previo. Cambio guardado; aplica a nuevas reservas.',
    });
    return '$_temp0';
  }

  @override
  String admConsultorioRegistrado(Object numero, Object piso) {
    return 'Consultorio $numero (piso $piso) registrado con éxito.';
  }

  @override
  String admErrorRegistrarConsultorio(Object error) {
    return 'Ocurrió un error inesperado al registrar el consultorio: $error';
  }

  @override
  String get admAltaIndividual => 'Alta individual';

  @override
  String get admCargaMasiva => 'Carga masiva';

  @override
  String get admNumeroConsultorio => 'Número de consultorio';

  @override
  String get admEjemplo101 => 'Ej. 101';

  @override
  String get admNumeroObligatorio => 'El número de consultorio es obligatorio';

  @override
  String get admEnteroPositivo => 'Ingresa un número entero positivo';

  @override
  String get admEjemplo1 => 'Ej. 1';

  @override
  String get admPisoObligatorio => 'El piso es obligatorio';

  @override
  String get admMayorIgualCero => 'Ingresa un número mayor o igual a 0';

  @override
  String get admPlantaBajaAyuda => 'Usa 0 para planta baja.';

  @override
  String get admUbicacion => 'Ubicación o referencia';

  @override
  String get admUbicacionEjemplo => 'Ej.: ala norte, sector B…';

  @override
  String get admGuardando => 'Guardando...';

  @override
  String get admConfirmarAlta => 'Confirmar alta';

  @override
  String get admImportarCsv => 'Importar CSV';

  @override
  String get admAltaConsultorios => 'Alta de consultorios';

  @override
  String get admAltaConsultoriosExplicacion =>
      'Registra nuevos consultorios indicando número y piso.';

  @override
  String get admVerListadoConsultorios => 'Ver listado de consultorios';

  @override
  String get admUltimosConsultorios => 'Últimos consultorios registrados';

  @override
  String get admSinConsultorios => 'Todavía no hay consultorios registrados.';

  @override
  String admEspecialidadRegistrada(String nombre) {
    return 'Especialidad \"$nombre\" registrada con éxito.';
  }

  @override
  String admErrorRegistrarEspecialidad(Object error) {
    return 'Ocurrió un error inesperado al registrar la especialidad: $error';
  }

  @override
  String get admNombreEspecialidad => 'Nombre de la especialidad';

  @override
  String get admEspecialidadEjemplo => 'Ej. Neurología, Traumatología...';

  @override
  String get admNombreEspecialidadObligatorio =>
      'El nombre de la especialidad es obligatorio';

  @override
  String get admDescripcion => 'Descripción';

  @override
  String get admDescripcionAyuda =>
      'Breve detalle sobre el alcance de la especialidad médica…';

  @override
  String get admRequierePasePregunta => '¿Requiere pase previo?';

  @override
  String get admRequierePaseAyuda =>
      'Indica si el paciente necesita una orden o derivación previa para solicitar turno.';

  @override
  String get admAltaEspecialidades => 'Alta de especialidades médicas';

  @override
  String get admAltaEspecialidadesExplicacion =>
      'Selecciona el método de registro para incorporar nuevas especialidades';

  @override
  String get admVerListadoEspecialidades => 'Ver listado de especialidades';

  @override
  String get admUltimasEspecialidades => 'Últimas especialidades registradas';

  @override
  String get admSinEspecialidades =>
      'Todavía no hay especialidades registradas.';

  @override
  String get admRequierePasePrevio => 'Requiere pase previo';

  @override
  String admPacienteIncorporado(String nombre, String apellido) {
    return 'Paciente \"$nombre $apellido\" incorporado al padrón.';
  }

  @override
  String admPacienteIncorporadoExito(String nombre, String apellido) {
    return 'Paciente \"$nombre $apellido\" incorporado al padrón con éxito.';
  }

  @override
  String admErrorRegistrarPaciente(Object error) {
    return 'Ocurrió un error inesperado al registrar el paciente: $error';
  }

  @override
  String get admCamposObligatorios =>
      'Los campos marcados con * son obligatorios.';

  @override
  String get admObligatorio => 'Obligatorio';

  @override
  String get admCedulaObligatoria => 'La cédula es obligatoria';

  @override
  String get admCedulaDigitos => 'La cédula debe contener 7 u 8 dígitos';

  @override
  String get admCorreoEjemplo => 'nombre@dominio.com';

  @override
  String get admCorreoObligatorio => 'El correo es obligatorio';

  @override
  String get admCorreoInvalido => 'Ingresa un correo válido';

  @override
  String get admAltaPacientes => 'Alta de pacientes';

  @override
  String get admAltaPacientesExplicacion =>
      'Incorpora pacientes al padrón de la institución';

  @override
  String get admUltimosPacientes => 'Últimos pacientes registrados';

  @override
  String get admSinPacientes => 'Todavía no hay pacientes registrados.';

  @override
  String admUsuarioRegistrado(String nombre, String apellido, String texto) {
    return 'Usuario \"$nombre $apellido\" ($texto) registrado con éxito.';
  }

  @override
  String admErrorRegistrarUsuario(Object error) {
    return 'Ocurrió un error inesperado al registrar el usuario: $error';
  }

  @override
  String get admDominioInstitucional =>
      'Debe pertenecer al dominio institucional (@matute.uk).';

  @override
  String get admPerfilUsuario => 'Perfil del usuario';

  @override
  String get admPerfilUsuarioAyuda =>
      'Define el rol y los permisos del nuevo usuario dentro del sistema.';

  @override
  String get admEspecialidadMedica => 'Especialidad médica';

  @override
  String get admEspecialidadObligatoriaMedico =>
      'La especialidad es obligatoria para el perfil médico';

  @override
  String get admAltaUsuarios => 'Alta de usuarios';

  @override
  String get admAltaUsuariosExplicacion =>
      'Registra médicos, funcionarios y administradores en el sistema';

  @override
  String get admVerListadoUsuarios => 'Ver listado de usuarios';

  @override
  String get admUltimosUsuarios => 'Últimos usuarios registrados';

  @override
  String get admSinUsuarios => 'Todavía no hay usuarios registrados.';

  @override
  String get admDesdeElDia => 'Desde el día';

  @override
  String get admHastaElDia => 'Hasta el día';

  @override
  String get admAuditoriaExplicacion =>
      'Acciones de los usuarios sobre el sistema: altas, modificaciones y bajas, de la más reciente a la más antigua.';

  @override
  String get admUsuario => 'Usuario';

  @override
  String get admUsuarioAyuda => 'Nombre, apellido o cédula';

  @override
  String get admTodos => 'Todos';

  @override
  String get admSinAcciones => 'Todavía no hay acciones registradas.';

  @override
  String get admSinAccionesFiltros =>
      'No hay acciones que coincidan con los filtros.';

  @override
  String get admCargarMas => 'Cargar más';

  @override
  String admQuitarFecha(String etiqueta) {
    return 'Quitar fecha «$etiqueta»';
  }

  @override
  String get admCualquierDia => 'Cualquier día';

  @override
  String get admSistema => 'Sistema';

  @override
  String get admRequierePaseMedico => 'Requiere pase médico previo';

  @override
  String get admSinEspecialidadesDisponibles =>
      'No hay especialidades disponibles';

  @override
  String get admSeleccionaEspecialidad => 'Selecciona una especialidad';

  @override
  String get admGuardadoPendiente =>
      'El guardado está pendiente de integración. Los datos de este formulario no se enviarán.';

  @override
  String get admCargaIndividual => 'Carga individual';

  @override
  String get admSeleccionarCsv => 'Seleccionar archivo CSV';

  @override
  String get admNingunArchivo => 'Ningún archivo seleccionado';

  @override
  String get admImportacionPendiente =>
      'Solo se selecciona el archivo. La importación está pendiente de implementación.';

  @override
  String get admSeleccionSoloWeb =>
      'La selección de archivos está disponible en la versión web.';

  @override
  String get admErrorLeerCsv => 'No se pudo leer el archivo CSV seleccionado.';

  @override
  String admErrorSeleccionarCsv(Object message) {
    return 'No se pudo seleccionar el archivo CSV: $message';
  }

  @override
  String get admSeleccionaCsvAntes =>
      'Selecciona un archivo CSV antes de importar.';

  @override
  String get admCargaMasivaCsv => 'Carga masiva mediante archivo CSV';

  @override
  String admColumnasCsv(String columnasEsperadas) {
    return 'El archivo debe incluir las columnas: $columnasEsperadas';
  }

  @override
  String admReporteCsv(
    int totalFilas,
    int filasDadasDeAlta,
    int filasRechazadas,
  ) {
    return 'Procesadas: $totalFilas · Altas: $filasDadasDeAlta · Rechazadas: $filasRechazadas';
  }

  @override
  String admFilaRechazada(int numeroFila, String motivo) {
    return 'Fila $numeroFila: $motivo';
  }

  @override
  String get admTituloPestana => 'Administrador - MediSync';

  @override
  String get admPacientes => 'Pacientes';

  @override
  String get admUsuarios => 'Usuarios';

  @override
  String get admAltas => 'Altas';

  @override
  String get admEstadisticas => 'Estadísticas';

  @override
  String get admAuditoria => 'Auditoría';

  @override
  String get admVerListadoCompleto => 'Ver listado completo';

  @override
  String get admCargandoPuntos => 'Cargando…';

  @override
  String get admErrorUltimos => 'No se pudieron cargar los últimos registros.';

  @override
  String get admMesInicialInvalido =>
      'El mes inicial debe ser anterior o igual al mes final.';

  @override
  String get admEstadisticasExplicacion =>
      'Cantidad de reservas por mes. Las reservas canceladas no se incluyen en el conteo.';

  @override
  String get admReservasPeriodo => 'Reservas en el período';

  @override
  String get admReservasPorMes => 'Reservas por mes';

  @override
  String get admSinMeses => 'No hay meses en el período seleccionado.';

  @override
  String get admPorcentajes => 'Porcentajes';

  @override
  String get admSinReservasPeriodo => 'No hay reservas en el período.';

  @override
  String get admCanceladas => 'Canceladas';

  @override
  String get admNoCanceladas => 'No canceladas';

  @override
  String get admCupos => 'Cupos';

  @override
  String get admSinCupos => 'Los turnos no ofrecieron cupos en el período.';

  @override
  String get admReservados => 'Reservados';

  @override
  String get admLibres => 'Libres';

  @override
  String get admPlataformas => 'Plataformas usadas por pacientes';

  @override
  String get admSinPacientesPlataforma => 'No hay pacientes.';

  @override
  String get admSoloWeb => 'Solo web';

  @override
  String get admSoloApp => 'Solo app móvil';

  @override
  String get admWebYApp => 'Web y app móvil';

  @override
  String get admNoUsan => 'No usan';

  @override
  String get admMes => 'Mes';

  @override
  String get admAnio => 'Año';

  @override
  String admTotalDato(Object total) {
    return 'Total: $total';
  }

  @override
  String get admInicioTitulo => 'Inicio de administrador';

  @override
  String get admPacientesRegistrados => 'Pacientes registrados';

  @override
  String get admConsultoriosActivos => 'Consultorios activos';

  @override
  String get admUsuariosSistema => 'Usuarios del sistema';

  @override
  String get admListadoConsultorios => 'Listado de consultorios';

  @override
  String get admListadoConsultoriosExplicacion =>
      'Consulta y organiza los consultorios por piso, ID o número.';

  @override
  String get admBuscarPorId => 'Buscar por ID';

  @override
  String get admIdConsultorio => 'ID del consultorio';

  @override
  String get admBuscarPorNumero => 'Buscar por número';

  @override
  String get admOrdenarPor => 'Ordenar por';

  @override
  String get admId => 'ID';

  @override
  String get admOrden => 'Orden';

  @override
  String get admAscendente => 'Ascendente';

  @override
  String get admDescendente => 'Descendente';

  @override
  String admIdPiso(Object id, Object piso) {
    return 'ID $id · Piso $piso';
  }

  @override
  String get admConfirmarCambio => 'Confirmar cambio';

  @override
  String get admListadoEspecialidades => 'Listado de especialidades médicas';

  @override
  String get admListadoEspecialidadesExplicacion =>
      'Consulta todas las especialidades y modifica si requieren pase previo.';

  @override
  String get admAltaEspecialidadesCorto => 'Alta de especialidades';

  @override
  String get admPasePrevio => 'Pase previo';

  @override
  String get admBuscarPorNombre => 'Buscar por nombre';

  @override
  String get admEscribeEspecialidad => 'Escribe el nombre de una especialidad…';

  @override
  String get admSinEspecialidadesFiltros =>
      'No hay especialidades que coincidan con los filtros.';

  @override
  String get admNoRequierePasePrevio => 'No requiere pase previo';

  @override
  String get admNoEspecificado => 'No especificado';

  @override
  String get admConfirmarBaja => 'Confirmar baja';

  @override
  String admConfirmarBajaTexto(String nombre) {
    return '¿Quieres dar de baja a $nombre? Si tiene historial, la cuenta se desactiva y se conservan sus datos; si no tiene historial, se elimina el registro y sus datos asociados.';
  }

  @override
  String get admDarDeBaja => 'Dar de baja';

  @override
  String admUsuarioDadoDeBaja(String nombre) {
    return '$nombre fue dado de baja. Se aplicó la regla RN-09 según su historial.';
  }

  @override
  String get admListadoUsuarios => 'Listado de usuarios';

  @override
  String get admListadoUsuariosExplicacion =>
      'Consulta y organiza usuarios por género, nombre, cédula, correo y tipo.';

  @override
  String get admNombreOApellido => 'Nombre o apellido';

  @override
  String get admBuscarPorCedula => 'Buscar por cédula';

  @override
  String get admBuscarPorCorreo => 'Buscar por correo';

  @override
  String get admTodosLosTipos => 'Todos los tipos';

  @override
  String get admCorreo => 'Correo';

  @override
  String get admTipo => 'Tipo';

  @override
  String get admSinUsuariosDisponibles => 'No hay usuarios disponibles.';

  @override
  String get admSinUsuariosFiltros =>
      'No hay usuarios que coincidan con los filtros.';

  @override
  String admIdCi(Object id, String cedula) {
    return 'ID $id · CI $cedula';
  }

  @override
  String get admNoPuedesDarteDeBaja => 'No puedes dar de baja tu propia cuenta';

  @override
  String admDarDeBajaA(String nombre) {
    return 'Dar de baja a $nombre';
  }

  @override
  String get admInicioDescripcion =>
      'Módulos y funciones disponibles para administración.';

  @override
  String get admAltaConsultoriosDescripcion =>
      'Registra un consultorio indicando su número y el piso en el que se encuentra.';

  @override
  String get admAltaEspecialidadesDescripcion =>
      'Incorpora nuevas especialidades de forma individual o masiva.';

  @override
  String get admAltaPacientesDescripcion =>
      'Incorpora pacientes al padrón para habilitar su registro.';

  @override
  String get admAltaUsuariosDescripcion =>
      'Crea cuentas para administradores, funcionarios y médicos.';

  @override
  String get admListadoEspecialidadesDescripcion =>
      'Consulta las especialidades y modifica el requisito de pase previo.';

  @override
  String get admListadoUsuariosDescripcion =>
      'Consulta usuarios, combina filtros de género, nombre, cédula y tipo, y ordena los resultados.';

  @override
  String get admListadoConsultoriosDescripcion =>
      'Consulta los consultorios por piso, ID y número, y ordena los resultados.';

  @override
  String get admEstadisticasDescripcion =>
      'Consulta las cantidades de reservas por mes para un mes o período.';

  @override
  String get admRegistroAuditoria => 'Registro de auditoría';

  @override
  String get admAuditoriaDescripcion =>
      'Consulta las acciones de los usuarios y filtra por fecha, usuario y tipo de usuario.';

  @override
  String get admVerNovedades => 'Ver novedades';

  @override
  String admTituloConsultorio(int numero, String piso) {
    return 'Consultorio $numero - $piso';
  }

  @override
  String audImagenes(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad imágenes',
      one: '1 imagen',
    );
    return '$_temp0';
  }

  @override
  String get audSeRegistro => 'Se registró en el sistema';

  @override
  String get audCreoCuenta => 'Creó su cuenta de acceso';

  @override
  String get audActivoCuenta => 'Activó su cuenta';

  @override
  String get audCanceloReserva => 'Canceló una reserva';

  @override
  String get audEmitioOrden => 'Emitió una orden';

  @override
  String get audSuspendioTurno => 'Suspendió un turno';

  @override
  String get audRehabilitoTurno => 'Rehabilitó un turno';

  @override
  String get audDioDeBajaUsuario => 'Dio de baja un usuario';

  @override
  String get audReactivoUsuario => 'Reactivó un usuario';

  @override
  String get audConsumioPase => 'Consumió un pase';

  @override
  String get audUsoPase => 'Usó un pase en una reserva';

  @override
  String get audLiberoPase => 'Liberó un pase';

  @override
  String audAgregoImagenes(String imagenes) {
    return 'Agregó $imagenes a un anuncio';
  }

  @override
  String audQuitoImagenes(String imagenes) {
    return 'Quitó $imagenes de un anuncio';
  }

  @override
  String audCambioImagenes(int agregadas, int quitadas) {
    return 'Cambió las imágenes de un anuncio (agregó $agregadas, quitó $quitadas)';
  }

  @override
  String audPublicoConImagenes(String imagenes) {
    return 'Publicó un anuncio con $imagenes';
  }

  @override
  String audModificoAnuncioImagenes(String imagenes, int quitadas) {
    return 'Modificó un anuncio (agregó $imagenes, quitó $quitadas)';
  }

  @override
  String get audQuitoSuFoto => 'Quitó su foto de perfil';

  @override
  String get audCambioSuFoto => 'Cambió su foto de perfil';

  @override
  String get audQuitoFotoOtro => 'Quitó la foto de perfil de otro usuario';

  @override
  String get audCambioFotoOtro => 'Cambió la foto de perfil de otro usuario';

  @override
  String get audModificoSusDatos => 'Modificó sus datos';

  @override
  String get audModificoDatosOtro => 'Modificó datos de otro usuario';

  @override
  String get audCreo => 'Creó';

  @override
  String get audModifico => 'Modificó';

  @override
  String get audElimino => 'Eliminó';

  @override
  String audRegistroDe(String verbo, String tabla) {
    return '$verbo un registro de $tabla';
  }

  @override
  String audSistemaProceso(String proceso) {
    return 'Sistema · $proceso';
  }

  @override
  String audUsuarioEliminado(Object id) {
    return 'Usuario #$id (cuenta eliminada)';
  }

  @override
  String get audTurno => 'Turno';

  @override
  String get audReserva => 'Reserva';

  @override
  String get audConsulta => 'Consulta';

  @override
  String get audPase => 'Pase';

  @override
  String get audFotoPerfil => 'Foto de perfil';

  @override
  String get comunSi => 'Sí';

  @override
  String get comunNo => 'No';

  @override
  String get audCreoReserva => 'Creó una reserva';

  @override
  String get audModificoReserva => 'Modificó una reserva';

  @override
  String get audEliminoReserva => 'Eliminó una reserva';

  @override
  String get audRegistroConsulta => 'Registró una consulta';

  @override
  String get audModificoConsulta => 'Modificó una consulta';

  @override
  String get audEliminoConsulta => 'Eliminó una consulta';

  @override
  String get audOtorgoPase => 'Otorgó un pase';

  @override
  String get audModificoPase => 'Modificó un pase';

  @override
  String get audEliminoPase => 'Eliminó un pase';

  @override
  String get audAltaUsuario => 'Dio de alta un usuario';

  @override
  String get audModificoUsuario => 'Modificó datos de un usuario';

  @override
  String get audEliminoUsuario => 'Eliminó un usuario';

  @override
  String get audRegistroPaciente => 'Registró un paciente';

  @override
  String get audModificoPaciente => 'Modificó datos de un paciente';

  @override
  String get audEliminoPaciente => 'Eliminó un paciente';

  @override
  String get audRegistroMedico => 'Registró un médico';

  @override
  String get audModificoMedico => 'Modificó datos de un médico';

  @override
  String get audEliminoMedico => 'Eliminó un médico';

  @override
  String get audRegistroFuncionario => 'Registró un funcionario';

  @override
  String get audModificoFuncionario => 'Modificó datos de un funcionario';

  @override
  String get audEliminoFuncionario => 'Eliminó un funcionario';

  @override
  String get audRegistroAdministrador => 'Registró un administrador';

  @override
  String get audModificoAdministrador => 'Modificó datos de un administrador';

  @override
  String get audEliminoAdministrador => 'Eliminó un administrador';

  @override
  String get audCreoEspecialidad => 'Creó una especialidad';

  @override
  String get audModificoEspecialidad => 'Modificó una especialidad';

  @override
  String get audEliminoEspecialidad => 'Eliminó una especialidad';

  @override
  String get audAsignoEspecialidad => 'Asignó una especialidad a un médico';

  @override
  String get audModificoEspecialidadMedico =>
      'Modificó la especialidad de un médico';

  @override
  String get audQuitoEspecialidad => 'Quitó una especialidad a un médico';

  @override
  String get audCreoConsultorio => 'Creó un consultorio';

  @override
  String get audModificoConsultorio => 'Modificó un consultorio';

  @override
  String get audEliminoConsultorio => 'Eliminó un consultorio';

  @override
  String get audCreoTurno => 'Creó un turno';

  @override
  String get audModificoTurno => 'Modificó un turno';

  @override
  String get audEliminoTurno => 'Eliminó un turno';

  @override
  String get audPublicoAnuncio => 'Publicó un anuncio';

  @override
  String get audModificoAnuncio => 'Modificó un anuncio';

  @override
  String get audEliminoAnuncio => 'Eliminó un anuncio';

  @override
  String get audAgregoImagen => 'Agregó una imagen a un anuncio';

  @override
  String get audModificoImagen => 'Modificó una imagen de un anuncio';

  @override
  String get audQuitoImagen => 'Quitó una imagen de un anuncio';

  @override
  String get audAgregoAntecedente =>
      'Agregó una enfermedad o alergia a un paciente';

  @override
  String get audModificoAntecedente =>
      'Modificó una enfermedad o alergia de un paciente';

  @override
  String get audQuitoAntecedente =>
      'Quitó una enfermedad o alergia de un paciente';

  @override
  String get audEspecialidadMedico => 'Especialidad de médico';

  @override
  String get audAnuncio => 'Anuncio';

  @override
  String get audImagenAnuncio => 'Imagen de anuncio';

  @override
  String get audEnfermedadAlergia => 'Enfermedad o alergia';

  @override
  String get canAntelacion48 =>
      'Solo se puede cancelar con al menos 48 horas de antelación a la consulta.';

  @override
  String get canYaCancelada => 'La reserva ya fue cancelada.';

  @override
  String get canOrdenEmitida =>
      'La orden ya fue emitida y no puede cancelarse.';

  @override
  String get canExpiro =>
      'La reserva expiró por falta de presentación en término y no puede cancelarse.';

  @override
  String get canYaRealizada =>
      'La consulta ya se realizó y no se puede cancelar.';

  @override
  String get domConsultaMedica => 'Consulta médica';

  @override
  String get domNotificacion => 'Notificación';

  @override
  String get domPaseVigente => 'Vigente';

  @override
  String get domPaseVencido => 'Vencido';

  @override
  String get domPaseUtilizado => 'Utilizado';

  @override
  String get domReservado => 'Reservado';

  @override
  String get domCancelado => 'Cancelado';

  @override
  String get domEmitido => 'Emitido';

  @override
  String get domExpirado => 'Expirado';

  @override
  String get domCancelada => 'Cancelada';

  @override
  String get domEmitida => 'Emitida';

  @override
  String get domExpirada => 'Expirada';

  @override
  String get domDisponible => 'Disponible';

  @override
  String get domSuspendidoTemporal => 'Suspendido temporalmente';

  @override
  String get domSuspendidoPermanente => 'Suspendido permanentemente';

  @override
  String domHorarioRango(String horaInicioCorta, String horaFinCorta) {
    return '$horaInicioCorta a $horaFinCorta';
  }

  @override
  String get domFotoFormatos => 'JPG, PNG o WEBP · hasta 2 MB';

  @override
  String get domFotoObligatoria =>
      'La foto de perfil es obligatoria y no puede estar vacía.';

  @override
  String get domFotoPeso => 'La foto de perfil puede pesar hasta 2 MB.';

  @override
  String get domFotoTipo =>
      'La foto de perfil debe ser una imagen JPG, PNG o WEBP válida.';

  @override
  String get datSesionNoValidada => 'No se pudo validar la sesión.';

  @override
  String get datRecursoNoEncontrado => 'No se encontró el recurso solicitado.';

  @override
  String get datConflicto => 'La operación entra en conflicto.';

  @override
  String get datProblemaServidor => 'Ocurrió un problema del servidor.';

  @override
  String get datDatosInvalidos => 'Los datos enviados no son válidos.';

  @override
  String get datRegistroSinConfirmar =>
      'No pudimos confirmar el registro. Contacta a atención al usuario antes de volver a intentarlo.';

  @override
  String datRegistroCompletado(String nombre, String apellido, String correo) {
    return 'Registro completado para $nombre $apellido ($correo).';
  }

  @override
  String get datCuentaCreadaSinSesion =>
      'Tu cuenta se creó, pero no se pudo iniciar sesión. Inicia sesión con tu correo y contraseña.';

  @override
  String get datTuCorreo => 'tu correo';

  @override
  String get errErrorInterno => 'Error interno del servidor.';

  @override
  String get errSolicitudCamposInvalidos =>
      'La solicitud contiene campos inválidos.';

  @override
  String errCampoInvalido(String campo, String detalle) {
    return 'El campo \'$campo\': $detalle';
  }

  @override
  String get errJsonInvalido =>
      'El cuerpo de la solicitud no es un JSON válido.';

  @override
  String errParametroInvalido(String parametro) {
    return 'El valor del parámetro \'$parametro\' no es válido.';
  }

  @override
  String errParametroFaltante(String parametro) {
    return 'Falta el parámetro obligatorio \'$parametro\'.';
  }

  @override
  String errMetodoNoPermitido(String metodo) {
    return 'El método $metodo no está permitido para esta ruta.';
  }

  @override
  String get errArchivoDemasiadoGrande =>
      'Cada archivo puede pesar hasta 50 MB y el envío completo hasta 100 MB.';

  @override
  String get errTokenVencido => 'El token de sesión está vencido.';

  @override
  String get errTokenInvalido => 'El token de sesión no es válido.';

  @override
  String get errTokenRequerido => 'Se requiere un token Bearer válido.';

  @override
  String get errRolNoPermitido => 'El rol del token no permite esta operación.';

  @override
  String get errFallaAutenticacion =>
      'La validación de tokens de Supabase no está configurada (SUPABASE_URL).';

  @override
  String errFallaAlmacenamiento(String status) {
    return 'No fue posible guardar el archivo (HTTP $status).';
  }

  @override
  String errFallaCorreo(String status, String respuesta) {
    return 'Resend rechazó el correo (HTTP $status): $respuesta';
  }

  @override
  String errFallaPush(String codigo, String causa) {
    return 'El token FCM del dispositivo ya no sirve (código $codigo): $causa';
  }

  @override
  String get errCanalInvalido => 'El canal debe ser WEB o MOVIL.';

  @override
  String errPaginaInvalida(String maximo) {
    return 'La página debe ser no negativa y el tamaño debe estar entre 1 y $maximo.';
  }

  @override
  String get errOrdenInvalido => 'El orden debe ser ASC o DESC.';

  @override
  String get errTurnoNoCoincide =>
      'El turno del cuerpo debe coincidir con el turno de la ruta.';

  @override
  String get errCampoOrdenNoPermitido =>
      'El campo de ordenamiento no está permitido.';

  @override
  String get errCsvSoloAdministrador =>
      'Solo un administrador puede importar archivos CSV.';

  @override
  String get errCuentaNoActivada =>
      'La cuenta todavía no fue activada. Actívala desde el enlace enviado a tu correo.';

  @override
  String get errCredencialesInvalidas =>
      'El correo o la contraseña son incorrectos.';

  @override
  String get errCorreoYaRegistrado =>
      'El correo ya está asociado a una cuenta.';

  @override
  String get errCuentaYaActivada =>
      'La cuenta ya fue activada: no necesitas un enlace de activación nuevo.';

  @override
  String get errClaveIgualActual =>
      'La nueva contraseña debe ser distinta de la actual.';

  @override
  String get errClaveInsegura =>
      'La nueva contraseña no cumple los requisitos mínimos de seguridad.';

  @override
  String get errReautenticacionRequerida =>
      'Por seguridad, cierra sesión y vuelve a ingresar antes de cambiar la contraseña.';

  @override
  String get errSesionInvalida =>
      'La sesión ya no es válida. Vuelve a iniciar sesión.';

  @override
  String get errCredencialesObligatorias =>
      'El correo y la contraseña son obligatorios.';

  @override
  String get errCuentaDadaDeBaja =>
      'La cuenta fue dada de baja. Comunícate con la institución.';

  @override
  String get errCanalNoPermitido =>
      'La aplicación móvil es exclusiva para pacientes. Ingresa desde la web.';

  @override
  String get errSinSesionParaCerrar => 'No hay una sesión para cerrar.';

  @override
  String get errClavesObligatorias =>
      'La contraseña actual y la nueva son obligatorias.';

  @override
  String get errClaveActualIncorrecta => 'La contraseña actual es incorrecta.';

  @override
  String get errCorreoInvalido => 'Ingresa un correo electrónico válido.';

  @override
  String get errEnlaceRecuperacionInvalido =>
      'El enlace de recuperación es inválido.';

  @override
  String get errClaveNuevaObligatoria => 'La nueva contraseña es obligatoria.';

  @override
  String errClaveNuevaCorta(String minimo) {
    return 'La nueva contraseña debe tener al menos $minimo caracteres.';
  }

  @override
  String get errEnlaceActivacionInvalido =>
      'El enlace de activación es inválido.';

  @override
  String get errEnlaceSinCuenta =>
      'El enlace no corresponde a una cuenta del sistema.';

  @override
  String get errSesionCerrada => 'La sesión fue cerrada o ya no es válida.';

  @override
  String get errSesionCuentaInactiva =>
      'La sesión no corresponde a una cuenta activa.';

  @override
  String get errSesionSinDosPasos =>
      'La sesión no completó la verificación en dos pasos.';

  @override
  String get errSesionSinUsuario =>
      'La sesión no identifica un usuario válido.';

  @override
  String get errSesionPerfilNoAutorizado =>
      'La sesión no tiene un perfil autorizado para esta operación.';

  @override
  String get errSesionUsuarioInactivo =>
      'La sesión no corresponde a un usuario activo.';

  @override
  String get errUsuarioSesionInexistente =>
      'El usuario de la sesión no existe.';

  @override
  String get errAuditoriaTablaInvalida =>
      'La tabla debe ser un nombre en minúsculas, como usuario o reserva_orden.';

  @override
  String get errAuditoriaFilaSinTabla =>
      'Para filtrar por fila hay que indicar la tabla.';

  @override
  String get errAuditoriaUsuarioInvalido =>
      'El usuario debe ser un id positivo.';

  @override
  String get errAuditoriaFilaInvalida => 'La fila debe ser un id positivo.';

  @override
  String get errAccesosPacienteInvalido =>
      'El paciente debe ser un id positivo.';

  @override
  String get errFechasInvertidas =>
      'La fecha desde no puede ser posterior a la fecha hasta.';

  @override
  String errAuditoriaBusquedaLarga(String maximo) {
    return 'La búsqueda de usuario admite hasta $maximo caracteres.';
  }

  @override
  String get errAnuncioDatosObligatorios =>
      'Los datos del anuncio son obligatorios.';

  @override
  String errAnuncioInexistente(String id) {
    return 'No existe el anuncio $id.';
  }

  @override
  String get errAnuncioArchivoAjeno =>
      'Alguno de los archivos a eliminar no pertenece al anuncio.';

  @override
  String get errAnuncioSoloFuncionario =>
      'Solo un funcionario puede publicar, editar o eliminar anuncios.';

  @override
  String get errAnuncioTituloObligatorio =>
      'El título del anuncio es obligatorio.';

  @override
  String errAnuncioTituloLargo(String maximo) {
    return 'El título no puede superar los $maximo caracteres.';
  }

  @override
  String get errAnuncioVacio =>
      'El anuncio debe tener texto o al menos una imagen o video.';

  @override
  String errAnuncioDemasiadosArchivos(String maximo) {
    return 'El anuncio admite hasta $maximo archivos entre imágenes y videos.';
  }

  @override
  String get errAnuncioArchivoIlegible =>
      'No se pudo leer uno de los archivos.';

  @override
  String get errAnuncioImagenPesada => 'Cada imagen puede pesar hasta 5 MB.';

  @override
  String get errAnuncioVideoPesado => 'Cada video puede pesar hasta 50 MB.';

  @override
  String get errAnuncioFormatoInvalido =>
      'Las imágenes deben ser JPG, PNG o WEBP, y los videos MP4 o WEBM.';

  @override
  String get errEspecialidadDatosObligatorios =>
      'El request de alta de especialidad no puede ser nulo';

  @override
  String get errEspecialidadNombreObligatorio =>
      'El nombre de la especialidad es obligatorio';

  @override
  String get errEspecialidadNombreLargo =>
      'El nombre de la especialidad no puede superar los 100 caracteres';

  @override
  String errEspecialidadDuplicada(String nombre) {
    return 'Ya existe una especialidad con el nombre: $nombre';
  }

  @override
  String get errEspecialidadPaseObligatorio =>
      'La especialidad y el nuevo valor de pase previo son obligatorios.';

  @override
  String get errEspecialidadInexistente =>
      'La especialidad solicitada no existe.';

  @override
  String get errEspecialidadPaseSoloAdmin =>
      'Solo un administrador puede configurar el pase previo de una especialidad.';

  @override
  String get errPacienteDatosObligatorios =>
      'El request de alta de paciente no puede ser nulo';

  @override
  String errPacienteDuplicado(String cedula) {
    return 'Ya existe un paciente con la cédula: $cedula';
  }

  @override
  String get errCorreoDeOtroUsuario =>
      'El correo ya está asociado a otro usuario';

  @override
  String get errPacienteOCorreoDuplicado =>
      'Ya existe un paciente con esa cédula o un usuario con ese correo';

  @override
  String get errConsultorioDatosObligatorios =>
      'El request de alta de consultorio no puede ser nulo';

  @override
  String get errConsultorioNumeroInvalido =>
      'El número de consultorio debe ser un entero positivo';

  @override
  String get errConsultorioPisoNegativo =>
      'El piso del consultorio no puede ser negativo';

  @override
  String get errConsultorioUbicacionLarga =>
      'La ubicación no puede superar los 100 caracteres';

  @override
  String errConsultorioDuplicado(String numero, String piso) {
    return 'Ya existe un consultorio con el número $numero en el piso $piso';
  }

  @override
  String errContactoNombreLargo(String maximo) {
    return 'El nombre puede tener hasta $maximo caracteres.';
  }

  @override
  String errContactoMensajeLargo(String maximo) {
    return 'El mensaje puede tener hasta $maximo caracteres.';
  }

  @override
  String get errDemasiadosMensajes =>
      'Se enviaron demasiados mensajes. Inténtalo de nuevo más tarde.';

  @override
  String get errCsvObligatorio =>
      'El archivo CSV es obligatorio y no puede estar vacío.';

  @override
  String get errCsvExtension =>
      'El archivo seleccionado debe tener extensión .csv.';

  @override
  String get errCsvSinEncabezado => 'El archivo CSV no contiene encabezado.';

  @override
  String get errCsvCodificacion =>
      'El archivo CSV debe estar codificado en UTF-8.';

  @override
  String get errCsvIlegible => 'No se pudo leer el archivo CSV.';

  @override
  String errCsvEncabezadoInvalido(String columnas) {
    return 'El encabezado no coincide con el formato esperado: $columnas.';
  }

  @override
  String get errCsvComillas =>
      'El CSV contiene caracteres después de un campo entre comillas.';

  @override
  String get errDosPasosYaActiva =>
      'La verificación en dos pasos ya está activa.';

  @override
  String get errDosPasosNoActiva =>
      'La verificación en dos pasos no está activa.';

  @override
  String get errDemasiadosCodigos =>
      'Se enviaron demasiados códigos en la última hora. Espera un rato e inténtalo de nuevo.';

  @override
  String get errCodigoDosPasosFaltante =>
      'Ingresa el código de 6 dígitos que te enviamos por correo.';

  @override
  String get errCodigoDosPasosVencido =>
      'El código venció o ya no es válido. Pide uno nuevo.';

  @override
  String get errClaveFaltante => 'Ingresa tu contraseña.';

  @override
  String get errClaveIncorrecta => 'La contraseña es incorrecta.';

  @override
  String errAnioFueraDeRango(String minimo, String maximo) {
    return 'El año debe estar entre $minimo y $maximo.';
  }

  @override
  String get errFechasObligatorias =>
      'Las fechas desde y hasta son obligatorias.';

  @override
  String errPeriodoFueraDeRango(String minimo, String maximo) {
    return 'El período debe estar entre los años $minimo y $maximo.';
  }

  @override
  String get errCedulaNoValidada =>
      'No se pudo validar la cédula de identidad del paciente.';

  @override
  String get errReservaInexistente => 'La reserva indicada no existe.';

  @override
  String get errReservaDeOtroMedico =>
      'La reserva no corresponde a un turno del médico autenticado.';

  @override
  String get errReservaDeOtroPaciente =>
      'La reserva no corresponde al paciente indicado.';

  @override
  String get errConsultaSinOrden =>
      'Solo se registra la consulta de una reserva con la orden emitida en ventanilla.';

  @override
  String get errConsultaNoRealizada =>
      'La consulta de esa reserva todavía no se realizó.';

  @override
  String get errConsultaOtroDia =>
      'La consulta solo se puede registrar el mismo día de la reserva.';

  @override
  String get errConsultaYaRegistrada =>
      'La reserva ya tiene una consulta registrada.';

  @override
  String get errPasesVacios => 'Agrega al menos un pase.';

  @override
  String get errPacienteConsultaInactivo =>
      'El paciente de la consulta no está activo.';

  @override
  String get errConsultaIdObligatorio =>
      'El identificador de la consulta es obligatorio.';

  @override
  String get errConsultaInexistente => 'La consulta no existe.';

  @override
  String get errSoloMedico =>
      'Solo un médico autenticado puede realizar esta operación.';

  @override
  String get errSesionSinMedico => 'La sesión no identifica un médico válido.';

  @override
  String get errSesionMedicoInactivo =>
      'La sesión no corresponde a un médico activo.';

  @override
  String get errConsultaDatosObligatorios =>
      'La cédula, la reserva, el motivo, el diagnóstico, el tratamiento y las instrucciones de seguimiento son obligatorios.';

  @override
  String errConsultaCampoLargo(String maximo) {
    return 'Cada campo de la consulta admite como máximo $maximo caracteres.';
  }

  @override
  String get errAntecedentesDemasiados =>
      'Demasiados cambios en las enfermedades o alergias del paciente.';

  @override
  String get errAntecedenteVacio =>
      'El nombre de una enfermedad o alergia no puede estar vacío.';

  @override
  String errAntecedenteLargo(String maximo) {
    return 'El nombre de una enfermedad o alergia admite como máximo $maximo caracteres.';
  }

  @override
  String get errPacienteIdObligatorio =>
      'El identificador del paciente es obligatorio.';

  @override
  String get errHistoriaDeOtroMedico =>
      'Solo puedes consultar la historia clínica de tus pacientes.';

  @override
  String get errNotificacionInexistente => 'La notificación no existe.';

  @override
  String get errPacienteANotificarInexistente =>
      'El paciente a notificar no existe.';

  @override
  String errPaseFueraDePlazo(String dias) {
    return 'Solo se pueden otorgar pases hasta $dias días después de la consulta.';
  }

  @override
  String get errPaseSinEspecialidad => 'Indica la especialidad de cada pase.';

  @override
  String errPaseNoRequerido(String especialidad) {
    return 'La especialidad $especialidad no requiere pase.';
  }

  @override
  String errPaseDuplicado(String especialidad) {
    return 'Hay más de un pase para la especialidad $especialidad.';
  }

  @override
  String get errPaseVigenciaObligatoria =>
      'La vigencia del pase es obligatoria.';

  @override
  String errPaseVigenciaInvalida(String minimo, String maximo) {
    return 'La vigencia del pase debe ser de $minimo a $maximo meses.';
  }

  @override
  String get errPaseSinConsulta =>
      'Para otorgar un pase, el paciente debe tener una consulta registrada contigo.';

  @override
  String get errPaseSoloMedico =>
      'Solo un médico autenticado puede otorgar pases.';

  @override
  String get errPaseCedulaEspecialidadObligatorias =>
      'La cédula del paciente y la especialidad son obligatorias.';

  @override
  String errSoloPaciente(String accion) {
    return 'Solo un paciente autenticado puede $accion.';
  }

  @override
  String get errSesionSinPaciente =>
      'La sesión no identifica un paciente válido.';

  @override
  String errSoloPacienteActivo(String accion) {
    return 'Solo un paciente con cuenta activa puede $accion.';
  }

  @override
  String get errReservaDatosObligatorios =>
      'El turno, la fecha y la hora son obligatorios.';

  @override
  String get errTurnoInexistente => 'El turno solicitado no existe.';

  @override
  String get errTurnoIncompleto =>
      'El turno no tiene médico y especialidad configurados.';

  @override
  String get errEspecialidadTurnoInexistente =>
      'La especialidad del turno ya no existe.';

  @override
  String get errReservaDuplicada =>
      'Ya tienes una reserva para ese turno en esa fecha.';

  @override
  String get errTurnoSinCupos =>
      'El turno no tiene cupos disponibles para esa fecha.';

  @override
  String get errHoraFueraDeGrilla =>
      'La hora indicada no corresponde a la grilla del turno.';

  @override
  String get errHoraNoDisponible =>
      'La hora seleccionada ya no está disponible para esa fecha.';

  @override
  String get errPaseRequerido =>
      'La especialidad requiere un pase habilitado y vigente.';

  @override
  String get errTurnoHoyCerrado =>
      'El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla.';

  @override
  String get errTurnoNoDisponibleFecha =>
      'El turno no está disponible para la fecha indicada.';

  @override
  String get errReservaIdObligatorio =>
      'El identificador de la reserva es obligatorio.';

  @override
  String get errReservaExpiradaNoCancelable =>
      'La reserva expiró por falta de presentación en término y no puede cancelarse.';

  @override
  String get errCancelacionFueraDePlazo =>
      'Solo se puede cancelar con al menos 48 horas de antelación a la consulta.';

  @override
  String get errOrdenIdObligatorio =>
      'El identificador de orden es obligatorio.';

  @override
  String get errOrdenInexistente =>
      'El identificador no corresponde a una orden válida.';

  @override
  String get errOrdenOtroDia =>
      'La orden no corresponde al día de hoy y no puede emitirse.';

  @override
  String get errReservaExpirada =>
      'La reserva expiró: no se presentó al menos 15 minutos antes de la consulta.';

  @override
  String get errOrdenYaEmitida =>
      'La orden ya fue emitida o la reserva fue cancelada.';

  @override
  String get errOrdenTurnoInvalido =>
      'La reserva no tiene un turno válido para emitir la orden.';

  @override
  String get errOrdenFueraDePlazo =>
      'La orden no puede emitirse: debe presentarse al menos 15 minutos antes de la consulta.';

  @override
  String get errOrdenPaseInexistente =>
      'El pase asociado a la reserva ya no existe.';

  @override
  String get errOrdenPaseNoDisponible =>
      'El pase asociado ya no está disponible para esta orden.';

  @override
  String get errSoloFuncionario =>
      'Solo un funcionario autenticado puede emitir órdenes.';

  @override
  String get errSesionSinFuncionario =>
      'La sesión no identifica un funcionario válido.';

  @override
  String get errSoloFuncionarioActivo =>
      'Solo un funcionario activo puede emitir órdenes.';

  @override
  String get errConsultorioInexistente =>
      'El consultorio seleccionado no existe.';

  @override
  String get errEspecialidadNoAsignada =>
      'La especialidad no está asignada al médico seleccionado.';

  @override
  String get errConsultorioOcupado =>
      'El consultorio ya está ocupado en ese día y horario.';

  @override
  String get errMedicoOcupado =>
      'El médico ya tiene un turno asignado en ese día y horario.';

  @override
  String get errSuspensionTipoObligatorio =>
      'El tipo de suspensión es obligatorio.';

  @override
  String get errSuspensionDatosObligatorios =>
      'Turno, tipo, fecha confirmada y huella de reservas de la previsualización son obligatorios.';

  @override
  String get errSuspensionReservasCambiaron =>
      'Las reservas cambiaron desde la previsualización. Vuelve a previsualizar la suspensión.';

  @override
  String get errSuspensionFechaNoCoincide =>
      'La fecha confirmada no coincide con la fecha de vigencia calculada para las reservas actuales.';

  @override
  String get errTurnoYaHabilitado =>
      'El turno ya está habilitado: solo se pueden habilitar turnos suspendidos.';

  @override
  String get errHorarioInvertido =>
      'La hora de inicio debe ser anterior a la hora de fin.';

  @override
  String get errConsultorioIdObligatorio =>
      'El identificador del consultorio es obligatorio.';

  @override
  String get errTurnosVacios => 'Indica al menos un turno.';

  @override
  String errDemasiadosTurnos(String maximo) {
    return 'Se pueden consultar hasta $maximo turnos por vez.';
  }

  @override
  String errAgendaDemasiadosDias(String maximo) {
    return 'La agenda abarca como máximo $maximo días.';
  }

  @override
  String get errPacientesTurnoNoAutorizado =>
      'Solo médicos y funcionarios pueden consultar pacientes del turno.';

  @override
  String get errFechaObligatoria => 'La fecha es obligatoria.';

  @override
  String get errPacientesTurnoOtroMedico =>
      'Solo el médico asignado al turno puede consultar sus pacientes.';

  @override
  String get errTurnoDatosObligatorios =>
      'Todos los datos del turno son obligatorios.';

  @override
  String get errTurnoHorasInvalidas =>
      'Las horas del turno deben caer en punto o y media (00 o 30 minutos).';

  @override
  String get errRangoReservasInvalido =>
      'El rango de cantidad de reservas no es válido.';

  @override
  String get errMedicoInexistente => 'El médico seleccionado no existe.';

  @override
  String get errMedicoInactivo =>
      'El usuario seleccionado no es un médico activo.';

  @override
  String get errPerfilDatosObligatorios =>
      'Los datos de perfil no pueden ser nulos.';

  @override
  String get errPerfilAjeno => 'Solo puedes editar tu propio perfil.';

  @override
  String errTelefonoLargo(String maximo) {
    return 'El teléfono no puede superar los $maximo caracteres.';
  }

  @override
  String errDomicilioLargo(String maximo) {
    return 'El domicilio no puede superar los $maximo caracteres.';
  }

  @override
  String get errPreferenciaSoloPacientes =>
      'La preferencia de notificaciones solo corresponde a pacientes.';

  @override
  String get errRegistroDatosObligatorios =>
      'Los datos de registro son obligatorios.';

  @override
  String get errCedulaNoEnPadron =>
      'La cédula no corresponde a un paciente del padrón.';

  @override
  String get errPacienteYaRegistrado =>
      'El paciente ya tiene una cuenta registrada.';

  @override
  String get errCedulaOCorreoRegistrado =>
      'La cédula o el correo ya tienen una cuenta registrada.';

  @override
  String get errCedulaInvalida => 'La cédula debe contener 7 u 8 dígitos.';

  @override
  String get errClaveObligatoria => 'La contraseña es obligatoria.';

  @override
  String get errClaveCorta =>
      'La contraseña debe contener al menos 8 caracteres.';

  @override
  String get errAltaDatosObligatorios => 'Los datos de alta son obligatorios.';

  @override
  String get errPerfilObligatorio => 'El perfil es obligatorio.';

  @override
  String get errAltaPacientePorPadron =>
      'El alta de pacientes se realiza por el padrón de pacientes.';

  @override
  String get errNombreObligatorio => 'El nombre es obligatorio.';

  @override
  String get errApellidoObligatorio => 'El apellido es obligatorio.';

  @override
  String errCorreoFueraDeDominio(String dominio) {
    return 'El correo debe pertenecer al dominio institucional $dominio';
  }

  @override
  String get errEspecialidadObligatoriaMedico =>
      'La especialidad es obligatoria para el perfil médico.';

  @override
  String get errUsuarioCedulaDuplicada =>
      'Ya existe un usuario con la cédula indicada para ese perfil.';

  @override
  String get errUsuarioCorreoDuplicado =>
      'Ya existe un usuario con el correo indicado.';

  @override
  String get errUsuarioIdObligatorio => 'El ID de usuario es obligatorio.';

  @override
  String get errUsuarioInexistente => 'El usuario no existe.';

  @override
  String get errPacienteActivacionPorSitio =>
      'Los pacientes no se activan por enlace: completan su registro desde el sitio.';

  @override
  String get errCuentaYaActiva => 'La cuenta ya está activa.';

  @override
  String get errCuentaSinAutenticacion =>
      'La cuenta no tiene usuario en el servicio de autenticación: debe darse de baja y volver a darse de alta.';

  @override
  String get errBajaPropia => 'No puedes darte de baja a ti mismo.';

  @override
  String get errFotoObligatoria =>
      'La foto de perfil es obligatoria y no puede estar vacía.';

  @override
  String get errFotoPesada => 'La foto de perfil puede pesar hasta 2 MB.';

  @override
  String get errFotoIlegible => 'No se pudo leer la foto de perfil.';

  @override
  String get errFotoFormato =>
      'La foto de perfil debe ser una imagen JPG, PNG o WEBP válida.';

  @override
  String get errFotoTipoNoCoincide =>
      'El tipo declarado de la foto no coincide con su contenido real.';

  @override
  String get datSinConexion => 'No se pudo conectar con el servidor.';

  @override
  String get errPrivacidadNoAceptada =>
      'Para registrarte debes aceptar la política de privacidad.';

  @override
  String get privTitulo => 'Política de privacidad';

  @override
  String privVigenteDesde(String fecha) {
    return 'Vigente desde el $fecha';
  }

  @override
  String get privAceptoLa => 'Leí y acepto la';

  @override
  String get privEnlace => 'política de privacidad';

  @override
  String get privDebesAceptar =>
      'Para crear tu cuenta debes aceptar la política de privacidad.';

  @override
  String get privAvisoTitulo => 'Política de privacidad';

  @override
  String get privAvisoTexto =>
      'Para seguir usando MediSync necesitamos que leas y aceptes nuestra política de privacidad. Explica qué datos tuyos guardamos, quién puede verlos y cuáles son tus derechos.';

  @override
  String get privLeer => 'Leer la política';

  @override
  String get privAcepto => 'Acepto';

  @override
  String get privErrorAceptar =>
      'No se pudo guardar tu aceptación. Intenta de nuevo.';

  @override
  String get privIntro =>
      'Esta política explica cómo se tratan tus datos personales en MediSync, según la Ley 18.331 de Protección de Datos Personales y la Ley 18.335 de Derechos de los Pacientes de Uruguay.';

  @override
  String get privSecResponsableTitulo => '1. Quién es responsable de tus datos';

  @override
  String get privSecResponsableTexto =>
      'La institución de salud que te atiende es la responsable de tus datos. MediSync es el sistema con el que gestiona tus reservas, turnos e historia clínica. Puedes comunicarte con la institución desde el formulario de Contacto.';

  @override
  String get privSecDatosTitulo => '2. Qué datos guardamos';

  @override
  String get privSecDatosTexto =>
      '• Identificación y contacto: cédula, nombre, correo, teléfono, domicilio, género, fecha de nacimiento y foto de perfil.\n• Tu agenda: reservas, turnos, órdenes y pases.\n• Tu historia clínica: motivo de cada consulta, diagnóstico, tratamiento, indicaciones, enfermedades y alergias. Son datos de salud, que la ley considera sensibles.\n• Datos de seguridad: sesiones, códigos de verificación y el identificador de tu dispositivo para las notificaciones.';

  @override
  String get privSecFinesTitulo => '3. Para qué los usamos';

  @override
  String get privSecFinesTexto =>
      'Para atenderte: agendar tus consultas, emitir tus órdenes y llevar tu historia clínica. También para avisarte de tus consultas y pases, proteger tu cuenta y elaborar estadísticas internas que no te identifican. No usamos tus datos para publicidad ni los vendemos.';

  @override
  String get privSecAccesoTitulo => '4. Quién puede verlos';

  @override
  String get privSecAccesoTexto =>
      '• Tú ves todos tus datos y tu historia clínica.\n• Un médico solo ve tu historia clínica si tienes o tuviste una reserva con él.\n• Los funcionarios gestionan turnos y órdenes y no ven tu historia clínica.\n• Los administradores gestionan el sistema y no ven tu historia clínica.\nQueda registrado cada vez que alguien que no eres tú consulta tu historia clínica.';

  @override
  String get privSecExteriorTitulo =>
      '5. Servicios que usamos y datos fuera de Uruguay';

  @override
  String get privSecExteriorTexto =>
      'Para funcionar, MediSync usa estos servicios, todos en Estados Unidos: Supabase (base de datos y cuentas), Render (servidor), Resend (correos), Firebase de Google (notificaciones en el celular) y GitHub (copias de seguridad cifradas). Al aceptar esta política autorizas que tus datos se guarden y procesen en esos servicios, con las garantías que exige la ley uruguaya.';

  @override
  String get privSecConservacionTitulo => '6. Cuánto tiempo los conservamos';

  @override
  String get privSecConservacionTexto =>
      'La historia clínica se conserva aunque des de baja tu cuenta, porque la normativa de salud obliga a conservarla. El resto de tus datos se mantiene mientras tengas cuenta en la institución.';

  @override
  String get privSecDerechosTitulo => '7. Tus derechos';

  @override
  String get privSecDerechosTexto =>
      'Puedes pedir acceso, rectificación, actualización o supresión de tus datos. Tu historia clínica la ves siempre desde la app, y tu teléfono, domicilio y género los editas en tu perfil. Para todo lo demás escribe por el formulario de Contacto: la institución tiene cinco días hábiles para responder. La historia clínica no se puede suprimir, por la obligación de conservarla. Si no quedas conforme, puedes reclamar ante la Unidad Reguladora y de Control de Datos Personales (URCDP).';

  @override
  String get privSecSeguridadTitulo => '8. Cómo protegemos tus datos';

  @override
  String get privSecSeguridadTexto =>
      'Tu contraseña se guarda cifrada y nadie puede verla. Puedes activar la verificación en dos pasos. Toda la comunicación viaja cifrada, la base de datos no es accesible desde Internet y las copias de seguridad se guardan cifradas.';

  @override
  String get privSecCambiosTitulo => '9. Cambios en esta política';

  @override
  String get privSecCambiosTexto =>
      'Si la política cambia, te pediremos que vuelvas a leerla y aceptarla la próxima vez que ingreses.';

  @override
  String get privSecConsentimientoTitulo => '10. Tu consentimiento';

  @override
  String get privSecConsentimientoTexto =>
      'Al aceptar das tu consentimiento expreso para que la institución trate tus datos, incluidos los de salud, con los fines descritos en esta política.';

  @override
  String get admAuditoriaCambios => 'Cambios';

  @override
  String get admAuditoriaAccesos => 'Accesos a historias clínicas';

  @override
  String get admAccesosExplicacion =>
      'Cada vez que un médico o funcionario abre una historia clínica, sus enfermedades y alergias o el detalle de una consulta, queda registrado, incluso si el sistema se lo negó. Las lecturas del propio paciente no se registran.';

  @override
  String get admAccesosCedula => 'Cédula del paciente';

  @override
  String get admAccesosCedulaAyuda => '7 u 8 dígitos, sin puntos ni guion';

  @override
  String get admAccesosResultado => 'Resultado';

  @override
  String get admAccesosPermitidos => 'Permitidos';

  @override
  String get admAccesosDenegados => 'Denegados';

  @override
  String admAccesosCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad accesos registrados',
      one: '1 acceso registrado',
    );
    return '$_temp0';
  }

  @override
  String get admSinAccesos => 'Todavía no hay accesos registrados.';

  @override
  String get admSinAccesosFiltros => 'No hay accesos con estos filtros.';

  @override
  String get accesoPermitido => 'Permitido';

  @override
  String get accesoDenegado => 'Denegado';

  @override
  String get accesoRecursoHistoria => 'Historia clínica';

  @override
  String get accesoRecursoAntecedentes => 'Enfermedades y alergias';

  @override
  String accesoRecursoConsulta(int id) {
    return 'Consulta n.º $id';
  }

  @override
  String accesoUsuarioEliminado(int id) {
    return 'Usuario eliminado (id $id)';
  }

  @override
  String get accesoPacienteDesconocido => 'Paciente desconocido';

  @override
  String get pacQuienVioMiHistoria => 'Quién vio mi historia clínica';

  @override
  String get pacQuienVioExplicacion =>
      'Médicos y funcionarios que abrieron tu historia clínica, tus enfermedades y alergias o el detalle de una consulta.';

  @override
  String get pacSinAccesos => 'Nadie más consultó tu historia clínica todavía.';
}
