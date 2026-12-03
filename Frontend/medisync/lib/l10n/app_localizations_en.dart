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
}
