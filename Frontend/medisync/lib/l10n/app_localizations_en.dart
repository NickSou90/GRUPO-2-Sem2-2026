// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get idiomaAutomatico => 'Automatic (device language)';

  @override
  String get idiomaNoGuardado => 'The language could not be saved.';

  @override
  String get temaCambiarAClaro => 'Switch to light mode';

  @override
  String get temaCambiarAOscuro => 'Switch to dark mode';

  @override
  String get temaModoOscuro => 'Dark mode';

  @override
  String get temaModoClaro => 'Light mode';

  @override
  String get temaNoGuardado => 'The color mode could not be saved.';

  @override
  String get temaNoCargado => 'The color preference could not be loaded.';

  @override
  String get preferenciasTitulo => 'Preferences';

  @override
  String get preferenciasDescripcion =>
      'Choose which notifications you get, how the app looks and which language it uses.';

  @override
  String get preferenciasNotificaciones => 'Notifications';

  @override
  String get preferenciasCargando => 'Loading preferences';

  @override
  String get preferenciasApariencia => 'Appearance';

  @override
  String get preferenciasModoOscuroAyuda =>
      'Shows the app in dark colors, easier on the eyes in low light.';

  @override
  String get preferenciasIdioma => 'Language';

  @override
  String get preferenciasIdiomaApp => 'App language';

  @override
  String get preferenciasIdiomaAyuda =>
      'Menus, screens and messages. Automatic uses the device language.';

  @override
  String get comunCorreoElectronico => 'Email';

  @override
  String get comunContrasena => 'Password';

  @override
  String get comunMostrarContrasena => 'Show password';

  @override
  String get comunOcultarContrasena => 'Hide password';

  @override
  String get comunVerificacionDosPasos => 'Two-step verification';

  @override
  String get comunVolver => 'Back';

  @override
  String get comunNombre => 'Name';

  @override
  String get comunEnviar => 'Send';

  @override
  String get loginTitulo => 'Welcome';

  @override
  String get loginAccion => 'Sign in';

  @override
  String get loginSubtitulo => 'Enter your details to sign in';

  @override
  String get loginPlaceholderCorreo => 'yourname@domain.com';

  @override
  String get loginOlvidePassword => 'Forgot your password?';

  @override
  String get loginIngresar => 'Sign in';

  @override
  String get loginPieRegistro => 'Don\'t have an account yet?';

  @override
  String get loginAccionRegistro => 'Sign up';

  @override
  String get loginValidacionCorreo => 'Enter a valid email.';

  @override
  String get loginValidacionClave => 'Enter a password.';

  @override
  String get loginBannerValidacion =>
      'Enter your email and password to continue.';

  @override
  String get loginErrorServidor => 'Signing in is not possible right now.';

  @override
  String get loginPerfilNoPermitido =>
      'The mobile app is for patients only. To sign in with this user, use the web version.';

  @override
  String loginExplicacionCodigo(String correo) {
    return 'We sent a 6-digit code to $correo. It expires in 10 minutes.';
  }

  @override
  String get loginEtiquetaCodigo => 'Code';

  @override
  String get loginVerificar => 'Verify';

  @override
  String get loginReenviarCodigo => 'Resend code';

  @override
  String get loginValidacionCodigo => 'Enter the 6-digit code we emailed you.';

  @override
  String get loginCodigoReenviado => 'We sent you a new code.';

  @override
  String get contactoTitulo => 'Get in touch with us!';

  @override
  String get contactoSubtitulo =>
      'Leave us your question and we\'ll get back to you shortly.';

  @override
  String get contactoRotuloDireccion => 'ADDRESS';

  @override
  String get contactoRotuloTelefonos => 'PHONES';

  @override
  String get contactoRotuloCorreo => 'EMAIL';

  @override
  String get contactoCampoMensaje => 'Comment or message';

  @override
  String get contactoAyudaNombre => 'Your first and last name';

  @override
  String get contactoAyudaCorreo => 'name@example.com';

  @override
  String get contactoAyudaMensaje => 'Tell us how we can help';

  @override
  String get contactoErrorNombre => 'Enter your name';

  @override
  String get contactoErrorCorreoVacio => 'Enter your email';

  @override
  String get contactoErrorCorreoInvalido => 'Enter a valid email';

  @override
  String get contactoErrorMensaje => 'Write your comment or message';

  @override
  String get contactoEnvioExitoso =>
      'Thank you! We received your message and sent a confirmation to your email.';

  @override
  String get contactoEnvioFallido =>
      'We couldn\'t send your message. Please try again.';

  @override
  String get inicioTitulo => 'Smart, connected healthcare management';

  @override
  String get inicioDescripcion =>
      'We bring patient care and clinical workflows together for modern clinics and hospitals. Join the leading platform.';

  @override
  String get inicioAntetituloNovedades => 'Published news';

  @override
  String get inicioTituloNovedades => 'Latest news';

  @override
  String get inicioHistoriasClinicas => 'Medical records';

  @override
  String get inicioReservarConsultas => 'Book appointments';

  @override
  String get inicioTelemedicina => 'Telemedicine';

  @override
  String get comunCerrar => 'Close';

  @override
  String get comunCancelar => 'Cancel';

  @override
  String get comunIrAlInicio => 'Go to home';

  @override
  String get comunLogoMediSync => 'MediSync logo';

  @override
  String get comunCompletaTodosLosCampos => 'Fill in all the fields.';

  @override
  String get loginPrimeraVez => 'First time?';

  @override
  String get loginCrearCuenta => 'Create account';

  @override
  String get loginAccesoRapido => 'Quick test access:';

  @override
  String get claveNuevaEtiqueta => 'New password';

  @override
  String get claveNuevaPlaceholder => 'Enter the new password';

  @override
  String get claveNuevaConfirmarEtiqueta => 'Confirm new password';

  @override
  String get claveNuevaConfirmarPlaceholder => 'Repeat the new password';

  @override
  String claveAyudaMinimo(int largo) {
    return 'At least $largo characters.';
  }

  @override
  String claveNuevaMuyCorta(int largo) {
    return 'The new password must be at least $largo characters long.';
  }

  @override
  String claveMuyCorta(int largo) {
    return 'The password must be at least $largo characters long.';
  }

  @override
  String get claveNuevaNoCoincide =>
      'The confirmation does not match the new password.';

  @override
  String get claveNoCoincide => 'The confirmation does not match the password.';

  @override
  String get recuperarTitulo => 'Recover password';

  @override
  String get recuperarSubtitulo =>
      'Enter your account email and we\'ll send you a link to set a new password.';

  @override
  String get recuperarEnlaceEnviado =>
      'If the email belongs to a registered account, we sent you a link to reset the password. Check your inbox and your spam folder.';

  @override
  String get recuperarVolverALogin => 'Back to sign in';

  @override
  String get recuperarEnviarEnlace => 'Send link';

  @override
  String get recuperarErrorCorreo => 'Enter a valid email.';

  @override
  String get restablecerTitulo => 'Reset password';

  @override
  String get restablecerSubtitulo =>
      'Set the new password for your account. For security, all open sessions will be closed.';

  @override
  String get restablecerExito =>
      'Your password was reset. You can now sign in with the new password.';

  @override
  String get restablecerEnlaceInvalido =>
      'The recovery link is invalid. Request a new one from \"Forgot your password?\".';

  @override
  String get activarTitulo => 'Activate account';

  @override
  String get activarSubtitulo =>
      'You\'ve been registered in MediSync. Set the password you\'ll use to sign in.';

  @override
  String get activarExito =>
      'Your account is active. You can now sign in with your email and the password you set.';

  @override
  String get activarEnlaceInvalido =>
      'The activation link is invalid. Ask the administrator to send you a new one.';

  @override
  String get activarPlaceholderClave => 'Enter your password';

  @override
  String get activarConfirmarEtiqueta => 'Confirm password';

  @override
  String get activarConfirmarPlaceholder => 'Repeat the password';

  @override
  String get comunGuardar => 'Save';

  @override
  String get comunGuardarCambios => 'Save changes';

  @override
  String get comunReintentar => 'Retry';

  @override
  String get comunEliminar => 'Delete';

  @override
  String get comunOpcional => 'Optional';

  @override
  String get comunSinEspecificar => 'Not specified';

  @override
  String get comunApellido => 'Last name';

  @override
  String get comunTelefono => 'Phone';

  @override
  String get comunGenero => 'Gender';

  @override
  String get comunDomicilio => 'Address';

  @override
  String get comunSeleccionaOpcion => 'Select an option';

  @override
  String get comunIngresaTuContrasena => 'Enter your password.';

  @override
  String get comunTuContrasenaActual => 'Your current password';

  @override
  String get comunSesionNoIniciada =>
      'There is no active session. Please sign in again.';

  @override
  String get rolPaciente => 'Patient';

  @override
  String get rolMedico => 'Doctor';

  @override
  String get rolFuncionario => 'Staff';

  @override
  String get rolAdministrador => 'Administrator';

  @override
  String get claveCambiar => 'Change password';

  @override
  String get claveActualEtiqueta => 'Current password';

  @override
  String get claveActualPlaceholder => 'Enter your current password';

  @override
  String claveAyudaMinimoDistinta(int largo) {
    return 'At least $largo characters, different from the current one.';
  }

  @override
  String get claveNuevaIgualActual =>
      'The new password must be different from the current one.';

  @override
  String get claveActualizada => 'Your password was updated.';

  @override
  String get dosPasosEtiqueta => 'Code by email';

  @override
  String get dosPasosAyuda =>
      'When you sign in, we\'ll ask for a code we send to your email.';

  @override
  String get dosPasosActivarTitulo => 'Turn on two-step verification';

  @override
  String get dosPasosDesactivarTitulo => 'Turn off two-step verification';

  @override
  String get dosPasosActivarExplicacion =>
      'Confirm your password. We\'ll send a code to your email to check that it arrives.';

  @override
  String get dosPasosDesactivarExplicacion =>
      'Confirm your password. You won\'t be asked for the code when you sign in.';

  @override
  String get dosPasosActivar => 'Turn on';

  @override
  String get dosPasosDesactivar => 'Turn off';

  @override
  String get dosPasosEnviarCodigo => 'Send code';

  @override
  String get dosPasosActivada =>
      'Two-step verification is on. Next time you sign in we\'ll ask for a code.';

  @override
  String get dosPasosDesactivada => 'Two-step verification is off.';

  @override
  String get fotoSubida => 'Your profile photo was updated.';

  @override
  String get fotoEliminada => 'Your profile photo was deleted.';

  @override
  String fotoNoSeLeyo(String archivo) {
    return 'Could not read \"$archivo\".';
  }

  @override
  String get fotoSelectorFallo => 'Could not open the image picker.';

  @override
  String fotoSelectorFalloDetalle(String detalle) {
    return 'Could not open the image picker: $detalle.';
  }

  @override
  String get fotoEliminarPregunta => 'Delete the profile photo?';

  @override
  String get fotoEliminarExplicacion => 'Your initials will be shown instead.';

  @override
  String get fotoSubiendo => 'Uploading…';

  @override
  String get fotoCambiar => 'Change photo';

  @override
  String get fotoSubir => 'Upload photo';

  @override
  String get fotoEliminando => 'Deleting…';

  @override
  String get fotoDePerfil => 'Profile photo';

  @override
  String get fotoSinFoto => 'No profile photo';

  @override
  String get fotoProcesando => 'Processing photo';

  @override
  String get perfilTitulo => 'My profile';

  @override
  String get perfilDescripcion => 'View and update your personal details.';

  @override
  String get perfilCargando => 'Loading profile';

  @override
  String get perfilErrorCarga => 'The profile could not be loaded.';

  @override
  String get perfilDatosCuenta => 'Account details';

  @override
  String get perfilDatosCuentaAyuda =>
      'These details are managed by the institution and can\'t be edited.';

  @override
  String get perfilTipoUsuario => 'User type';

  @override
  String get perfilDatosContacto => 'Contact details';

  @override
  String get perfilModificar => 'Edit information';

  @override
  String get perfilTelefonoEjemplo => 'E.g. 099 123 456';

  @override
  String get perfilDomicilioEjemplo => 'Street, number, apartment, city';

  @override
  String get perfilGuardado => 'Your profile details were saved.';

  @override
  String perfilTelefonoLargo(int largo) {
    return 'The phone can\'t be longer than $largo characters.';
  }

  @override
  String perfilDomicilioLargo(int largo) {
    return 'The address can\'t be longer than $largo characters.';
  }

  @override
  String get correoAvisosTitulo => 'Get notifications by email';

  @override
  String get correoAvisosAyuda =>
      'Notices about available appointments, referrals and reminders. Sign-in and account recovery emails will still arrive.';

  @override
  String get generoMasculino => 'Male';

  @override
  String get generoFemenino => 'Female';

  @override
  String get generoOtro => 'Other';

  @override
  String get comunProximamente => 'Coming soon';

  @override
  String get comunSesionNoActiva => 'There is no active session.';

  @override
  String get novedadesTitulo => 'News';

  @override
  String get novedadesSubtitulo => 'News from the institution.';

  @override
  String get novedadesVacio => 'There is no institutional news available.';

  @override
  String get novedadesLeerMas => 'Read more';

  @override
  String get novedadesMesesCortos =>
      'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec';

  @override
  String novedadesFechaCorta(int dia, String mes, int anio) {
    return '$mes $dia, $anio';
  }

  @override
  String get novedadesSoloFuncionarioPublica =>
      'Only staff members can publish announcements.';

  @override
  String get novedadesSinSesionPublicar =>
      'There is no active session to publish.';

  @override
  String get novedadesSoloFuncionarioEdita =>
      'Only staff members can edit or delete announcements.';

  @override
  String get carruselImagenFallo =>
      'An image for this news item could not be loaded.';

  @override
  String carruselArchivoDe(int actual, int total) {
    return 'File $actual of $total';
  }

  @override
  String get carruselAnterior => 'Previous image';

  @override
  String get carruselSiguiente => 'Next image';

  @override
  String get carruselVideoFallo => 'The video could not be played.';

  @override
  String get carruselPausar => 'Pause video';

  @override
  String get carruselReproducir => 'Play video';

  @override
  String get carruselActivarSonido => 'Unmute';

  @override
  String get carruselSilenciar => 'Mute';

  @override
  String carruselIrAArchivo(int numero) {
    return 'Go to file $numero';
  }

  @override
  String get cuentaSeguridad => 'Security';

  @override
  String get cuentaSeguridadDescripcion =>
      'Manage your password and two-step verification.';

  @override
  String get cuentaContrasenaAyuda =>
      'Use a password you don\'t use on other sites and don\'t share it with anyone. Changing it signs out your other open sessions.';

  @override
  String get cuentaAvisosGuardado =>
      'Your email notification preference was saved.';

  @override
  String get publicaInicio => 'Home';

  @override
  String get publicaContacto => 'Contact';

  @override
  String get publicaAbrirNavegacion => 'Open navigation';

  @override
  String get comunAceptar => 'OK';

  @override
  String get comunBorrar => 'Delete';

  @override
  String get comunCargando => 'Loading';

  @override
  String get comunCerrarSesion => 'Sign out';

  @override
  String get comunAcceder => 'Open';

  @override
  String get comunVolverArriba => 'Back to top';

  @override
  String get comunPendienteImplementacion =>
      'This feature is not implemented yet.';

  @override
  String get cuentaVerMiPerfil => 'View my profile';

  @override
  String get cuentaAbrirMenu => 'Open account menu';

  @override
  String get cuentaConfirmarCierre => 'Do you want to sign out?';

  @override
  String avatarFotoDe(String nombre) {
    return '$nombre\'s profile photo';
  }

  @override
  String get servidorConectando =>
      'Connecting to the server… The first connection can take up to 2 minutes.';

  @override
  String get servidorCargando => 'Loading… This may take a few seconds.';

  @override
  String get horaSeleccionar => 'Select time';

  @override
  String get notificacionesVacio => 'You have no notifications.';

  @override
  String get notificacionesError => 'The notifications could not be loaded.';

  @override
  String get notificacionesErrorBorrar => 'Could not delete. Please try again.';

  @override
  String get notificacionesBorrarTodas => 'Delete all';

  @override
  String get notificacionesConfirmarBorrarTodas => 'Delete all?';

  @override
  String get notificacionesBorrarUna => 'Delete notification';

  @override
  String notificacionesSinLeer(String titulo, int cantidad) {
    return '$titulo, $cantidad unread';
  }

  @override
  String get rutaNoEncontrada => 'Page not found';

  @override
  String get rutaVolverInicioPublico => 'Back to the public home page';

  @override
  String cierreSesionAvisoServidor(String detalle) {
    return 'You were signed out on this device, but the server reported: $detalle';
  }

  @override
  String get fechaDias =>
      'Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday';

  @override
  String get fechaMeses =>
      'January,February,March,April,May,June,July,August,September,October,November,December';

  @override
  String fechaDiaMes(int dia, String mes) {
    return '$mes $dia';
  }

  @override
  String fechaLarga(int dia, String mes, int anio) {
    return '$mes $dia, $anio';
  }

  @override
  String fechaConDia(String dia, String fecha) {
    return '$dia, $fecha';
  }

  @override
  String pacHorarios(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad time slots',
      one: '1 time slot',
    );
    return '$_temp0';
  }

  @override
  String pacHorariosLibres(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad free time slots',
      one: '1 free time slot',
    );
    return '$_temp0';
  }

  @override
  String pacReservasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad bookings',
      one: '1 booking',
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
      other: 'expires in $dias days',
      one: 'expires tomorrow',
      zero: 'expires today',
    );
    return '$_temp0';
  }

  @override
  String pacPasePorVencer(String especialidad, String cuando, String fecha) {
    return 'Your referral for $especialidad $cuando ($fecha). If you need it, ask your doctor to renew it.';
  }

  @override
  String pacDiaSinPase(int dia) {
    return '$dia, no valid referral for this shift';
  }

  @override
  String pacDiaSinCupos(int dia) {
    return '$dia, no openings available';
  }

  @override
  String pacDiaSinTurno(int dia) {
    return '$dia, no shift';
  }

  @override
  String pacDiaHorarios(int dia, String horarios) {
    return '$dia, $horarios';
  }

  @override
  String get pacVerMisPases => 'See my referrals';

  @override
  String get pacPaseNoRequerido =>
      'This specialty doesn\'t require a referral.';

  @override
  String get pacPaseRequerido =>
      'This specialty requires a valid referral from your doctor.';

  @override
  String get pacPaseSinPase =>
      'This specialty requires a valid referral and you don\'t have one. Ask your doctor for one so you can book.';

  @override
  String get pacPaseEnUso =>
      'This specialty requires a referral and yours is already used by another active booking. If you cancel that booking, the referral becomes available again.';

  @override
  String pacPaseVigenteHasta(String fecha) {
    return 'This specialty requires a referral. You have one valid until $fecha.';
  }

  @override
  String pacPaseVenceAntes(String fecha) {
    return 'This specialty requires a referral and yours expires on $fecha, before the chosen day. Choose a day up to that date.';
  }

  @override
  String get pacRequierePase => 'requires referral';

  @override
  String get pacTienesPase => 'you have a referral';

  @override
  String get pacCancelarReserva => 'Cancel booking';

  @override
  String get pacConfirmarCancelacion => 'Confirm cancellation';

  @override
  String get pacNoSePuedeCancelar => 'It can\'t be cancelled';

  @override
  String get comunEntendido => 'Got it';

  @override
  String get pacInicioDescripcion => 'Your care space and institutional news.';

  @override
  String get pacReservarOrden => 'Book an appointment';

  @override
  String get pacReservarOrdenDescripcion =>
      'Choose the specialty, doctor and time for your appointment.';

  @override
  String get pacHistoriaClinica => 'Medical record';

  @override
  String get pacHistoriaClinicaDescripcion =>
      'See the information from your past appointments.';

  @override
  String get pacReservas => 'Bookings';

  @override
  String get pacReservasDescripcion =>
      'Review your upcoming and past bookings, or cancel one.';

  @override
  String get pacMisPases => 'My referrals';

  @override
  String get pacMisPasesDescripcion =>
      'See your specialty referrals and when they expire.';

  @override
  String get pacNovedadesDescripcion =>
      'Notices and news from the institution.';

  @override
  String get pacPerfilDescripcion => 'View and update your personal details.';

  @override
  String get pacPreferenciasDescripcion =>
      'Notifications, appearance and language.';

  @override
  String get pacSeguridadDescripcion => 'Password and two-step verification.';

  @override
  String get pacTituloPestana => 'Patient - MediSync';

  @override
  String get pacAbrirNavegacion => 'Open navigation';

  @override
  String get pacOrdenCreadas => 'Recently created';

  @override
  String get pacOrdenPorFecha => 'By date';

  @override
  String get pacOrdenAscendente => 'Ascending order';

  @override
  String get pacOrdenDescendente => 'Descending order';

  @override
  String get pacSinDatosReserva => 'There\'s no booking information to show.';

  @override
  String get pacReservaConfirmada => 'Booking confirmed!';

  @override
  String get pacReservaConfirmadaDetalle =>
      'Your medical appointment was scheduled successfully.';

  @override
  String get pacDatosPaciente => 'Patient details';

  @override
  String get comunNombreCompleto => 'Full name';

  @override
  String get comunCedula => 'ID number';

  @override
  String get pacCorreoContacto => 'Contact email';

  @override
  String get pacDetallesReserva => 'Booking details';

  @override
  String get comunEspecialidad => 'Specialty';

  @override
  String get pacDiaYHora => 'Day and time';

  @override
  String get comunEstado => 'Status';

  @override
  String get comunConsultorio => 'Office';

  @override
  String get pacNumeroAtencion => 'Service number';

  @override
  String get pacGuardaIdentificador =>
      'Keep this identifier and show it at the front desk at least 15 minutes before your appointment.';

  @override
  String get pacNuevaReserva => 'New booking';

  @override
  String pacCodigo(Object id) {
    return 'Code: $id';
  }

  @override
  String get pacInicioTitulo => 'Patient home';

  @override
  String get pacInicioSubtitulo => 'Your care space and institutional news';

  @override
  String get pacProximaConsulta => 'Next appointment';

  @override
  String get pacBuscandoProximaConsulta => 'Looking for your next appointment…';

  @override
  String get pacSinProximasConsultas => 'There are no upcoming appointments.';

  @override
  String pacMedicoDato(String medico) {
    return 'Doctor: $medico';
  }

  @override
  String pacEspecialidadDato(String especialidad) {
    return 'Specialty: $especialidad';
  }

  @override
  String pacFechaDato(String fecha) {
    return 'Date: $fecha';
  }

  @override
  String pacConsultorioDato(String consultorio) {
    return 'Office: $consultorio';
  }

  @override
  String get pacVerTodasReservas => 'See all my bookings';

  @override
  String get pacPasesVigentes => 'Valid referrals';

  @override
  String get pacReservasProximas => 'Upcoming bookings';

  @override
  String get pacOrdenesEmitidas => 'Issued orders';

  @override
  String get pacConsultasRealizadas => 'Completed appointments';

  @override
  String get pacNovedadesTitulo => 'Institutional news';

  @override
  String get pacNovedadesSubtitulo =>
      'Notices, campaigns and news from the institution.';

  @override
  String get pacMisPasesExplicacion =>
      'Referrals are issued by your doctor. With a valid referral you can book in the specialties that require one, until it expires.';

  @override
  String get pacSinPases => 'You don\'t have any referrals yet.';

  @override
  String get pacCargandoPases => 'Loading referrals';

  @override
  String pacPaseVencio(String fecha) {
    return 'Expired on $fecha';
  }

  @override
  String get pacPaseUsado => 'Used in an issued order';

  @override
  String pacPaseEnUsoVence(String fecha) {
    return 'Used by an active booking · expires on $fecha';
  }

  @override
  String pacPaseVenceEl(String fecha) {
    return 'Expires on $fecha';
  }

  @override
  String pacOtorgadoPor(String medico) {
    return 'Issued by $medico';
  }

  @override
  String get pacErrorCargarPases => 'Your referrals couldn\'t be loaded.';

  @override
  String get pacRegistrarse => 'Sign up';

  @override
  String get pacCuentaCreada => 'Account created';

  @override
  String get pacCuentaCreadaDetalle =>
      'You signed up successfully. To access your account, sign in with your email and password.';

  @override
  String get comunListo => 'Done';

  @override
  String get pacRegistroIntro => 'Fill in the form to create your account.';

  @override
  String get pacCedulaAyuda => 'Enter 7 or 8 digits, without dots or dashes.';

  @override
  String get pacCedulaInvalida => 'Enter an ID number with 7 or 8 digits.';

  @override
  String get pacCorreoInvalido => 'Enter a valid email.';

  @override
  String get pacClaveMinimo8 => 'Enter at least 8 characters.';

  @override
  String get pacConfirmarContrasena => 'Confirm password';

  @override
  String get pacConfirmaContrasena => 'Confirm your password.';

  @override
  String get pacContrasenasNoCoinciden => 'The passwords don\'t match.';

  @override
  String get pacCreandoCuenta => 'Creating account…';

  @override
  String get pacCrearCuenta => 'Create account';

  @override
  String get pacRegistroSinConfirmar =>
      'We couldn\'t confirm the sign-up. Check your connection. If the problem continues, contact user support.';

  @override
  String get pacRegistroFallo =>
      'We couldn\'t complete the sign-up. Contact user support.';

  @override
  String get pacSinPaseValido => 'No valid referral for this shift';

  @override
  String get pacMesAnterior => 'Previous month';

  @override
  String get pacMesSiguiente => 'Next month';

  @override
  String get pacConCupos => 'Openings available';

  @override
  String get pacSinCupos => 'No openings available';

  @override
  String get pacSinTurno => 'No shift';

  @override
  String get pacSeleccionarEspecialidad => 'Select specialty';

  @override
  String pacConsultorioNumero(Object id) {
    return 'Office $id';
  }

  @override
  String get pacSinDisponibilidad => 'No availability in the next four weeks';

  @override
  String pacProximoDisponible(String proximoTexto) {
    return 'Next available: $proximoTexto';
  }

  @override
  String get pacSeleccionaConsulta => 'Select your medical appointment';

  @override
  String get pacHorariosDisponibles => 'Available times';

  @override
  String get pacFechaHorarioElegidos => 'Chosen date and time';

  @override
  String get pacConfirmarReserva => 'Confirm booking';

  @override
  String get pacSinTurnosHabilitados =>
      'There are no shifts open for booking right now.';

  @override
  String get pacEligeDiaVerde => 'Choose a green day to see its times.';

  @override
  String get pacConsultorioSinDefinir => 'Office not set';

  @override
  String get pacSeleccionaParaConfirmar =>
      'Select the specialty, doctor and time to confirm the booking.';

  @override
  String get pacSinHorariosMedico =>
      'There are no available times for this doctor in the next four weeks.';

  @override
  String pacMedicoNumero(Object id) {
    return 'Doctor #$id';
  }

  @override
  String get pacEspecialidadDesconocida => 'Specialty #?';

  @override
  String pacEspecialidadNumero(Object id) {
    return 'Specialty #$id';
  }

  @override
  String get pacLimpiarFiltros => 'Clear filters';

  @override
  String get comunTodas => 'All';

  @override
  String get comunDesde => 'From';

  @override
  String get comunHasta => 'To';

  @override
  String get pacEtiquetaMedico => 'DOCTOR';

  @override
  String get pacEtiquetaEspecialidad => 'SPECIALTY';

  @override
  String get pacEtiquetaConsultorio => 'OFFICE';

  @override
  String get pacEtiquetaCodigo => 'CODE';

  @override
  String get pacEtiquetaNumeroTurno => 'NUMBER IN SHIFT';

  @override
  String get pacProximas => 'Upcoming';

  @override
  String get pacPasadas => 'Past';

  @override
  String get pacReservasPasadas => 'Past bookings';

  @override
  String get pacSinReservasProximas =>
      'You don\'t have any upcoming bookings yet.';

  @override
  String get pacSinReservasProximasDetalle =>
      'When you schedule an appointment, you\'ll see it here.';

  @override
  String get pacSinReservasRango =>
      'There are no bookings in the selected range.';

  @override
  String get pacSinReservasRangoDetalle =>
      'Try widening the date range or changing the filters.';

  @override
  String get pacSinReservasPasadas => 'There are no past bookings yet.';

  @override
  String get pacSinReservasPasadasDetalle =>
      'When your appointments take place, they\'ll show up here.';

  @override
  String get pacBuscandoReservas => 'Looking for your bookings…';

  @override
  String get pacReservasSubtitulo =>
      'Your full appointment history sorted by date, with specialty and order filters.';

  @override
  String get pacReservaCancelada => 'The booking was cancelled.';

  @override
  String get fechaDiasEnFrase =>
      'Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday';

  @override
  String pacFechaHoraTarjeta(String dia, String fecha, String hora) {
    return '$dia, $fecha, $hora';
  }

  @override
  String get pacSufijoHorario => 'time slot';

  @override
  String get pacSufijoHorarios => 'time slots';

  @override
  String get pacSufijoHorariosLibres => 'free time slots';

  @override
  String get pacProximoDisponibleEtiqueta => 'Next available:';

  @override
  String pacConsultasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad appointments',
      one: '1 appointment',
    );
    return '$_temp0';
  }

  @override
  String pacLugarReserva(String consultorio, String codigo, Object numero) {
    return '$consultorio · Order $codigo · Number $numero';
  }

  @override
  String pacSaludo(String nombre) {
    return 'Hi, $nombre';
  }

  @override
  String get pacTabHistoria => 'Record';

  @override
  String get pacCrearNuevaReserva => 'Create new booking';

  @override
  String get pacPortal => 'Patient portal';

  @override
  String get pacMisReservas => 'My bookings';

  @override
  String get pacMisReservasDescripcion =>
      'Manage your scheduled and completed appointments.';

  @override
  String get pacPasesDescripcionCorta =>
      'Specialty referrals and when they expire.';

  @override
  String get pacConsultaAgendada => 'Scheduled appointment';

  @override
  String get pacConsultorioDesconocido => 'Office ?';

  @override
  String get pacNuevaConsultaRegistrada => 'New appointment recorded';

  @override
  String get pacSinConsultasRegistradas =>
      'There are no recorded appointments yet.';

  @override
  String get pacSinConsultasRegistradasDetalle =>
      'When a doctor records the details of your appointment, you\'ll be able to see them here.';

  @override
  String get pacMotivoConsulta => 'Reason for the appointment';

  @override
  String get pacDiagnostico => 'Diagnosis';

  @override
  String get pacTratamientoIndicado => 'Prescribed treatment';

  @override
  String get pacInstruccionesSeguimiento => 'Follow-up instructions';

  @override
  String get pacOtrosDatos => 'Other details or notes';

  @override
  String get pacRealizada => 'Completed';

  @override
  String get pacFechaYHoraEtiqueta => 'Date and time';

  @override
  String get comunFecha => 'Date';

  @override
  String get pacOcultarDetalles => 'Hide details';

  @override
  String get pacVerDetalles => 'See details';

  @override
  String get pacSinDetallesClinicos => 'No clinical details recorded.';

  @override
  String get pacFechaDesde => 'Date from';

  @override
  String get pacFechaHasta => 'Date to';

  @override
  String get pacCualquierFecha => 'Any date';

  @override
  String get pacBuscarConsultas => 'Search appointments';

  @override
  String get pacEspecialidadMedico => 'Doctor\'s specialty';

  @override
  String get pacTodasEspecialidades => 'All specialties';

  @override
  String pacDesdeDato(String fecha) {
    return 'From: $fecha';
  }

  @override
  String pacHastaDato(String fecha) {
    return 'To: $fecha';
  }

  @override
  String get pacOrdenarPorFecha => 'Sort by date';

  @override
  String get pacMasRecientes => 'Newest first';

  @override
  String get pacMasAntiguas => 'Oldest first';

  @override
  String get pacDeMasReciente => 'From newest to oldest';

  @override
  String get pacErrorEspecialidades =>
      'We couldn\'t load the specialties. Check your connection and try again.';

  @override
  String get pacErrorConsultas =>
      'We couldn\'t load your appointments. Check your connection and try again.';

  @override
  String get pacErrorBuscarConsultas =>
      'We couldn\'t search your appointments. Check your connection and try again.';

  @override
  String get pacDetalleConsultaMal =>
      'The details of this appointment didn\'t arrive correctly.';

  @override
  String get pacDemoErrorCredenciales => 'Credentials error';

  @override
  String get pacDemoCuentaSinActivar => 'Account not activated';

  @override
  String get pacDemoFallaServicio => 'Service failure';

  @override
  String get pacSinConsultasAgendadas =>
      'You don\'t have any scheduled appointments yet.';

  @override
  String get pacTuProximaConsulta => 'Your next appointment';

  @override
  String get pacQueNecesitas => 'What do you need to do?';

  @override
  String get pacAgendaConsulta =>
      'Schedule an appointment with one of our doctors';

  @override
  String get pacTuResumen => 'Your summary';

  @override
  String get pacSinNovedades => 'There\'s no institutional news available.';

  @override
  String get pacCargandoNovedades => 'Loading news';

  @override
  String get pacCargandoPerfil => 'Loading profile';

  @override
  String get pacErrorPerfil => 'The profile couldn\'t be loaded.';

  @override
  String get pacDatosCuenta => 'Account details';

  @override
  String get pacDatosCuentaDetalle =>
      'These details are managed by the institution and can\'t be edited.';

  @override
  String get pacTipoUsuario => 'User type';

  @override
  String get pacDatosContacto => 'Contact details';

  @override
  String get pacModificarInformacion => 'Edit information';

  @override
  String get pacTelefonoEjemplo => 'E.g. 099 123 456';

  @override
  String get pacDomicilioEjemplo => 'Street, number, apartment, city';

  @override
  String get pacRecuperarExplicacion =>
      'Enter your account email and we\'ll send you a link to set a new password.';

  @override
  String get pacVolverIniciarSesion => 'Back to sign in';

  @override
  String get pacCorreoEjemplo => 'name@email.com';

  @override
  String get pacEnviarEnlace => 'Send link';

  @override
  String get pacCreaTuCuenta => 'Create your account';

  @override
  String get pacRegistroMovilIntro =>
      'Sign up with the ID number and email registered at the institution';

  @override
  String get pacCedula => 'ID number';

  @override
  String get pacCedulaMovilAyuda =>
      'Include the check digit. You can use dots and a dash.';

  @override
  String get pacCorreoEjemploTuNombre => 'yourname@domain.com';

  @override
  String get pacYaTienesCuenta => 'Already have an account?';

  @override
  String get pacIniciaSesion => 'Sign in';

  @override
  String get pacCuentaCreadaRedirigiendo =>
      'Account created successfully! Redirecting…';

  @override
  String get pacCompletaObligatorios => 'Fill in all the required fields.';

  @override
  String get pacElegirEspecialidad => 'Choose specialty';

  @override
  String pacReservaCodigoConfirmada(String codigoReserva) {
    return 'Booking $codigoReserva confirmed.';
  }

  @override
  String get pacMedicoSeleccionado => 'Selected doctor';

  @override
  String get pacReservaConfirmadaSemantica => 'Booking confirmed';

  @override
  String get pacPrefijoCodigo => 'Code: #';

  @override
  String get pacSinDato => 'No data';

  @override
  String get pacConfirmada => 'Confirmed';

  @override
  String pacNotaVentanilla(String codigoReserva) {
    return 'Keep code #$codigoReserva and show it at the front desk at least 15 minutes before your appointment.';
  }

  @override
  String get pacTodasLasFechas => 'All dates';

  @override
  String get pacRangoConsulta => 'Appointment date range';

  @override
  String get pacConsultaRealizada => 'Completed appointment';

  @override
  String get pacSinConsultasPasadas =>
      'You don\'t have any past appointments yet.';

  @override
  String get pacSinReservasFiltros =>
      'There are no bookings with those filters.';

  @override
  String medConsultasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad appointments',
      one: '1 appointment',
    );
    return '$_temp0';
  }

  @override
  String medReservasPendientes(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad pending bookings',
      one: '1 pending booking',
    );
    return '$_temp0';
  }

  @override
  String medPasesCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad referrals',
      one: '1 referral',
      zero: 'No referrals',
    );
    return '$_temp0';
  }

  @override
  String medPasesOtorgados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad referrals were issued.',
      one: '1 referral was issued.',
    );
    return '$_temp0';
  }

  @override
  String medConsultaRegistradaConPases(Object id, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other:
          'Medical appointment #$id recorded successfully with $cantidad referrals.',
      one: 'Medical appointment #$id recorded successfully with 1 referral.',
      zero: 'Medical appointment #$id recorded successfully.',
    );
    return '$_temp0';
  }

  @override
  String medReservasDia(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad bookings for this day',
      one: '1 booking for this day',
    );
    return '$_temp0';
  }

  @override
  String medReservasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad bookings',
      one: '1 booking',
    );
    return '$_temp0';
  }

  @override
  String medTurnosCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad shifts',
      one: '1 shift',
    );
    return '$_temp0';
  }

  @override
  String medAgregarALas(String nombre, String lista) {
    return 'Add “$nombre” to the patient\'s $lista?';
  }

  @override
  String medQuitarDeLas(String nombre, String lista) {
    return 'Remove “$nombre” from the patient\'s $lista?';
  }

  @override
  String medVenceEl(String fecha) {
    return 'Expires on $fecha';
  }

  @override
  String medSemanaDel(String inicio, String fin) {
    return 'Week of $inicio to $fin';
  }

  @override
  String medCedulaDato(String ci) {
    return 'ID: $ci';
  }

  @override
  String medConsultaNumero(Object numero) {
    return 'Appointment · number $numero';
  }

  @override
  String get medVolverCrearConsulta => 'Back to “Create appointment”';

  @override
  String get medSinConsultasPaciente =>
      'The patient has no recorded appointments.';

  @override
  String get medErrorDetalleConsulta =>
      'The appointment details couldn\'t be loaded.';

  @override
  String medDiagnosticoDato(String diagnostico) {
    return 'Diagnosis: $diagnostico';
  }

  @override
  String get medInicioDescripcion =>
      'Modules and features available to doctors.';

  @override
  String get medMisTurnos => 'My shifts';

  @override
  String get medMisTurnosDescripcion =>
      'Check your weekly schedule and who booked each shift.';

  @override
  String get medCrearConsulta => 'Create appointment';

  @override
  String get medCrearConsultaDescripcion =>
      'Choose a patient with an issued order and record their appointment.';

  @override
  String get medOtorgarPase => 'Issue referral';

  @override
  String get medOtorgarPaseDescripcion =>
      'Issue a referral to another specialty or renew an existing one.';

  @override
  String get medNovedadesDescripcion =>
      'See the institution\'s notices and news.';

  @override
  String get medPerfilDescripcion =>
      'View and update your personal information.';

  @override
  String get medTituloPestana => 'Doctor - MediSync';

  @override
  String get medCambiosAlConfirmar =>
      'Changes are saved when you confirm the appointment.';

  @override
  String get medErrorAntecedentes =>
      'The illnesses and allergies couldn\'t be loaded.';

  @override
  String medEscribeAAgregar(String singular) {
    return 'Type the $singular to add.';
  }

  @override
  String medMaximoCaracteres(int maximo) {
    return 'Allows at most $maximo characters.';
  }

  @override
  String get medYaEnLista => 'It\'s already on the list.';

  @override
  String get comunAgregar => 'Add';

  @override
  String get comunQuitar => 'Remove';

  @override
  String get medSeAgregaAlConfirmar =>
      'Added when the appointment is confirmed';

  @override
  String get medSeQuitaAlConfirmar =>
      'Removed when the appointment is confirmed';

  @override
  String get comunDeshacer => 'Undo';

  @override
  String medAgregarSingular(String singular) {
    return 'Add $singular';
  }

  @override
  String get medSinConfirmar => 'Not confirmed';

  @override
  String get medAgregarPase => 'Add referral';

  @override
  String get medSinEspecialidadesConPase =>
      'There are no more specialties that require a referral.';

  @override
  String medIndicaVigencia(int minimo, int maximo) {
    return 'Enter how long the referral is valid ($minimo to $maximo months).';
  }

  @override
  String medVigenciaInvalida(int minimo, int maximo) {
    return 'The referral must be valid for $minimo to $maximo months.';
  }

  @override
  String get medErrorEspecialidades => 'The specialties couldn\'t be loaded.';

  @override
  String get medSeleccionaEspecialidadPase =>
      'Select the referral\'s specialty.';

  @override
  String get medPases => 'Referrals';

  @override
  String get medPasesExplicacion =>
      'Add the referrals the patient needs. A referral to the appointment\'s specialty is a renewal; to another one, a referral out.';

  @override
  String get medConsultaSinPases => 'The appointment has no referrals.';

  @override
  String get medNuevoPase => 'New referral';

  @override
  String get medAgregarALista => 'Add to the list';

  @override
  String get medReintentarEspecialidades => 'Retry specialties';

  @override
  String get medBuscarEspecialidad => 'Search specialty';

  @override
  String get medSinCoincidenciasEspecialidad =>
      'No specialties match the search.';

  @override
  String get medVigenciaPase => 'Referral validity';

  @override
  String medVigenciaRango(int minimo, int maximo) {
    return 'Validity ($minimo to $maximo months)';
  }

  @override
  String get medUnMesMenos => 'One month less';

  @override
  String get medMeses => 'Months';

  @override
  String get medUnMesMas => 'One month more';

  @override
  String get medQuitarPase => 'Remove referral';

  @override
  String get medCrearConsultaExplicacion =>
      'Today\'s bookings with an issued order that don\'t have an appointment yet. The appointment is recorded on the same day as the booking. Choose the patient to record it.';

  @override
  String get medSinReservasHoy =>
      'There are no bookings today with an issued order pending an appointment.';

  @override
  String get medSinCoincidenciasPaciente => 'No patient matches the search.';

  @override
  String medHoyNombre(String nombre) {
    return 'Today · $nombre';
  }

  @override
  String medAyerNombre(String nombre) {
    return 'Yesterday · $nombre';
  }

  @override
  String get medBuscarPaciente => 'Search patient by name or ID number';

  @override
  String get medPacienteSinNombre => 'Patient name not available';

  @override
  String medCiDato(String ci) {
    return 'ID $ci';
  }

  @override
  String get medHorarioNoInformado => 'Time not provided';

  @override
  String medNumeroDato(Object numero) {
    return 'Number $numero';
  }

  @override
  String get medVerHistoriaClinica => 'See medical record';

  @override
  String get medEtiquetaHistoria => 'DOCTOR · MEDICAL RECORD';

  @override
  String get medTodasLasConsultas =>
      'All of the patient\'s appointments, including those with other doctors.';

  @override
  String get medInicioTitulo => 'Doctor home';

  @override
  String get medInicioSubtitulo => 'Available modules and features';

  @override
  String get medTurnosAsignados => 'Assigned shifts';

  @override
  String get medTurnosHabilitados => 'Open shifts';

  @override
  String get medTurnosHoy => 'Today\'s shifts';

  @override
  String get medReservasActivas => 'Active bookings';

  @override
  String medOtorgarPaseExplicacion(int dias) {
    return 'Appointments you recorded, from newest to oldest. Choose one to add referrals to it (up to $dias days after the appointment); the appointment details don\'t change.';
  }

  @override
  String get medSinConsultasRegistradas =>
      'You haven\'t recorded any appointments yet.';

  @override
  String get medSinCoincidenciasFiltro => 'No appointment matches the filter.';

  @override
  String get medFechaConsulta => 'Appointment date';

  @override
  String get medFiltrarPorFecha => 'Filter by date';

  @override
  String get medQuitarFiltroFecha => 'Remove date filter';

  @override
  String get medCargandoPuntos => 'Loading...';

  @override
  String get medVerMasConsultas => 'See more appointments';

  @override
  String get medFueraDePlazo => 'Past the deadline for referrals';

  @override
  String get medAgregarPasesConsulta => 'Add referrals to the appointment';

  @override
  String get medErrorOtorgarPases =>
      'The referrals couldn\'t be issued. Try again.';

  @override
  String get medVolverOtorgarPase => 'Back to “Issue referral”';

  @override
  String get medEtiquetaPases => 'DOCTOR · REFERRALS';

  @override
  String get medDatosNoModificables =>
      'The appointment details can\'t be changed; you can only add referrals to it.';

  @override
  String get medDatosConsulta => 'Appointment details';

  @override
  String medPasesOriginados(int dias) {
    return 'Referrals created by the appointment. You can add more (up to $dias days after the appointment): one to the appointment\'s specialty is a renewal; to another one, a referral out.';
  }

  @override
  String medPasesOriginadosFueraPlazo(int dias) {
    return 'Referrals created by the appointment. More than $dias days have passed since the appointment: no more referrals can be added.';
  }

  @override
  String get medOtorgandoPases => 'Issuing referrals…';

  @override
  String get medConfirmarPases => 'Confirm referrals';

  @override
  String medErrorInesperadoRegistrar(Object error) {
    return 'An unexpected error occurred while recording the appointment: $error';
  }

  @override
  String get comunOcultar => 'Hide';

  @override
  String get comunVer => 'Show';

  @override
  String get medContraerHistoria => 'Collapse medical record';

  @override
  String get medExpandirHistoria => 'Expand medical record';

  @override
  String get medEtiquetaConsulta => 'DOCTOR · CLINICAL APPOINTMENT';

  @override
  String get medRegistrarDatosTitulo => 'Record medical appointment details';

  @override
  String get medRegistrarDatosExplicacion =>
      'Record the appointment details in the patient\'s medical record and enter the diagnosis, treatment and follow-up.';

  @override
  String get medDatosConsultaRealizada =>
      'Details of the completed appointment';

  @override
  String get medCedulaPacienteObligatoria => 'Patient ID number *';

  @override
  String get medCedulaEjemplo =>
      'If the ID number is 1.234.567-8, enter: 12345678';

  @override
  String get medIngresaCedula => 'Enter the patient\'s ID number';

  @override
  String get medCedulaSoloNumeros =>
      'Enter the ID number using only numbers, dots or a dash';

  @override
  String get medCedulaDigitos => 'The ID number must have 7 or 8 digits';

  @override
  String get medIdReservaObligatorio => 'Booking identifier *';

  @override
  String get medIdReservaEjemplo => 'E.g. 28';

  @override
  String get medIngresaIdReserva => 'Enter the booking identifier';

  @override
  String get medIdReservaInvalido => 'Enter a valid booking identifier';

  @override
  String get medMotivoObligatorio => 'Reason for the appointment *';

  @override
  String get medMotivoAyuda =>
      'Describe the reason given by the patient or the cause of the visit…';

  @override
  String get medIngresaMotivo => 'Enter the reason for the appointment';

  @override
  String get medDiagnosticoObligatorio => 'Diagnosis *';

  @override
  String get medDiagnosticoAyuda =>
      'Clinical diagnosis, medical findings or diagnostic impression…';

  @override
  String get medIngresaDiagnostico => 'Enter the diagnosis';

  @override
  String get medTratamientoObligatorio => 'Prescribed treatment *';

  @override
  String get medTratamientoAyuda =>
      'Medications, doses, therapeutic guidelines or procedures to follow…';

  @override
  String get medIngresaTratamiento => 'Enter the prescribed treatment';

  @override
  String get medSeguimientoObligatorio => 'Follow-up instructions *';

  @override
  String get medSeguimientoAyuda =>
      'Warning signs, additional care, planned date of the next check-up…';

  @override
  String get medIngresaSeguimiento => 'Enter the follow-up instructions';

  @override
  String get medOtrosDatosOpcional => 'Other details or notes (optional)';

  @override
  String get medOtrosDatosAyuda => 'Additional notes, relevant history…';

  @override
  String get medOtorgado => 'Issued';

  @override
  String get medSeOtorgaAlConfirmar => 'Issued on confirmation';

  @override
  String medFueraPlazoPases(int dias) {
    return 'More than $dias days have passed since the appointment: referrals can no longer be issued from it.';
  }

  @override
  String get medConsultaRegistrada => 'Appointment recorded';

  @override
  String get medRegistrandoConsulta => 'Recording appointment…';

  @override
  String get medConfirmarRegistrar => 'Confirm and record appointment';

  @override
  String get comunLimpiar => 'Clear';

  @override
  String get medReservasDeEseDia => 'Bookings for that day';

  @override
  String get medSeleccionaDia => 'Select a day to see who booked each shift.';

  @override
  String get medSinTurnosDia => 'You have no shifts this day.';

  @override
  String medTurnoHorario(String horaInicio, String horaFin) {
    return 'Shift $horaInicio–$horaFin';
  }

  @override
  String get medNadieReservo => 'Nobody booked this shift.';

  @override
  String get medOrdenEmitida => 'Order issued';

  @override
  String get medReservada => 'Booked';

  @override
  String get medTurnosSemana => 'Shifts of the week';

  @override
  String get medSeleccionarSemana => 'Select a week';

  @override
  String get medFechaSemana => 'Date of the week';

  @override
  String get medFechaInvalida => 'Enter a valid date.';

  @override
  String get medFechaNoDisponible => 'Select an available date.';

  @override
  String get medSemanaAnterior => 'Previous week';

  @override
  String get medElegirSemana => 'Choose week';

  @override
  String get medSemanaSiguiente => 'Next week';

  @override
  String get medEstaSemana => 'This week';

  @override
  String get medCargandoReservasSemana => 'Loading the week\'s bookings…';

  @override
  String get medErrorReservasSemana =>
      'The week\'s bookings can\'t be calculated. Try again.';

  @override
  String get medSinDiasRango => 'No days this week match the bookings range.';

  @override
  String get medSinTurnosSemana => 'You have no open shifts this week.';

  @override
  String get medMisTurnosExplicacion =>
      'Choose a day to see who booked each shift. Appointments are recorded from “Create appointment”.';

  @override
  String get medErrorPacientesTurno =>
      'The shift\'s patients couldn\'t be loaded.';

  @override
  String get medCantidadesInvalidas => 'Enter valid booking amounts.';

  @override
  String get medMinimoSuperaMaximo =>
      'The minimum can\'t be greater than the maximum.';

  @override
  String get medReservasPorDia => 'Bookings per day';

  @override
  String get medReservasPorDiaExplicacion =>
      'Adds up the bookings of all the day\'s shifts in the selected week.';

  @override
  String get medMinimoReservas => 'Minimum bookings';

  @override
  String get medMaximoReservas => 'Maximum bookings';

  @override
  String get medFiltrarDias => 'Filter days';

  @override
  String get medLimpiarFiltro => 'Clear filter';

  @override
  String get medFiltrosAplicados => 'Applied filters:';

  @override
  String get medSinFiltrosReservas => 'No booking filters';

  @override
  String medMinimoDato(Object minimo) {
    return 'Minimum: $minimo bookings/day';
  }

  @override
  String medMaximoDato(Object maximo) {
    return 'Maximum: $maximo bookings/day';
  }

  @override
  String get medReintentarPacientes => 'Retry patients';

  @override
  String get medEspecialidades => 'Specialties';

  @override
  String get medEspecialidadesExplicacion =>
      'Search by name and check whether a prior referral is required.';

  @override
  String get medBuscarEspecialidadNombre => 'Search specialty by name';

  @override
  String get medSinEspecialidades => 'There are no specialties available.';

  @override
  String get medSinEspecialidadesNombre =>
      'No specialties were found with that name.';

  @override
  String get medRequierePase => 'Requires referral';

  @override
  String get medNoRequierePase => 'Doesn\'t require a referral';

  @override
  String medMesesCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad months',
      one: '1 month',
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
    return '$tipo · ${meses}Expires on $fecha · $estado';
  }

  @override
  String get medEnfermedades => 'Illnesses';

  @override
  String get medEnfermedad => 'illness';

  @override
  String get medSinEnfermedades => 'No illnesses recorded.';

  @override
  String get medAlergias => 'Allergies';

  @override
  String get medAlergia => 'allergy';

  @override
  String get medSinAlergias => 'No allergies recorded.';

  @override
  String get medRenovacion => 'Specialty renewal';

  @override
  String get medDerivacion => 'Referral to another specialty';

  @override
  String get medPaseHabilitado => 'Active';

  @override
  String get medPaseEnUso => 'In use';

  @override
  String get medPaseConsumido => 'Used';

  @override
  String get funNumerosAsignaran => 'Numbers to be assigned:';

  @override
  String funReservasEncontradas(int mostradas, int total, num cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'bookings found',
      one: 'booking found',
    );
    return 'Today\'s bookings · $mostradas of $total $_temp0';
  }

  @override
  String funFechaALas(String fecha, String hora) {
    return '$fecha at $hora';
  }

  @override
  String funReservasSeMantienen(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other:
          '$cantidad confirmed bookings are kept. The suspension starts after the last booked appointment.',
      one: '1 confirmed booking is kept. The suspension starts after the last booked appointment.',
    );
    return '$_temp0';
  }

  @override
  String funNumerosCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad numbers',
      one: '1 number',
    );
    return '$_temp0';
  }

  @override
  String funTurnosAtencionCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad service shifts',
      one: '1 service shift',
    );
    return '$_temp0';
  }

  @override
  String funPiso(Object piso) {
    return 'Floor $piso';
  }

  @override
  String get funEtiquetaAtencionSemanal => 'Staff · Weekly schedule';

  @override
  String get funAltaTurno => 'New shift';

  @override
  String get funAltaTurnoExplicacion =>
      'Register a service schedule that will repeat every week.';

  @override
  String get funDatosTurno => 'Shift details';

  @override
  String get funTurnoRegistrado => 'Shift registered';

  @override
  String get funDiaSemana => 'Day of the week';

  @override
  String get funHoraInicio => 'Start time';

  @override
  String get funHoraFin => 'End time';

  @override
  String get funSeleccionarDia => 'Select day';

  @override
  String get funSeleccionarMedico => 'Select doctor';

  @override
  String get funSeleccionarConsultorio => 'Select office';

  @override
  String get funEspecialidadPrimero => 'Select a specialty first';

  @override
  String get funSinMedicosEspecialidad =>
      'There are no doctors registered for this specialty.';

  @override
  String get funSeleccionaDia => 'Select the day';

  @override
  String get funSeleccionaEspecialidad => 'Select the specialty';

  @override
  String get funSeleccionaHora => 'Select the time';

  @override
  String get funSeleccionaMedico => 'Select the doctor';

  @override
  String get funSeleccionaConsultorio => 'Select the office';

  @override
  String get funDarDeAltaTurno => 'Create shift';

  @override
  String get funVerTurnosAtencion => 'See service shifts';

  @override
  String get funDia => 'Day';

  @override
  String get funHorario => 'Time';

  @override
  String get funNumerosDisponibles => 'Available numbers';

  @override
  String get funAltaTurnoInvalido =>
      'Fill in the fields, enter an end time after the start time, and use times on the hour or half hour.';

  @override
  String get funTurnoDadoDeAlta =>
      'Shift created. It\'s now available for booking.';

  @override
  String get funNumerosDetalle => '(1 every 30 minutes)';

  @override
  String get funInicioDescripcion => 'Modules and features available to staff.';

  @override
  String get funAltaTurnoDescripcion => 'Register a new weekly service shift.';

  @override
  String get funSuspenderTurno => 'Suspend shift';

  @override
  String get funSuspenderTurnoDescripcion =>
      'Suspend a weekly shift temporarily or permanently.';

  @override
  String get funHabilitarTurno => 'Reopen shift';

  @override
  String get funHabilitarTurnoDescripcion =>
      'Reopen a suspended shift and, if needed, change its weekly day or time.';

  @override
  String get funTurnosPorConsultorio => 'Shifts by office';

  @override
  String get funTurnosPorConsultorioDescripcion =>
      'Filter existing shifts by office and, optionally, by day of the week.';

  @override
  String get funEmitirOrden => 'Issue order';

  @override
  String get funEmitirOrdenDescripcion =>
      'Issue an order from a confirmed booking.';

  @override
  String get funPerfilDescripcion => 'Available personal information.';

  @override
  String get funTituloPestana => 'Staff - MediSync';

  @override
  String get funPdfSoloWeb => 'PDF download is available in the web version.';

  @override
  String get funCedulaConNumeros => 'Enter an ID number that contains digits.';

  @override
  String get funIdReservaInvalido => 'Enter a valid booking identifier.';

  @override
  String funConfirmarEmision(String paciente, String especialidad) {
    return 'You\'re about to issue the order for $paciente for $especialidad. This action can\'t be undone.';
  }

  @override
  String get funOrdenEmitidaPreparando =>
      'Order issued. Preparing the PDF download…';

  @override
  String get funOrdenEmitidaDescargada => 'Order issued and PDF downloaded.';

  @override
  String funPdfNoPermitido(Object error) {
    return 'The order was issued successfully, but this platform doesn\'t allow downloading the PDF: $error';
  }

  @override
  String funPdfNoDescargado(Object error) {
    return 'The order was issued successfully, but the PDF couldn\'t be downloaded: $error';
  }

  @override
  String get funEtiquetaVentanilla => 'STAFF · FRONT DESK';

  @override
  String get funEmitirOrdenExplicacion =>
      'Find the booking of the patient at the front desk and issue their service order.';

  @override
  String get funBuscarReservasHoy => 'Search today\'s bookings';

  @override
  String get funIdReserva => 'Booking ID';

  @override
  String get funNombrePaciente => 'Patient name';

  @override
  String get funBuscarReservas => 'Search bookings';

  @override
  String get funSinReservasPendientes =>
      'No bookings pending issue match the search.';

  @override
  String get funCargarMasReservas => 'Load more bookings';

  @override
  String funReservaEncontrada(Object identificador) {
    return 'Booking found · $identificador';
  }

  @override
  String get funNumero => 'Number';

  @override
  String get funEmitirDescargar => 'Issue and download PDF';

  @override
  String get funEmisionExpirada => 'Issue expired';

  @override
  String get funListaParaEmitir => 'Ready to issue';

  @override
  String get funExpiroEmision => 'The issue period expired';

  @override
  String get funHabilitarTurnoExplicacion =>
      'Select a temporarily suspended shift. You can keep or change its weekly day and time slot.';

  @override
  String get funSinTurnosSuspendidos =>
      'There are no temporarily suspended shifts.';

  @override
  String funTurnoNumero(Object id) {
    return 'Shift #$id';
  }

  @override
  String funConsultorioMedico(Object consultorioId, Object medicoId) {
    return 'Office $consultorioId · Doctor $medicoId';
  }

  @override
  String get funDiaSemanal => 'Weekly day';

  @override
  String funInicioDato(String hora) {
    return 'Start: $hora';
  }

  @override
  String funFinDato(String hora) {
    return 'End: $hora';
  }

  @override
  String get funHorasEnPunto =>
      'Times must be on the hour or half hour. The system will check that the doctor and the office are available.';

  @override
  String get funHabilitando => 'Reopening…';

  @override
  String get funErrorListadoTurnos =>
      'The server returned an invalid list of shifts.';

  @override
  String get funErrorDatosTurnos => 'The server returned invalid shift data.';

  @override
  String get funHorarioInvalido =>
      'The times must be on the hour or half hour, and the end time must be after the start time.';

  @override
  String funTurnoHabilitado(Object turnoId) {
    return 'Shift #$turnoId was reopened.';
  }

  @override
  String get funErrorRespuestaTurno =>
      'The server returned an invalid shift response.';

  @override
  String get funInicioTitulo => 'Staff home';

  @override
  String get funConsultorios => 'Offices';

  @override
  String get funTurnosSuspendidos => 'Suspended shifts';

  @override
  String get funOrdenesPorEmitir => 'Orders to issue';

  @override
  String get funNovedadPublicada => 'The news item was published successfully.';

  @override
  String get funNovedadActualizada => 'The news item was updated successfully.';

  @override
  String get funEliminarNovedad => 'Delete news item';

  @override
  String funConfirmarEliminarNovedad(String titulo) {
    return 'Do you want to delete “$titulo”? Its images and videos will also be deleted. This action can\'t be undone.';
  }

  @override
  String get funNovedadEliminada => 'The news item was deleted successfully.';

  @override
  String get funEditarNovedad => 'Edit news item';

  @override
  String get funPublicando => 'Publishing…';

  @override
  String get funCrearNovedad => 'Create news item';

  @override
  String get funGestionNovedades => 'Institutional news management';

  @override
  String get funGestionNovedadesExplicacion =>
      'Publish, edit or delete announcements on the institutional board.';

  @override
  String get funCompletaCampo => 'Fill in this field.';

  @override
  String get funTextoOArchivo =>
      'Write some text or attach at least one image or video.';

  @override
  String funNoSeLeyoArchivo(String name) {
    return '“$name” couldn\'t be read.';
  }

  @override
  String funErrorSeleccionArchivos(Object message) {
    return 'The files couldn\'t be selected: $message';
  }

  @override
  String get funTitulo => 'Title';

  @override
  String get funTexto => 'Text';

  @override
  String get funVideoPublicado => 'Published video';

  @override
  String get funImagenPublicada => 'Published image';

  @override
  String get funQuitarVideo => 'Remove video';

  @override
  String get funQuitarImagen => 'Remove image';

  @override
  String get funAgregarArchivos => 'Add images or videos';

  @override
  String get funPublicar => 'Publish';

  @override
  String funReglasArchivos(int cantidadMaxima) {
    return 'Up to $cantidadMaxima files in total: JPG, PNG or WEBP images (up to 5 MB each) and MP4 or WEBM videos (up to 50 MB each).';
  }

  @override
  String get funFormatosArchivos =>
      'Select JPG, PNG or WEBP images, or MP4 or WEBM videos.';

  @override
  String get funVideoMaximo => 'Each video can be up to 50 MB.';

  @override
  String get funImagenMaximo => 'Each image can be up to 5 MB.';

  @override
  String funMaximoArchivos(int cantidadMaxima) {
    return 'The news item allows up to $cantidadMaxima files.';
  }

  @override
  String get funMaximoTotal =>
      'New files can\'t exceed 100 MB in total. Publish the videos one at a time or in another edit.';

  @override
  String get comunConfirmar => 'Confirm';

  @override
  String get funTipoSuspension => 'Suspension type';

  @override
  String get funTemporal => 'Temporary';

  @override
  String get funPermanente => 'Permanent';

  @override
  String get funRevisarSuspension => 'Review suspension';

  @override
  String funEntraEnVigor(String fecha) {
    return 'It will take effect on $fecha.';
  }

  @override
  String get funSinReservasPendientes2 =>
      'There are no pending confirmed bookings. The suspension applies immediately.';

  @override
  String get funConfirmarSuspension => 'Confirm suspension';

  @override
  String get funHabilitar => 'Reopen';

  @override
  String get funSuspenderExplicacion =>
      'See the weekly shifts and schedule a temporary or permanent suspension.';

  @override
  String get funTurnosAtencion => 'Service shifts';

  @override
  String get funBuscarMedicoEspecialidad => 'Search doctor or specialty';

  @override
  String get funEscribeNombre => 'Type a name or specialty…';

  @override
  String get funTodosLosDias => 'Every day';

  @override
  String get funEstadoTurno => 'Shift status';

  @override
  String get funTodosLosEstados => 'All statuses';

  @override
  String get funSinTurnosBusqueda => 'No shifts match your search.';

  @override
  String funSuspensionConfirmada(String fecha) {
    return 'Suspension confirmed from $fecha. Confirmed bookings are kept.';
  }

  @override
  String get funTurnoHabilitadoOk => 'Shift reopened successfully.';

  @override
  String get funTurnosConsultorioExplicacion =>
      'Filter offices by name or floor, and their shifts by day of the week.';

  @override
  String get funSinConsultorios => 'There are no offices available.';

  @override
  String get funBuscarConsultorio => 'Search office';

  @override
  String get funNombreUbicacion => 'Name or location';

  @override
  String get funPisoEtiqueta => 'Floor';

  @override
  String get funTodosLosPisos => 'All floors';

  @override
  String get funSinConsultoriosFiltros => 'No offices match the filters.';

  @override
  String get funSeleccionaUnConsultorio => 'Select an office';

  @override
  String get funBuscando => 'Searching…';

  @override
  String get funBuscarTurnos => 'Search shifts';

  @override
  String get funSinTurnosFiltros =>
      'There are no shifts for the selected filters.';

  @override
  String funConsultorioYMedico(String nombreConsultorio, String nombreMedico) {
    return '$nombreConsultorio · Doctor: $nombreMedico';
  }

  @override
  String funEstadoDato(String estado) {
    return 'Status: $estado';
  }

  @override
  String funCuposDato(Object cupos) {
    return 'Openings: $cupos';
  }

  @override
  String funConsultorioMinuscula(Object numero) {
    return 'office $numero';
  }

  @override
  String funConsultorioConUbicacion(Object numero, String ubicacion) {
    return 'Office $numero$ubicacion';
  }

  @override
  String funConsultorioNumeral(Object id) {
    return 'Office #$id';
  }

  @override
  String get funSinEspecialidad => 'No specialty';

  @override
  String get funErrorListadoConsultorios =>
      'The server returned an invalid list of offices.';

  @override
  String get funErrorDatosConsultorios =>
      'The server returned invalid office data.';

  @override
  String admAccionesCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad actions recorded',
      one: '1 action recorded',
    );
    return '$_temp0';
  }

  @override
  String admAccionesCorto(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad actions',
      one: '1 action',
    );
    return '$_temp0';
  }

  @override
  String admConsultoriosEncontrados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad offices found',
      one: '1 office found',
    );
    return '$_temp0';
  }

  @override
  String admEspecialidadesEncontradas(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad specialties found',
      one: '1 specialty found',
    );
    return '$_temp0';
  }

  @override
  String admUsuariosEncontrados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad users found',
      one: '1 user found',
    );
    return '$_temp0';
  }

  @override
  String get admPlantaBaja => 'Ground floor';

  @override
  String admConfirmarCambioPase(String especialidad, String activar) {
    String _temp0 = intl.Intl.selectLogic(activar, {
      'true':
          'Do you want to turn on the prior referral for $especialidad? This change only applies to new bookings.',
      'other':
          'Do you want to turn off the prior referral for $especialidad? This change only applies to new bookings.',
    });
    return '$_temp0';
  }

  @override
  String admCambioPaseGuardado(String especialidad, String requiere) {
    String _temp0 = intl.Intl.selectLogic(requiere, {
      'true':
          '$especialidad: requires a prior referral. Change saved; applies to new bookings.',
      'other':
          '$especialidad: doesn\'t require a prior referral. Change saved; applies to new bookings.',
    });
    return '$_temp0';
  }

  @override
  String admConsultorioRegistrado(Object numero, Object piso) {
    return 'Office $numero (floor $piso) registered successfully.';
  }

  @override
  String admErrorRegistrarConsultorio(Object error) {
    return 'An unexpected error occurred while registering the office: $error';
  }

  @override
  String get admAltaIndividual => 'Single entry';

  @override
  String get admCargaMasiva => 'Bulk upload';

  @override
  String get admNumeroConsultorio => 'Office number';

  @override
  String get admEjemplo101 => 'E.g. 101';

  @override
  String get admNumeroObligatorio => 'The office number is required';

  @override
  String get admEnteroPositivo => 'Enter a positive whole number';

  @override
  String get admEjemplo1 => 'E.g. 1';

  @override
  String get admPisoObligatorio => 'The floor is required';

  @override
  String get admMayorIgualCero => 'Enter a number greater than or equal to 0';

  @override
  String get admPlantaBajaAyuda => 'Use 0 for the ground floor.';

  @override
  String get admUbicacion => 'Location or reference';

  @override
  String get admUbicacionEjemplo => 'E.g.: north wing, sector B…';

  @override
  String get admGuardando => 'Saving...';

  @override
  String get admConfirmarAlta => 'Confirm registration';

  @override
  String get admImportarCsv => 'Import CSV';

  @override
  String get admAltaConsultorios => 'Register offices';

  @override
  String get admAltaConsultoriosExplicacion =>
      'Register new offices by entering their number and floor.';

  @override
  String get admVerListadoConsultorios => 'See list of offices';

  @override
  String get admUltimosConsultorios => 'Latest registered offices';

  @override
  String get admSinConsultorios => 'There are no registered offices yet.';

  @override
  String admEspecialidadRegistrada(String nombre) {
    return 'Specialty \"$nombre\" registered successfully.';
  }

  @override
  String admErrorRegistrarEspecialidad(Object error) {
    return 'An unexpected error occurred while registering the specialty: $error';
  }

  @override
  String get admNombreEspecialidad => 'Specialty name';

  @override
  String get admEspecialidadEjemplo => 'E.g. Neurology, Traumatology...';

  @override
  String get admNombreEspecialidadObligatorio =>
      'The specialty name is required';

  @override
  String get admDescripcion => 'Description';

  @override
  String get admDescripcionAyuda =>
      'A short description of the medical specialty\'s scope…';

  @override
  String get admRequierePasePregunta => 'Does it require a prior referral?';

  @override
  String get admRequierePaseAyuda =>
      'Indicates whether the patient needs a prior order or referral to request an appointment.';

  @override
  String get admAltaEspecialidades => 'Register medical specialties';

  @override
  String get admAltaEspecialidadesExplicacion =>
      'Choose the registration method to add new specialties';

  @override
  String get admVerListadoEspecialidades => 'See list of specialties';

  @override
  String get admUltimasEspecialidades => 'Latest registered specialties';

  @override
  String get admSinEspecialidades => 'There are no registered specialties yet.';

  @override
  String get admRequierePasePrevio => 'Requires a prior referral';

  @override
  String admPacienteIncorporado(String nombre, String apellido) {
    return 'Patient \"$nombre $apellido\" added to the registry.';
  }

  @override
  String admPacienteIncorporadoExito(String nombre, String apellido) {
    return 'Patient \"$nombre $apellido\" added to the registry successfully.';
  }

  @override
  String admErrorRegistrarPaciente(Object error) {
    return 'An unexpected error occurred while registering the patient: $error';
  }

  @override
  String get admCamposObligatorios => 'Fields marked with * are required.';

  @override
  String get admObligatorio => 'Required';

  @override
  String get admCedulaObligatoria => 'The ID number is required';

  @override
  String get admCedulaDigitos => 'The ID number must have 7 or 8 digits';

  @override
  String get admCorreoEjemplo => 'name@domain.com';

  @override
  String get admCorreoObligatorio => 'The email is required';

  @override
  String get admCorreoInvalido => 'Enter a valid email';

  @override
  String get admAltaPacientes => 'Register patients';

  @override
  String get admAltaPacientesExplicacion =>
      'Add patients to the institution\'s registry';

  @override
  String get admUltimosPacientes => 'Latest registered patients';

  @override
  String get admSinPacientes => 'There are no registered patients yet.';

  @override
  String admUsuarioRegistrado(String nombre, String apellido, String texto) {
    return 'User \"$nombre $apellido\" ($texto) registered successfully.';
  }

  @override
  String admErrorRegistrarUsuario(Object error) {
    return 'An unexpected error occurred while registering the user: $error';
  }

  @override
  String get admDominioInstitucional =>
      'It must belong to the institutional domain (@matute.uk).';

  @override
  String get admPerfilUsuario => 'User profile';

  @override
  String get admPerfilUsuarioAyuda =>
      'Sets the new user\'s role and permissions in the system.';

  @override
  String get admEspecialidadMedica => 'Medical specialty';

  @override
  String get admEspecialidadObligatoriaMedico =>
      'The specialty is required for the doctor profile';

  @override
  String get admAltaUsuarios => 'Register users';

  @override
  String get admAltaUsuariosExplicacion =>
      'Register doctors, staff and administrators in the system';

  @override
  String get admVerListadoUsuarios => 'See list of users';

  @override
  String get admUltimosUsuarios => 'Latest registered users';

  @override
  String get admSinUsuarios => 'There are no registered users yet.';

  @override
  String get admDesdeElDia => 'From day';

  @override
  String get admHastaElDia => 'To day';

  @override
  String get admAuditoriaExplicacion =>
      'Users\' actions in the system: additions, changes and removals, from newest to oldest.';

  @override
  String get admUsuario => 'User';

  @override
  String get admUsuarioAyuda => 'First name, last name or ID number';

  @override
  String get admTodos => 'All';

  @override
  String get admSinAcciones => 'There are no recorded actions yet.';

  @override
  String get admSinAccionesFiltros => 'No actions match the filters.';

  @override
  String get admCargarMas => 'Load more';

  @override
  String admQuitarFecha(String etiqueta) {
    return 'Remove date “$etiqueta”';
  }

  @override
  String get admCualquierDia => 'Any day';

  @override
  String get admSistema => 'System';

  @override
  String get admRequierePaseMedico => 'Requires a prior medical referral';

  @override
  String get admSinEspecialidadesDisponibles => 'No specialties available';

  @override
  String get admSeleccionaEspecialidad => 'Select a specialty';

  @override
  String get admGuardadoPendiente =>
      'Saving is pending integration. This form\'s data won\'t be sent.';

  @override
  String get admCargaIndividual => 'Single upload';

  @override
  String get admSeleccionarCsv => 'Select CSV file';

  @override
  String get admNingunArchivo => 'No file selected';

  @override
  String get admImportacionPendiente =>
      'The file is only selected. Importing is pending implementation.';

  @override
  String get admSeleccionSoloWeb =>
      'File selection is available in the web version.';

  @override
  String get admErrorLeerCsv => 'The selected CSV file couldn\'t be read.';

  @override
  String admErrorSeleccionarCsv(Object message) {
    return 'The CSV file couldn\'t be selected: $message';
  }

  @override
  String get admSeleccionaCsvAntes => 'Select a CSV file before importing.';

  @override
  String get admCargaMasivaCsv => 'Bulk upload with a CSV file';

  @override
  String admColumnasCsv(String columnasEsperadas) {
    return 'The file must include the columns: $columnasEsperadas';
  }

  @override
  String admReporteCsv(
    int totalFilas,
    int filasDadasDeAlta,
    int filasRechazadas,
  ) {
    return 'Processed: $totalFilas · Added: $filasDadasDeAlta · Rejected: $filasRechazadas';
  }

  @override
  String admFilaRechazada(int numeroFila, String motivo) {
    return 'Row $numeroFila: $motivo';
  }

  @override
  String get admTituloPestana => 'Administrator - MediSync';

  @override
  String get admPacientes => 'Patients';

  @override
  String get admUsuarios => 'Users';

  @override
  String get admAltas => 'Registrations';

  @override
  String get admEstadisticas => 'Statistics';

  @override
  String get admAuditoria => 'Audit';

  @override
  String get admVerListadoCompleto => 'See full list';

  @override
  String get admCargandoPuntos => 'Loading…';

  @override
  String get admErrorUltimos => 'The latest records couldn\'t be loaded.';

  @override
  String get admMesInicialInvalido =>
      'The start month must be before or equal to the end month.';

  @override
  String get admEstadisticasExplicacion =>
      'Number of bookings per month. Cancelled bookings aren\'t included in the count.';

  @override
  String get admReservasPeriodo => 'Bookings in the period';

  @override
  String get admReservasPorMes => 'Bookings per month';

  @override
  String get admSinMeses => 'There are no months in the selected period.';

  @override
  String get admPorcentajes => 'Percentages';

  @override
  String get admSinReservasPeriodo => 'There are no bookings in the period.';

  @override
  String get admCanceladas => 'Cancelled';

  @override
  String get admNoCanceladas => 'Not cancelled';

  @override
  String get admCupos => 'Openings';

  @override
  String get admSinCupos => 'The shifts didn\'t offer openings in the period.';

  @override
  String get admReservados => 'Booked';

  @override
  String get admLibres => 'Free';

  @override
  String get admPlataformas => 'Platforms used by patients';

  @override
  String get admSinPacientesPlataforma => 'There are no patients.';

  @override
  String get admSoloWeb => 'Web only';

  @override
  String get admSoloApp => 'Mobile app only';

  @override
  String get admWebYApp => 'Web and mobile app';

  @override
  String get admNoUsan => 'Don\'t use it';

  @override
  String get admMes => 'Month';

  @override
  String get admAnio => 'Year';

  @override
  String admTotalDato(Object total) {
    return 'Total: $total';
  }

  @override
  String get admInicioTitulo => 'Administrator home';

  @override
  String get admPacientesRegistrados => 'Registered patients';

  @override
  String get admConsultoriosActivos => 'Active offices';

  @override
  String get admUsuariosSistema => 'System users';

  @override
  String get admListadoConsultorios => 'List of offices';

  @override
  String get admListadoConsultoriosExplicacion =>
      'View and sort offices by floor, ID or number.';

  @override
  String get admBuscarPorId => 'Search by ID';

  @override
  String get admIdConsultorio => 'Office ID';

  @override
  String get admBuscarPorNumero => 'Search by number';

  @override
  String get admOrdenarPor => 'Sort by';

  @override
  String get admId => 'ID';

  @override
  String get admOrden => 'Order';

  @override
  String get admAscendente => 'Ascending';

  @override
  String get admDescendente => 'Descending';

  @override
  String admIdPiso(Object id, Object piso) {
    return 'ID $id · Floor $piso';
  }

  @override
  String get admConfirmarCambio => 'Confirm change';

  @override
  String get admListadoEspecialidades => 'List of medical specialties';

  @override
  String get admListadoEspecialidadesExplicacion =>
      'View all specialties and change whether they require a prior referral.';

  @override
  String get admAltaEspecialidadesCorto => 'Register specialties';

  @override
  String get admPasePrevio => 'Prior referral';

  @override
  String get admBuscarPorNombre => 'Search by name';

  @override
  String get admEscribeEspecialidad => 'Type a specialty name…';

  @override
  String get admSinEspecialidadesFiltros => 'No specialties match the filters.';

  @override
  String get admNoRequierePasePrevio => 'Doesn\'t require a prior referral';

  @override
  String get admNoEspecificado => 'Not specified';

  @override
  String get admConfirmarBaja => 'Confirm removal';

  @override
  String admConfirmarBajaTexto(String nombre) {
    return 'Do you want to remove $nombre? If they have history, the account is deactivated and their data is kept; if not, the record and its associated data are deleted.';
  }

  @override
  String get admDarDeBaja => 'Remove';

  @override
  String admUsuarioDadoDeBaja(String nombre) {
    return '$nombre was removed. Rule RN-09 was applied according to their history.';
  }

  @override
  String get admListadoUsuarios => 'List of users';

  @override
  String get admListadoUsuariosExplicacion =>
      'View and sort users by gender, name, ID number, email and type.';

  @override
  String get admNombreOApellido => 'First or last name';

  @override
  String get admBuscarPorCedula => 'Search by ID number';

  @override
  String get admBuscarPorCorreo => 'Search by email';

  @override
  String get admTodosLosTipos => 'All types';

  @override
  String get admCorreo => 'Email';

  @override
  String get admTipo => 'Type';

  @override
  String get admSinUsuariosDisponibles => 'There are no users available.';

  @override
  String get admSinUsuariosFiltros => 'No users match the filters.';

  @override
  String admIdCi(Object id, String cedula) {
    return 'ID $id · ID number $cedula';
  }

  @override
  String get admNoPuedesDarteDeBaja => 'You can\'t remove your own account';

  @override
  String admDarDeBajaA(String nombre) {
    return 'Remove $nombre';
  }

  @override
  String get admInicioDescripcion =>
      'Modules and features available to administrators.';

  @override
  String get admAltaConsultoriosDescripcion =>
      'Register an office by entering its number and the floor it\'s on.';

  @override
  String get admAltaEspecialidadesDescripcion =>
      'Add new specialties one by one or in bulk.';

  @override
  String get admAltaPacientesDescripcion =>
      'Add patients to the registry so they can sign up.';

  @override
  String get admAltaUsuariosDescripcion =>
      'Create accounts for administrators, staff and doctors.';

  @override
  String get admListadoEspecialidadesDescripcion =>
      'View the specialties and change the prior referral requirement.';

  @override
  String get admListadoUsuariosDescripcion =>
      'View users, combine gender, name, ID number and type filters, and sort the results.';

  @override
  String get admListadoConsultoriosDescripcion =>
      'View offices by floor, ID and number, and sort the results.';

  @override
  String get admEstadisticasDescripcion =>
      'View the number of bookings per month for a month or period.';

  @override
  String get admRegistroAuditoria => 'Audit log';

  @override
  String get admAuditoriaDescripcion =>
      'View users\' actions and filter by date, user and user type.';

  @override
  String get admVerNovedades => 'See news';

  @override
  String admTituloConsultorio(int numero, String piso) {
    return 'Office $numero - $piso';
  }

  @override
  String audImagenes(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String get audSeRegistro => 'Signed up in the system';

  @override
  String get audCreoCuenta => 'Created their access account';

  @override
  String get audActivoCuenta => 'Activated their account';

  @override
  String get audCanceloReserva => 'Cancelled a booking';

  @override
  String get audEmitioOrden => 'Issued an order';

  @override
  String get audSuspendioTurno => 'Suspended a shift';

  @override
  String get audRehabilitoTurno => 'Reopened a shift';

  @override
  String get audDioDeBajaUsuario => 'Removed a user';

  @override
  String get audReactivoUsuario => 'Reactivated a user';

  @override
  String get audConsumioPase => 'Used up a referral';

  @override
  String get audUsoPase => 'Used a referral in a booking';

  @override
  String get audLiberoPase => 'Released a referral';

  @override
  String audAgregoImagenes(String imagenes) {
    return 'Added $imagenes to an announcement';
  }

  @override
  String audQuitoImagenes(String imagenes) {
    return 'Removed $imagenes from an announcement';
  }

  @override
  String audCambioImagenes(int agregadas, int quitadas) {
    return 'Changed an announcement\'s images (added $agregadas, removed $quitadas)';
  }

  @override
  String audPublicoConImagenes(String imagenes) {
    return 'Published an announcement with $imagenes';
  }

  @override
  String audModificoAnuncioImagenes(String imagenes, int quitadas) {
    return 'Changed an announcement (added $imagenes, removed $quitadas)';
  }

  @override
  String get audQuitoSuFoto => 'Removed their profile photo';

  @override
  String get audCambioSuFoto => 'Changed their profile photo';

  @override
  String get audQuitoFotoOtro => 'Removed another user\'s profile photo';

  @override
  String get audCambioFotoOtro => 'Changed another user\'s profile photo';

  @override
  String get audModificoSusDatos => 'Changed their details';

  @override
  String get audModificoDatosOtro => 'Changed another user\'s details';

  @override
  String get audCreo => 'Created';

  @override
  String get audModifico => 'Changed';

  @override
  String get audElimino => 'Deleted';

  @override
  String audRegistroDe(String verbo, String tabla) {
    return '$verbo a $tabla record';
  }

  @override
  String audSistemaProceso(String proceso) {
    return 'System · $proceso';
  }

  @override
  String audUsuarioEliminado(Object id) {
    return 'User #$id (deleted account)';
  }

  @override
  String get audTurno => 'Shift';

  @override
  String get audReserva => 'Booking';

  @override
  String get audConsulta => 'Appointment';

  @override
  String get audPase => 'Referral';

  @override
  String get audFotoPerfil => 'Profile photo';

  @override
  String get comunSi => 'Yes';

  @override
  String get comunNo => 'No';

  @override
  String get audCreoReserva => 'Created a booking';

  @override
  String get audModificoReserva => 'Changed a booking';

  @override
  String get audEliminoReserva => 'Deleted a booking';

  @override
  String get audRegistroConsulta => 'Recorded an appointment';

  @override
  String get audModificoConsulta => 'Changed an appointment';

  @override
  String get audEliminoConsulta => 'Deleted an appointment';

  @override
  String get audOtorgoPase => 'Issued a referral';

  @override
  String get audModificoPase => 'Changed a referral';

  @override
  String get audEliminoPase => 'Deleted a referral';

  @override
  String get audAltaUsuario => 'Registered a user';

  @override
  String get audModificoUsuario => 'Changed a user\'s details';

  @override
  String get audEliminoUsuario => 'Deleted a user';

  @override
  String get audRegistroPaciente => 'Registered a patient';

  @override
  String get audModificoPaciente => 'Changed a patient\'s details';

  @override
  String get audEliminoPaciente => 'Deleted a patient';

  @override
  String get audRegistroMedico => 'Registered a doctor';

  @override
  String get audModificoMedico => 'Changed a doctor\'s details';

  @override
  String get audEliminoMedico => 'Deleted a doctor';

  @override
  String get audRegistroFuncionario => 'Registered a staff member';

  @override
  String get audModificoFuncionario => 'Changed a staff member\'s details';

  @override
  String get audEliminoFuncionario => 'Deleted a staff member';

  @override
  String get audRegistroAdministrador => 'Registered an administrator';

  @override
  String get audModificoAdministrador => 'Changed an administrator\'s details';

  @override
  String get audEliminoAdministrador => 'Deleted an administrator';

  @override
  String get audCreoEspecialidad => 'Created a specialty';

  @override
  String get audModificoEspecialidad => 'Changed a specialty';

  @override
  String get audEliminoEspecialidad => 'Deleted a specialty';

  @override
  String get audAsignoEspecialidad => 'Assigned a specialty to a doctor';

  @override
  String get audModificoEspecialidadMedico => 'Changed a doctor\'s specialty';

  @override
  String get audQuitoEspecialidad => 'Removed a specialty from a doctor';

  @override
  String get audCreoConsultorio => 'Created an office';

  @override
  String get audModificoConsultorio => 'Changed an office';

  @override
  String get audEliminoConsultorio => 'Deleted an office';

  @override
  String get audCreoTurno => 'Created a shift';

  @override
  String get audModificoTurno => 'Changed a shift';

  @override
  String get audEliminoTurno => 'Deleted a shift';

  @override
  String get audPublicoAnuncio => 'Published an announcement';

  @override
  String get audModificoAnuncio => 'Changed an announcement';

  @override
  String get audEliminoAnuncio => 'Deleted an announcement';

  @override
  String get audAgregoImagen => 'Added an image to an announcement';

  @override
  String get audModificoImagen => 'Changed an announcement image';

  @override
  String get audQuitoImagen => 'Removed an image from an announcement';

  @override
  String get audAgregoAntecedente => 'Added an illness or allergy to a patient';

  @override
  String get audModificoAntecedente =>
      'Changed a patient\'s illness or allergy';

  @override
  String get audQuitoAntecedente =>
      'Removed an illness or allergy from a patient';

  @override
  String get audEspecialidadMedico => 'Doctor\'s specialty';

  @override
  String get audAnuncio => 'Announcement';

  @override
  String get audImagenAnuncio => 'Announcement image';

  @override
  String get audEnfermedadAlergia => 'Illness or allergy';

  @override
  String get canAntelacion48 =>
      'You can only cancel at least 48 hours before the appointment.';

  @override
  String get canYaCancelada => 'The booking was already cancelled.';

  @override
  String get canOrdenEmitida =>
      'The order was already issued and can\'t be cancelled.';

  @override
  String get canExpiro =>
      'The booking expired because the patient didn\'t show up in time, and it can\'t be cancelled.';

  @override
  String get canYaRealizada =>
      'The appointment already took place and can\'t be cancelled.';

  @override
  String get domConsultaMedica => 'Medical appointment';

  @override
  String get domNotificacion => 'Notification';

  @override
  String get domPaseVigente => 'Valid';

  @override
  String get domPaseVencido => 'Expired';

  @override
  String get domPaseUtilizado => 'Used';

  @override
  String get domReservado => 'Booked';

  @override
  String get domCancelado => 'Cancelled';

  @override
  String get domEmitido => 'Issued';

  @override
  String get domExpirado => 'Expired';

  @override
  String get domCancelada => 'Cancelled';

  @override
  String get domEmitida => 'Issued';

  @override
  String get domExpirada => 'Expired';

  @override
  String get domDisponible => 'Available';

  @override
  String get domSuspendidoTemporal => 'Temporarily suspended';

  @override
  String get domSuspendidoPermanente => 'Permanently suspended';

  @override
  String domHorarioRango(String horaInicioCorta, String horaFinCorta) {
    return '$horaInicioCorta to $horaFinCorta';
  }

  @override
  String get domFotoFormatos => 'JPG, PNG or WEBP · up to 2 MB';

  @override
  String get domFotoObligatoria =>
      'The profile photo is required and can\'t be empty.';

  @override
  String get domFotoPeso => 'The profile photo can be up to 2 MB.';

  @override
  String get domFotoTipo =>
      'The profile photo must be a valid JPG, PNG or WEBP image.';

  @override
  String get datSesionNoValidada => 'The session couldn\'t be validated.';

  @override
  String get datRecursoNoEncontrado => 'The requested resource wasn\'t found.';

  @override
  String get datConflicto => 'The operation conflicts with existing data.';

  @override
  String get datProblemaServidor => 'A server problem occurred.';

  @override
  String get datDatosInvalidos => 'The data sent isn\'t valid.';

  @override
  String get datRegistroSinConfirmar =>
      'We couldn\'t confirm the sign-up. Contact user support before trying again.';

  @override
  String datRegistroCompletado(String nombre, String apellido, String correo) {
    return 'Sign-up completed for $nombre $apellido ($correo).';
  }

  @override
  String get datCuentaCreadaSinSesion =>
      'Your account was created, but you couldn\'t be signed in. Sign in with your email and password.';

  @override
  String get datTuCorreo => 'your email';

  @override
  String get errErrorInterno => 'Internal server error.';

  @override
  String get errSolicitudCamposInvalidos =>
      'The request contains invalid fields.';

  @override
  String errCampoInvalido(String campo, String detalle) {
    return 'The field \'$campo\' isn\'t valid.';
  }

  @override
  String get errJsonInvalido => 'The request body isn\'t valid JSON.';

  @override
  String errParametroInvalido(String parametro) {
    return 'The value of the parameter \'$parametro\' isn\'t valid.';
  }

  @override
  String errParametroFaltante(String parametro) {
    return 'The required parameter \'$parametro\' is missing.';
  }

  @override
  String errMetodoNoPermitido(String metodo) {
    return 'The $metodo method isn\'t allowed for this route.';
  }

  @override
  String get errArchivoDemasiadoGrande =>
      'Each file can be up to 50 MB and the whole upload up to 100 MB.';

  @override
  String get errTokenVencido => 'The session token has expired.';

  @override
  String get errTokenInvalido => 'The session token isn\'t valid.';

  @override
  String get errTokenRequerido => 'A valid Bearer token is required.';

  @override
  String get errRolNoPermitido =>
      'The token\'s role doesn\'t allow this operation.';

  @override
  String get errFallaAutenticacion =>
      'The authentication service failed. Try again later.';

  @override
  String errFallaAlmacenamiento(String status) {
    return 'The file storage service failed. Try again later.';
  }

  @override
  String errFallaCorreo(String status, String respuesta) {
    return 'The email service failed. Try again later.';
  }

  @override
  String errFallaPush(String codigo, String causa) {
    return 'The notification service failed.';
  }

  @override
  String get errCanalInvalido => 'The channel must be WEB or MOVIL.';

  @override
  String errPaginaInvalida(String maximo) {
    return 'The page must not be negative and the size must be between 1 and $maximo.';
  }

  @override
  String get errOrdenInvalido => 'The order must be ASC or DESC.';

  @override
  String get errTurnoNoCoincide =>
      'The shift in the body must match the shift in the route.';

  @override
  String get errCampoOrdenNoPermitido => 'The sort field isn\'t allowed.';

  @override
  String get errCsvSoloAdministrador =>
      'Only an administrator can import CSV files.';

  @override
  String get errCuentaNoActivada =>
      'The account hasn\'t been activated yet. Activate it from the link sent to your email.';

  @override
  String get errCredencialesInvalidas => 'The email or password is incorrect.';

  @override
  String get errCorreoYaRegistrado =>
      'The email is already linked to an account.';

  @override
  String get errCuentaYaActivada =>
      'The account is already activated: you don\'t need a new activation link.';

  @override
  String get errClaveIgualActual =>
      'The new password must be different from the current one.';

  @override
  String get errClaveInsegura =>
      'The new password doesn\'t meet the minimum security requirements.';

  @override
  String get errReautenticacionRequerida =>
      'For security, sign out and sign back in before changing your password.';

  @override
  String get errSesionInvalida =>
      'The session is no longer valid. Sign in again.';

  @override
  String get errCredencialesObligatorias =>
      'The email and password are required.';

  @override
  String get errCuentaDadaDeBaja =>
      'The account was removed. Contact the institution.';

  @override
  String get errCanalNoPermitido =>
      'The mobile app is only for patients. Sign in from the web.';

  @override
  String get errSinSesionParaCerrar => 'There\'s no session to close.';

  @override
  String get errClavesObligatorias =>
      'The current and new passwords are required.';

  @override
  String get errClaveActualIncorrecta => 'The current password is incorrect.';

  @override
  String get errCorreoInvalido => 'Enter a valid email.';

  @override
  String get errEnlaceRecuperacionInvalido => 'The recovery link is invalid.';

  @override
  String get errClaveNuevaObligatoria => 'The new password is required.';

  @override
  String errClaveNuevaCorta(String minimo) {
    return 'The new password must have at least $minimo characters.';
  }

  @override
  String get errEnlaceActivacionInvalido => 'The activation link is invalid.';

  @override
  String get errEnlaceSinCuenta =>
      'The link doesn\'t belong to an account in the system.';

  @override
  String get errSesionCerrada =>
      'The session was closed or is no longer valid.';

  @override
  String get errSesionCuentaInactiva =>
      'The session doesn\'t belong to an active account.';

  @override
  String get errSesionSinDosPasos =>
      'The session didn\'t complete two-step verification.';

  @override
  String get errSesionSinUsuario =>
      'The session doesn\'t identify a valid user.';

  @override
  String get errSesionPerfilNoAutorizado =>
      'The session doesn\'t have a profile authorized for this operation.';

  @override
  String get errSesionUsuarioInactivo =>
      'The session doesn\'t belong to an active user.';

  @override
  String get errUsuarioSesionInexistente =>
      'The session\'s user doesn\'t exist.';

  @override
  String get errAuditoriaTablaInvalida =>
      'The table must be a lowercase name, such as usuario or reserva_orden.';

  @override
  String get errAuditoriaFilaSinTabla =>
      'To filter by row you must enter the table.';

  @override
  String get errAuditoriaUsuarioInvalido => 'The user must be a positive id.';

  @override
  String get errAuditoriaFilaInvalida => 'The row must be a positive id.';

  @override
  String get errAccesosPacienteInvalido => 'The patient must be a positive id.';

  @override
  String get errFechasInvertidas =>
      'The from date can\'t be after the to date.';

  @override
  String errAuditoriaBusquedaLarga(String maximo) {
    return 'The user search allows up to $maximo characters.';
  }

  @override
  String get errAnuncioDatosObligatorios =>
      'The announcement details are required.';

  @override
  String errAnuncioInexistente(String id) {
    return 'Announcement $id doesn\'t exist.';
  }

  @override
  String get errAnuncioArchivoAjeno =>
      'One of the files to delete doesn\'t belong to the announcement.';

  @override
  String get errAnuncioSoloFuncionario =>
      'Only a staff member can publish, edit or delete announcements.';

  @override
  String get errAnuncioTituloObligatorio =>
      'The announcement title is required.';

  @override
  String errAnuncioTituloLargo(String maximo) {
    return 'The title can\'t be longer than $maximo characters.';
  }

  @override
  String get errAnuncioVacio =>
      'The announcement must have text or at least one image or video.';

  @override
  String errAnuncioDemasiadosArchivos(String maximo) {
    return 'The announcement allows up to $maximo files, counting images and videos.';
  }

  @override
  String get errAnuncioArchivoIlegible => 'One of the files couldn\'t be read.';

  @override
  String get errAnuncioImagenPesada => 'Each image can be up to 5 MB.';

  @override
  String get errAnuncioVideoPesado => 'Each video can be up to 50 MB.';

  @override
  String get errAnuncioFormatoInvalido =>
      'Images must be JPG, PNG or WEBP, and videos MP4 or WEBM.';

  @override
  String get errEspecialidadDatosObligatorios =>
      'The specialty registration request can\'t be empty.';

  @override
  String get errEspecialidadNombreObligatorio =>
      'The specialty name is required.';

  @override
  String get errEspecialidadNombreLargo =>
      'The specialty name can\'t be longer than 100 characters.';

  @override
  String errEspecialidadDuplicada(String nombre) {
    return 'A specialty with the name $nombre already exists.';
  }

  @override
  String get errEspecialidadPaseObligatorio =>
      'The specialty and the new prior referral value are required.';

  @override
  String get errEspecialidadInexistente =>
      'The requested specialty doesn\'t exist.';

  @override
  String get errEspecialidadPaseSoloAdmin =>
      'Only an administrator can set a specialty\'s prior referral.';

  @override
  String get errPacienteDatosObligatorios =>
      'The patient registration request can\'t be empty.';

  @override
  String errPacienteDuplicado(String cedula) {
    return 'A patient with the ID number $cedula already exists.';
  }

  @override
  String get errCorreoDeOtroUsuario =>
      'The email is already linked to another user.';

  @override
  String get errPacienteOCorreoDuplicado =>
      'A patient with that ID number or a user with that email already exists.';

  @override
  String get errConsultorioDatosObligatorios =>
      'The office registration request can\'t be empty.';

  @override
  String get errConsultorioNumeroInvalido =>
      'The office number must be a positive whole number.';

  @override
  String get errConsultorioPisoNegativo =>
      'The office floor can\'t be negative.';

  @override
  String get errConsultorioUbicacionLarga =>
      'The location can\'t be longer than 100 characters.';

  @override
  String errConsultorioDuplicado(String numero, String piso) {
    return 'An office with number $numero already exists on floor $piso.';
  }

  @override
  String errContactoNombreLargo(String maximo) {
    return 'The name can have up to $maximo characters.';
  }

  @override
  String errContactoMensajeLargo(String maximo) {
    return 'The message can have up to $maximo characters.';
  }

  @override
  String get errDemasiadosMensajes =>
      'Too many messages were sent. Try again later.';

  @override
  String get errCsvObligatorio =>
      'The CSV file is required and can\'t be empty.';

  @override
  String get errCsvExtension =>
      'The selected file must have the .csv extension.';

  @override
  String get errCsvSinEncabezado => 'The CSV file has no header.';

  @override
  String get errCsvCodificacion => 'The CSV file must be UTF-8 encoded.';

  @override
  String get errCsvIlegible => 'The CSV file couldn\'t be read.';

  @override
  String errCsvEncabezadoInvalido(String columnas) {
    return 'The header doesn\'t match the expected format: $columnas.';
  }

  @override
  String get errCsvComillas => 'The CSV has characters after a quoted field.';

  @override
  String get errDosPasosYaActiva => 'Two-step verification is already on.';

  @override
  String get errDosPasosNoActiva => 'Two-step verification isn\'t on.';

  @override
  String get errDemasiadosCodigos =>
      'Too many codes were sent in the last hour. Wait a while and try again.';

  @override
  String get errCodigoDosPasosFaltante =>
      'Enter the 6-digit code we emailed you.';

  @override
  String get errCodigoDosPasosVencido =>
      'The code expired or is no longer valid. Request a new one.';

  @override
  String get errClaveFaltante => 'Enter your password.';

  @override
  String get errClaveIncorrecta => 'The password is incorrect.';

  @override
  String errAnioFueraDeRango(String minimo, String maximo) {
    return 'The year must be between $minimo and $maximo.';
  }

  @override
  String get errFechasObligatorias => 'The from and to dates are required.';

  @override
  String errPeriodoFueraDeRango(String minimo, String maximo) {
    return 'The period must be between the years $minimo and $maximo.';
  }

  @override
  String get errCedulaNoValidada =>
      'The patient\'s ID number couldn\'t be validated.';

  @override
  String get errReservaInexistente => 'The given booking doesn\'t exist.';

  @override
  String get errReservaDeOtroMedico =>
      'The booking doesn\'t belong to a shift of the signed-in doctor.';

  @override
  String get errReservaDeOtroPaciente =>
      'The booking doesn\'t belong to the given patient.';

  @override
  String get errConsultaSinOrden =>
      'An appointment can only be recorded for a booking whose order was issued at the front desk.';

  @override
  String get errConsultaNoRealizada =>
      'That booking\'s appointment hasn\'t taken place yet.';

  @override
  String get errConsultaOtroDia =>
      'The appointment can only be recorded on the same day as the booking.';

  @override
  String get errConsultaYaRegistrada =>
      'The booking already has a recorded appointment.';

  @override
  String get errPasesVacios => 'Add at least one referral.';

  @override
  String get errPacienteConsultaInactivo =>
      'The appointment\'s patient isn\'t active.';

  @override
  String get errConsultaIdObligatorio =>
      'The appointment identifier is required.';

  @override
  String get errConsultaInexistente => 'The appointment doesn\'t exist.';

  @override
  String get errSoloMedico =>
      'Only a signed-in doctor can perform this operation.';

  @override
  String get errSesionSinMedico =>
      'The session doesn\'t identify a valid doctor.';

  @override
  String get errSesionMedicoInactivo =>
      'The session doesn\'t belong to an active doctor.';

  @override
  String get errConsultaDatosObligatorios =>
      'The ID number, booking, reason, diagnosis, treatment and follow-up instructions are required.';

  @override
  String errConsultaCampoLargo(String maximo) {
    return 'Each appointment field allows at most $maximo characters.';
  }

  @override
  String get errAntecedentesDemasiados =>
      'Too many changes to the patient\'s illnesses or allergies.';

  @override
  String get errAntecedenteVacio =>
      'The name of an illness or allergy can\'t be empty.';

  @override
  String errAntecedenteLargo(String maximo) {
    return 'The name of an illness or allergy allows at most $maximo characters.';
  }

  @override
  String get errPacienteIdObligatorio => 'The patient identifier is required.';

  @override
  String get errHistoriaDeOtroMedico =>
      'You can only view the medical records of your patients.';

  @override
  String get errNotificacionInexistente => 'The notification doesn\'t exist.';

  @override
  String get errPacienteANotificarInexistente =>
      'The patient to notify doesn\'t exist.';

  @override
  String errPaseFueraDePlazo(String dias) {
    return 'Referrals can only be issued up to $dias days after the appointment.';
  }

  @override
  String get errPaseSinEspecialidad => 'Enter the specialty of each referral.';

  @override
  String errPaseNoRequerido(String especialidad) {
    return 'The specialty $especialidad doesn\'t require a referral.';
  }

  @override
  String errPaseDuplicado(String especialidad) {
    return 'There\'s more than one referral for the specialty $especialidad.';
  }

  @override
  String get errPaseVigenciaObligatoria =>
      'The referral\'s validity is required.';

  @override
  String errPaseVigenciaInvalida(String minimo, String maximo) {
    return 'The referral must be valid for $minimo to $maximo months.';
  }

  @override
  String get errPaseSinConsulta =>
      'To issue a referral, the patient must have an appointment recorded with you.';

  @override
  String get errPaseSoloMedico =>
      'Only a signed-in doctor can issue referrals.';

  @override
  String get errPaseCedulaEspecialidadObligatorias =>
      'The patient\'s ID number and the specialty are required.';

  @override
  String errSoloPaciente(String accion) {
    return 'Only a signed-in patient can do this.';
  }

  @override
  String get errSesionSinPaciente =>
      'The session doesn\'t identify a valid patient.';

  @override
  String errSoloPacienteActivo(String accion) {
    return 'Only a patient with an active account can do this.';
  }

  @override
  String get errReservaDatosObligatorios =>
      'The shift, date and time are required.';

  @override
  String get errTurnoInexistente => 'The requested shift doesn\'t exist.';

  @override
  String get errTurnoIncompleto =>
      'The shift doesn\'t have a doctor and specialty set.';

  @override
  String get errEspecialidadTurnoInexistente =>
      'The shift\'s specialty no longer exists.';

  @override
  String get errReservaDuplicada =>
      'You already have a booking for that shift on that date.';

  @override
  String get errTurnoSinCupos => 'The shift has no openings for that date.';

  @override
  String get errHoraFueraDeGrilla =>
      'The given time doesn\'t match the shift\'s schedule.';

  @override
  String get errHoraNoDisponible =>
      'The selected time is no longer available for that date.';

  @override
  String get errPaseRequerido =>
      'The specialty requires an active, valid referral.';

  @override
  String get errTurnoHoyCerrado =>
      'Today\'s shift no longer accepts bookings: there\'s no time left to check in at the front desk.';

  @override
  String get errTurnoNoDisponibleFecha =>
      'The shift isn\'t available on the given date.';

  @override
  String get errReservaIdObligatorio => 'The booking identifier is required.';

  @override
  String get errReservaExpiradaNoCancelable =>
      'The booking expired because the patient didn\'t show up in time, and it can\'t be cancelled.';

  @override
  String get errCancelacionFueraDePlazo =>
      'You can only cancel at least 48 hours before the appointment.';

  @override
  String get errOrdenIdObligatorio => 'The order identifier is required.';

  @override
  String get errOrdenInexistente =>
      'The identifier doesn\'t match a valid order.';

  @override
  String get errOrdenOtroDia =>
      'The order isn\'t for today and can\'t be issued.';

  @override
  String get errReservaExpirada =>
      'The booking expired: the patient didn\'t check in at least 15 minutes before the appointment.';

  @override
  String get errOrdenYaEmitida =>
      'The order was already issued or the booking was cancelled.';

  @override
  String get errOrdenTurnoInvalido =>
      'The booking doesn\'t have a valid shift to issue the order.';

  @override
  String get errOrdenFueraDePlazo =>
      'The order can\'t be issued: the patient must check in at least 15 minutes before the appointment.';

  @override
  String get errOrdenPaseInexistente =>
      'The referral linked to the booking no longer exists.';

  @override
  String get errOrdenPaseNoDisponible =>
      'The linked referral is no longer available for this order.';

  @override
  String get errSoloFuncionario =>
      'Only a signed-in staff member can issue orders.';

  @override
  String get errSesionSinFuncionario =>
      'The session doesn\'t identify a valid staff member.';

  @override
  String get errSoloFuncionarioActivo =>
      'Only an active staff member can issue orders.';

  @override
  String get errConsultorioInexistente => 'The selected office doesn\'t exist.';

  @override
  String get errEspecialidadNoAsignada =>
      'The specialty isn\'t assigned to the selected doctor.';

  @override
  String get errConsultorioOcupado =>
      'The office is already taken on that day and time.';

  @override
  String get errMedicoOcupado =>
      'The doctor already has a shift on that day and time.';

  @override
  String get errSuspensionTipoObligatorio => 'The suspension type is required.';

  @override
  String get errSuspensionDatosObligatorios =>
      'The shift, type, confirmed date and bookings fingerprint from the preview are required.';

  @override
  String get errSuspensionReservasCambiaron =>
      'The bookings changed since the preview. Preview the suspension again.';

  @override
  String get errSuspensionFechaNoCoincide =>
      'The confirmed date doesn\'t match the effective date calculated for the current bookings.';

  @override
  String get errTurnoYaHabilitado =>
      'The shift is already open: only suspended shifts can be reopened.';

  @override
  String get errHorarioInvertido =>
      'The start time must be before the end time.';

  @override
  String get errConsultorioIdObligatorio =>
      'The office identifier is required.';

  @override
  String get errTurnosVacios => 'Enter at least one shift.';

  @override
  String errDemasiadosTurnos(String maximo) {
    return 'You can view up to $maximo shifts at a time.';
  }

  @override
  String errAgendaDemasiadosDias(String maximo) {
    return 'The schedule covers at most $maximo days.';
  }

  @override
  String get errPacientesTurnoNoAutorizado =>
      'Only doctors and staff can view a shift\'s patients.';

  @override
  String get errFechaObligatoria => 'The date is required.';

  @override
  String get errPacientesTurnoOtroMedico =>
      'Only the doctor assigned to the shift can view its patients.';

  @override
  String get errTurnoDatosObligatorios => 'All the shift details are required.';

  @override
  String get errTurnoHorasInvalidas =>
      'The shift\'s times must be on the hour or half hour (00 or 30 minutes).';

  @override
  String get errRangoReservasInvalido =>
      'The bookings amount range isn\'t valid.';

  @override
  String get errMedicoInexistente => 'The selected doctor doesn\'t exist.';

  @override
  String get errMedicoInactivo => 'The selected user isn\'t an active doctor.';

  @override
  String get errPerfilDatosObligatorios =>
      'The profile details can\'t be empty.';

  @override
  String get errPerfilAjeno => 'You can only edit your own profile.';

  @override
  String errTelefonoLargo(String maximo) {
    return 'The phone number can\'t be longer than $maximo characters.';
  }

  @override
  String errDomicilioLargo(String maximo) {
    return 'The address can\'t be longer than $maximo characters.';
  }

  @override
  String get errPreferenciaSoloPacientes =>
      'The notifications preference only applies to patients.';

  @override
  String get errRegistroDatosObligatorios =>
      'The sign-up details are required.';

  @override
  String get errCedulaNoEnPadron =>
      'The ID number doesn\'t match a patient in the registry.';

  @override
  String get errPacienteYaRegistrado =>
      'The patient already has a registered account.';

  @override
  String get errCedulaOCorreoRegistrado =>
      'The ID number or email already has a registered account.';

  @override
  String get errCedulaInvalida => 'The ID number must have 7 or 8 digits.';

  @override
  String get errClaveObligatoria => 'The password is required.';

  @override
  String get errClaveCorta => 'The password must have at least 8 characters.';

  @override
  String get errAltaDatosObligatorios =>
      'The registration details are required.';

  @override
  String get errPerfilObligatorio => 'The profile is required.';

  @override
  String get errAltaPacientePorPadron =>
      'Patients are registered through the patient registry.';

  @override
  String get errNombreObligatorio => 'The first name is required.';

  @override
  String get errApellidoObligatorio => 'The last name is required.';

  @override
  String errCorreoFueraDeDominio(String dominio) {
    return 'The email must belong to the institutional domain $dominio.';
  }

  @override
  String get errEspecialidadObligatoriaMedico =>
      'The specialty is required for the doctor profile.';

  @override
  String get errUsuarioCedulaDuplicada =>
      'A user with that ID number already exists for that profile.';

  @override
  String get errUsuarioCorreoDuplicado =>
      'A user with that email already exists.';

  @override
  String get errUsuarioIdObligatorio => 'The user ID is required.';

  @override
  String get errUsuarioInexistente => 'The user doesn\'t exist.';

  @override
  String get errPacienteActivacionPorSitio =>
      'Patients aren\'t activated by link: they complete their sign-up on the site.';

  @override
  String get errCuentaYaActiva => 'The account is already active.';

  @override
  String get errCuentaSinAutenticacion =>
      'The account has no user in the authentication service: it must be removed and registered again.';

  @override
  String get errBajaPropia => 'You can\'t remove yourself.';

  @override
  String get errFotoObligatoria =>
      'The profile photo is required and can\'t be empty.';

  @override
  String get errFotoPesada => 'The profile photo can be up to 2 MB.';

  @override
  String get errFotoIlegible => 'The profile photo couldn\'t be read.';

  @override
  String get errFotoFormato =>
      'The profile photo must be a valid JPG, PNG or WEBP image.';

  @override
  String get errFotoTipoNoCoincide =>
      'The photo\'s declared type doesn\'t match its actual content.';

  @override
  String get datSinConexion => 'Couldn\'t connect to the server.';

  @override
  String get errPrivacidadNoAceptada =>
      'To sign up you must accept the privacy policy.';

  @override
  String get privTitulo => 'Privacy policy';

  @override
  String privVigenteDesde(String fecha) {
    return 'In effect since $fecha';
  }

  @override
  String get privAceptoLa => 'I have read and accept the';

  @override
  String get privEnlace => 'privacy policy';

  @override
  String get privDebesAceptar =>
      'To create your account you must accept the privacy policy.';

  @override
  String get privAvisoTitulo => 'Privacy policy';

  @override
  String get privAvisoTexto =>
      'To keep using MediSync, please read and accept our privacy policy. It explains what data about you we keep, who can see it and what your rights are.';

  @override
  String get privLeer => 'Read the policy';

  @override
  String get privAcepto => 'I accept';

  @override
  String get privErrorAceptar =>
      'Your acceptance couldn\'t be saved. Please try again.';

  @override
  String get privIntro =>
      'This policy explains how your personal data is handled in MediSync, under Uruguay\'s Personal Data Protection Law 18.331 and Patients\' Rights Law 18.335.';

  @override
  String get privSecResponsableTitulo => '1. Who is responsible for your data';

  @override
  String get privSecResponsableTexto =>
      'The healthcare institution that treats you is responsible for your data. MediSync is the system it uses to manage your bookings, shifts and medical record. You can reach the institution through the Contact form.';

  @override
  String get privSecDatosTitulo => '2. What data we keep';

  @override
  String get privSecDatosTexto =>
      '• Identification and contact: ID number, name, email, phone, address, gender, date of birth and profile photo.\n• Your schedule: bookings, shifts, orders and referrals.\n• Your medical record: reason for each visit, diagnosis, treatment, instructions, conditions and allergies. These are health data, which the law considers sensitive.\n• Security data: sessions, verification codes and your device identifier for notifications.';

  @override
  String get privSecFinesTitulo => '3. What we use it for';

  @override
  String get privSecFinesTexto =>
      'To care for you: scheduling your visits, issuing your orders and keeping your medical record. Also to remind you of your visits and referrals, protect your account and produce internal statistics that don\'t identify you. We don\'t use your data for advertising and we don\'t sell it.';

  @override
  String get privSecAccesoTitulo => '4. Who can see it';

  @override
  String get privSecAccesoTexto =>
      '• You see all your data and your medical record.\n• A doctor only sees your medical record if you have or had a booking with them.\n• Staff manage shifts and orders and don\'t see your medical record.\n• Administrators manage the system and don\'t see your medical record.\nEvery time someone other than you views your medical record, it is logged.';

  @override
  String get privSecExteriorTitulo =>
      '5. Services we use and data outside Uruguay';

  @override
  String get privSecExteriorTexto =>
      'To work, MediSync uses these services, all in the United States: Supabase (database and accounts), Render (server), Resend (email), Google Firebase (phone notifications) and GitHub (encrypted backups). By accepting this policy you authorize your data to be stored and processed in those services, with the safeguards required by Uruguayan law.';

  @override
  String get privSecConservacionTitulo => '6. How long we keep it';

  @override
  String get privSecConservacionTexto =>
      'Your medical record is kept even if you close your account, because health regulations require it. The rest of your data is kept while you have an account with the institution.';

  @override
  String get privSecDerechosTitulo => '7. Your rights';

  @override
  String get privSecDerechosTexto =>
      'You can request access to, correction, update or deletion of your data. You can always see your medical record in the app, and you can edit your phone, address and gender in your profile. For anything else, write through the Contact form: the institution has five business days to reply. Your medical record can\'t be deleted, because it must be kept. If you aren\'t satisfied, you can file a complaint with the Personal Data Regulatory and Control Unit (URCDP).';

  @override
  String get privSecSeguridadTitulo => '8. How we protect your data';

  @override
  String get privSecSeguridadTexto =>
      'Your password is stored encrypted and no one can see it. You can turn on two-step verification. All communication is encrypted, the database isn\'t reachable from the Internet and backups are stored encrypted.';

  @override
  String get privSecCambiosTitulo => '9. Changes to this policy';

  @override
  String get privSecCambiosTexto =>
      'If the policy changes, we\'ll ask you to read and accept it again the next time you sign in.';

  @override
  String get privSecConsentimientoTitulo => '10. Your consent';

  @override
  String get privSecConsentimientoTexto =>
      'By accepting, you give your express consent for the institution to process your data, including health data, for the purposes described in this policy.';

  @override
  String get admAuditoriaCambios => 'Changes';

  @override
  String get admAuditoriaAccesos => 'Medical record access';

  @override
  String get admAccesosExplicacion =>
      'Every time a doctor or staff member opens a medical record, its illnesses and allergies, or a consultation\'s details, it\'s logged, even if the system denied it. Patients reading their own record aren\'t logged.';

  @override
  String get admAccesosCedula => 'Patient\'s ID number';

  @override
  String get admAccesosCedulaAyuda => '7 or 8 digits, no dots or dash';

  @override
  String get admAccesosResultado => 'Result';

  @override
  String get admAccesosPermitidos => 'Allowed';

  @override
  String get admAccesosDenegados => 'Denied';

  @override
  String admAccesosCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad accesses logged',
      one: '1 access logged',
    );
    return '$_temp0';
  }

  @override
  String get admSinAccesos => 'No accesses have been logged yet.';

  @override
  String get admSinAccesosFiltros => 'No accesses match these filters.';

  @override
  String get accesoPermitido => 'Allowed';

  @override
  String get accesoDenegado => 'Denied';

  @override
  String get accesoRecursoHistoria => 'Medical record';

  @override
  String get accesoRecursoAntecedentes => 'Illnesses and allergies';

  @override
  String accesoRecursoConsulta(int id) {
    return 'Consultation #$id';
  }

  @override
  String accesoUsuarioEliminado(int id) {
    return 'Deleted user (id $id)';
  }

  @override
  String get accesoPacienteDesconocido => 'Unknown patient';

  @override
  String get pacQuienVioMiHistoria => 'Who viewed my medical record';

  @override
  String get pacQuienVioExplicacion =>
      'Doctors and staff who opened your medical record, your illnesses and allergies, or a consultation\'s details.';

  @override
  String get pacSinAccesos => 'Nobody else has viewed your medical record yet.';
}
