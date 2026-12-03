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
}
