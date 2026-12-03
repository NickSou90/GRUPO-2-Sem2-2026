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
}
