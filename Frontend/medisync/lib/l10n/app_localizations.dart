import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Opción del selector de idioma que sigue el idioma del dispositivo.
  ///
  /// In es, this message translates to:
  /// **'Automático (idioma del dispositivo)'**
  String get idiomaAutomatico;

  /// Aviso cuando falla el guardado de la preferencia de idioma.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el idioma.'**
  String get idiomaNoGuardado;

  /// No description provided for @temaCambiarAClaro.
  ///
  /// In es, this message translates to:
  /// **'Cambiar a modo claro'**
  String get temaCambiarAClaro;

  /// No description provided for @temaCambiarAOscuro.
  ///
  /// In es, this message translates to:
  /// **'Cambiar a modo oscuro'**
  String get temaCambiarAOscuro;

  /// No description provided for @temaModoOscuro.
  ///
  /// In es, this message translates to:
  /// **'Modo oscuro'**
  String get temaModoOscuro;

  /// No description provided for @temaModoClaro.
  ///
  /// In es, this message translates to:
  /// **'Modo claro'**
  String get temaModoClaro;

  /// No description provided for @temaNoGuardado.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el modo de color.'**
  String get temaNoGuardado;

  /// No description provided for @temaNoCargado.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la preferencia de color.'**
  String get temaNoCargado;

  /// No description provided for @preferenciasTitulo.
  ///
  /// In es, this message translates to:
  /// **'Preferencias'**
  String get preferenciasTitulo;

  /// No description provided for @preferenciasDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Elige qué avisos recibes, cómo se ve la aplicación y en qué idioma se muestra.'**
  String get preferenciasDescripcion;

  /// No description provided for @preferenciasNotificaciones.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get preferenciasNotificaciones;

  /// No description provided for @preferenciasCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando preferencias'**
  String get preferenciasCargando;

  /// No description provided for @preferenciasApariencia.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get preferenciasApariencia;

  /// No description provided for @preferenciasModoOscuroAyuda.
  ///
  /// In es, this message translates to:
  /// **'Muestra la aplicación con colores oscuros, más cómodos con poca luz.'**
  String get preferenciasModoOscuroAyuda;

  /// No description provided for @preferenciasIdioma.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get preferenciasIdioma;

  /// No description provided for @preferenciasIdiomaApp.
  ///
  /// In es, this message translates to:
  /// **'Idioma de la aplicación'**
  String get preferenciasIdiomaApp;

  /// No description provided for @preferenciasIdiomaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Textos de menús, pantallas y avisos. En automático se usa el idioma del dispositivo.'**
  String get preferenciasIdiomaAyuda;

  /// No description provided for @comunCorreoElectronico.
  ///
  /// In es, this message translates to:
  /// **'Correo electrónico'**
  String get comunCorreoElectronico;

  /// No description provided for @comunContrasena.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get comunContrasena;

  /// No description provided for @comunMostrarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get comunMostrarContrasena;

  /// No description provided for @comunOcultarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get comunOcultarContrasena;

  /// No description provided for @comunVerificacionDosPasos.
  ///
  /// In es, this message translates to:
  /// **'Verificación en dos pasos'**
  String get comunVerificacionDosPasos;

  /// No description provided for @comunVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get comunVolver;

  /// No description provided for @comunNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get comunNombre;

  /// No description provided for @comunEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get comunEnviar;

  /// No description provided for @loginTitulo.
  ///
  /// In es, this message translates to:
  /// **'Te damos la bienvenida'**
  String get loginTitulo;

  /// No description provided for @loginAccion.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get loginAccion;

  /// No description provided for @loginSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tus datos para iniciar sesión'**
  String get loginSubtitulo;

  /// No description provided for @loginPlaceholderCorreo.
  ///
  /// In es, this message translates to:
  /// **'tunombre@dominio.com'**
  String get loginPlaceholderCorreo;

  /// No description provided for @loginOlvidePassword.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get loginOlvidePassword;

  /// No description provided for @loginIngresar.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get loginIngresar;

  /// No description provided for @loginPieRegistro.
  ///
  /// In es, this message translates to:
  /// **'¿Todavía no tienes cuenta?'**
  String get loginPieRegistro;

  /// No description provided for @loginAccionRegistro.
  ///
  /// In es, this message translates to:
  /// **'Regístrate'**
  String get loginAccionRegistro;

  /// No description provided for @loginValidacionCorreo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un correo válido.'**
  String get loginValidacionCorreo;

  /// No description provided for @loginValidacionClave.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una contraseña.'**
  String get loginValidacionClave;

  /// No description provided for @loginBannerValidacion.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu correo y contraseña para continuar.'**
  String get loginBannerValidacion;

  /// No description provided for @loginErrorServidor.
  ///
  /// In es, this message translates to:
  /// **'No es posible iniciar sesión en este momento.'**
  String get loginErrorServidor;

  /// No description provided for @loginPerfilNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'El uso de la aplicación móvil es exclusivo de los pacientes. Para ingresar con este usuario, usa la versión web.'**
  String get loginPerfilNoPermitido;

  /// No description provided for @loginExplicacionCodigo.
  ///
  /// In es, this message translates to:
  /// **'Enviamos un código de 6 dígitos a {correo}. Vence en 10 minutos.'**
  String loginExplicacionCodigo(String correo);

  /// No description provided for @loginEtiquetaCodigo.
  ///
  /// In es, this message translates to:
  /// **'Código'**
  String get loginEtiquetaCodigo;

  /// No description provided for @loginVerificar.
  ///
  /// In es, this message translates to:
  /// **'Verificar'**
  String get loginVerificar;

  /// No description provided for @loginReenviarCodigo.
  ///
  /// In es, this message translates to:
  /// **'Reenviar código'**
  String get loginReenviarCodigo;

  /// No description provided for @loginValidacionCodigo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el código de 6 dígitos que te enviamos por correo.'**
  String get loginValidacionCodigo;

  /// No description provided for @loginCodigoReenviado.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un código nuevo.'**
  String get loginCodigoReenviado;

  /// No description provided for @contactoTitulo.
  ///
  /// In es, this message translates to:
  /// **'¡Ponte en contacto con nosotros!'**
  String get contactoTitulo;

  /// No description provided for @contactoSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Déjanos tu consulta y te responderemos a la brevedad.'**
  String get contactoSubtitulo;

  /// No description provided for @contactoRotuloDireccion.
  ///
  /// In es, this message translates to:
  /// **'DIRECCIÓN'**
  String get contactoRotuloDireccion;

  /// No description provided for @contactoRotuloTelefonos.
  ///
  /// In es, this message translates to:
  /// **'TELÉFONOS'**
  String get contactoRotuloTelefonos;

  /// No description provided for @contactoRotuloCorreo.
  ///
  /// In es, this message translates to:
  /// **'CORREO'**
  String get contactoRotuloCorreo;

  /// No description provided for @contactoCampoMensaje.
  ///
  /// In es, this message translates to:
  /// **'Comentario o mensaje'**
  String get contactoCampoMensaje;

  /// No description provided for @contactoAyudaNombre.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre y apellido'**
  String get contactoAyudaNombre;

  /// No description provided for @contactoAyudaCorreo.
  ///
  /// In es, this message translates to:
  /// **'nombre@ejemplo.com'**
  String get contactoAyudaCorreo;

  /// No description provided for @contactoAyudaMensaje.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos en qué podemos ayudarte'**
  String get contactoAyudaMensaje;

  /// No description provided for @contactoErrorNombre.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu nombre'**
  String get contactoErrorNombre;

  /// No description provided for @contactoErrorCorreoVacio.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu correo electrónico'**
  String get contactoErrorCorreoVacio;

  /// No description provided for @contactoErrorCorreoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un correo electrónico válido'**
  String get contactoErrorCorreoInvalido;

  /// No description provided for @contactoErrorMensaje.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu comentario o mensaje'**
  String get contactoErrorMensaje;

  /// No description provided for @contactoEnvioExitoso.
  ///
  /// In es, this message translates to:
  /// **'¡Gracias! Recibimos tu mensaje y te enviamos una confirmación a tu correo.'**
  String get contactoEnvioExitoso;

  /// No description provided for @contactoEnvioFallido.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar tu mensaje. Inténtalo de nuevo.'**
  String get contactoEnvioFallido;

  /// No description provided for @inicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Gestión médica inteligente y conectada'**
  String get inicioTitulo;

  /// No description provided for @inicioDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Centralizamos la atención al paciente y los flujos de trabajo clínicos para clínicas y hospitales modernos. Súmate a la plataforma líder.'**
  String get inicioDescripcion;

  /// No description provided for @inicioAntetituloNovedades.
  ///
  /// In es, this message translates to:
  /// **'Novedades publicadas'**
  String get inicioAntetituloNovedades;

  /// No description provided for @inicioTituloNovedades.
  ///
  /// In es, this message translates to:
  /// **'Últimas novedades'**
  String get inicioTituloNovedades;

  /// No description provided for @inicioHistoriasClinicas.
  ///
  /// In es, this message translates to:
  /// **'Historias clínicas'**
  String get inicioHistoriasClinicas;

  /// No description provided for @inicioReservarConsultas.
  ///
  /// In es, this message translates to:
  /// **'Reservar consultas'**
  String get inicioReservarConsultas;

  /// No description provided for @inicioTelemedicina.
  ///
  /// In es, this message translates to:
  /// **'Telemedicina'**
  String get inicioTelemedicina;

  /// No description provided for @comunCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get comunCerrar;

  /// No description provided for @comunCancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get comunCancelar;

  /// No description provided for @comunIrAlInicio.
  ///
  /// In es, this message translates to:
  /// **'Ir al inicio'**
  String get comunIrAlInicio;

  /// No description provided for @comunLogoMediSync.
  ///
  /// In es, this message translates to:
  /// **'Logo de MediSync'**
  String get comunLogoMediSync;

  /// No description provided for @comunCompletaTodosLosCampos.
  ///
  /// In es, this message translates to:
  /// **'Completa todos los campos.'**
  String get comunCompletaTodosLosCampos;

  /// No description provided for @loginPrimeraVez.
  ///
  /// In es, this message translates to:
  /// **'¿Primera vez?'**
  String get loginPrimeraVez;

  /// No description provided for @loginCrearCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get loginCrearCuenta;

  /// No description provided for @loginAccesoRapido.
  ///
  /// In es, this message translates to:
  /// **'Acceso rápido de prueba:'**
  String get loginAccesoRapido;

  /// No description provided for @claveNuevaEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Nueva contraseña'**
  String get claveNuevaEtiqueta;

  /// No description provided for @claveNuevaPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Ingresa la nueva contraseña'**
  String get claveNuevaPlaceholder;

  /// No description provided for @claveNuevaConfirmarEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Confirmar nueva contraseña'**
  String get claveNuevaConfirmarEtiqueta;

  /// No description provided for @claveNuevaConfirmarPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Repite la nueva contraseña'**
  String get claveNuevaConfirmarPlaceholder;

  /// No description provided for @claveAyudaMinimo.
  ///
  /// In es, this message translates to:
  /// **'Mínimo {largo} caracteres.'**
  String claveAyudaMinimo(int largo);

  /// No description provided for @claveNuevaMuyCorta.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña debe tener al menos {largo} caracteres.'**
  String claveNuevaMuyCorta(int largo);

  /// No description provided for @claveMuyCorta.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe tener al menos {largo} caracteres.'**
  String claveMuyCorta(int largo);

  /// No description provided for @claveNuevaNoCoincide.
  ///
  /// In es, this message translates to:
  /// **'La confirmación no coincide con la nueva contraseña.'**
  String get claveNuevaNoCoincide;

  /// No description provided for @claveNoCoincide.
  ///
  /// In es, this message translates to:
  /// **'La confirmación no coincide con la contraseña.'**
  String get claveNoCoincide;

  /// No description provided for @recuperarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Recuperar contraseña'**
  String get recuperarTitulo;

  /// No description provided for @recuperarSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el correo de tu cuenta y te enviaremos un enlace para definir una nueva contraseña.'**
  String get recuperarSubtitulo;

  /// No description provided for @recuperarEnlaceEnviado.
  ///
  /// In es, this message translates to:
  /// **'Si el correo corresponde a una cuenta registrada, te enviamos un enlace para restablecer la contraseña. Revisa tu bandeja de entrada y la carpeta de correo no deseado.'**
  String get recuperarEnlaceEnviado;

  /// No description provided for @recuperarVolverALogin.
  ///
  /// In es, this message translates to:
  /// **'Volver a iniciar sesión'**
  String get recuperarVolverALogin;

  /// No description provided for @recuperarEnviarEnlace.
  ///
  /// In es, this message translates to:
  /// **'Enviar enlace'**
  String get recuperarEnviarEnlace;

  /// No description provided for @recuperarErrorCorreo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un correo electrónico válido.'**
  String get recuperarErrorCorreo;

  /// No description provided for @restablecerTitulo.
  ///
  /// In es, this message translates to:
  /// **'Restablecer contraseña'**
  String get restablecerTitulo;

  /// No description provided for @restablecerSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Define la nueva contraseña de tu cuenta. Por seguridad, se cerrarán todas las sesiones abiertas.'**
  String get restablecerSubtitulo;

  /// No description provided for @restablecerExito.
  ///
  /// In es, this message translates to:
  /// **'Tu contraseña se restableció correctamente. Ya puedes iniciar sesión con la nueva contraseña.'**
  String get restablecerExito;

  /// No description provided for @restablecerEnlaceInvalido.
  ///
  /// In es, this message translates to:
  /// **'El enlace de recuperación es inválido. Solicita uno nuevo desde «¿Olvidaste tu contraseña?».'**
  String get restablecerEnlaceInvalido;

  /// No description provided for @activarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Activar cuenta'**
  String get activarTitulo;

  /// No description provided for @activarSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Te dieron de alta en MediSync. Define la contraseña con la que vas a iniciar sesión.'**
  String get activarSubtitulo;

  /// No description provided for @activarExito.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta quedó activada. Ya puedes iniciar sesión con tu correo y la contraseña que definiste.'**
  String get activarExito;

  /// No description provided for @activarEnlaceInvalido.
  ///
  /// In es, this message translates to:
  /// **'El enlace de activación es inválido. Pídele al administrador que te envíe uno nuevo.'**
  String get activarEnlaceInvalido;

  /// No description provided for @activarPlaceholderClave.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu contraseña'**
  String get activarPlaceholderClave;

  /// No description provided for @activarConfirmarEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Confirmar contraseña'**
  String get activarConfirmarEtiqueta;

  /// No description provided for @activarConfirmarPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Repite la contraseña'**
  String get activarConfirmarPlaceholder;

  /// No description provided for @comunGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get comunGuardar;

  /// No description provided for @comunGuardarCambios.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get comunGuardarCambios;

  /// No description provided for @comunReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get comunReintentar;

  /// No description provided for @comunEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get comunEliminar;

  /// No description provided for @comunOpcional.
  ///
  /// In es, this message translates to:
  /// **'Opcional'**
  String get comunOpcional;

  /// No description provided for @comunSinEspecificar.
  ///
  /// In es, this message translates to:
  /// **'Sin especificar'**
  String get comunSinEspecificar;

  /// No description provided for @comunApellido.
  ///
  /// In es, this message translates to:
  /// **'Apellido'**
  String get comunApellido;

  /// No description provided for @comunTelefono.
  ///
  /// In es, this message translates to:
  /// **'Teléfono'**
  String get comunTelefono;

  /// No description provided for @comunGenero.
  ///
  /// In es, this message translates to:
  /// **'Género'**
  String get comunGenero;

  /// No description provided for @comunDomicilio.
  ///
  /// In es, this message translates to:
  /// **'Domicilio'**
  String get comunDomicilio;

  /// No description provided for @comunSeleccionaOpcion.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una opción'**
  String get comunSeleccionaOpcion;

  /// No description provided for @comunIngresaTuContrasena.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu contraseña.'**
  String get comunIngresaTuContrasena;

  /// No description provided for @comunTuContrasenaActual.
  ///
  /// In es, this message translates to:
  /// **'Tu contraseña actual'**
  String get comunTuContrasenaActual;

  /// No description provided for @comunSesionNoIniciada.
  ///
  /// In es, this message translates to:
  /// **'No hay una sesión iniciada. Vuelve a iniciar sesión.'**
  String get comunSesionNoIniciada;

  /// No description provided for @rolPaciente.
  ///
  /// In es, this message translates to:
  /// **'Paciente'**
  String get rolPaciente;

  /// No description provided for @rolMedico.
  ///
  /// In es, this message translates to:
  /// **'Médico'**
  String get rolMedico;

  /// No description provided for @rolFuncionario.
  ///
  /// In es, this message translates to:
  /// **'Funcionario'**
  String get rolFuncionario;

  /// No description provided for @rolAdministrador.
  ///
  /// In es, this message translates to:
  /// **'Administrador'**
  String get rolAdministrador;

  /// No description provided for @claveCambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar contraseña'**
  String get claveCambiar;

  /// No description provided for @claveActualEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Contraseña actual'**
  String get claveActualEtiqueta;

  /// No description provided for @claveActualPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu contraseña actual'**
  String get claveActualPlaceholder;

  /// No description provided for @claveAyudaMinimoDistinta.
  ///
  /// In es, this message translates to:
  /// **'Mínimo {largo} caracteres, distinta de la actual.'**
  String claveAyudaMinimoDistinta(int largo);

  /// No description provided for @claveNuevaIgualActual.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña debe ser distinta de la actual.'**
  String get claveNuevaIgualActual;

  /// No description provided for @claveActualizada.
  ///
  /// In es, this message translates to:
  /// **'La contraseña se actualizó correctamente.'**
  String get claveActualizada;

  /// No description provided for @dosPasosEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Código por correo'**
  String get dosPasosEtiqueta;

  /// No description provided for @dosPasosAyuda.
  ///
  /// In es, this message translates to:
  /// **'Al iniciar sesión te pediremos un código que enviamos a tu correo.'**
  String get dosPasosAyuda;

  /// No description provided for @dosPasosActivarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Activar verificación en dos pasos'**
  String get dosPasosActivarTitulo;

  /// No description provided for @dosPasosDesactivarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Desactivar verificación en dos pasos'**
  String get dosPasosDesactivarTitulo;

  /// No description provided for @dosPasosActivarExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu contraseña. Te enviaremos un código a tu correo para comprobar que te llega.'**
  String get dosPasosActivarExplicacion;

  /// No description provided for @dosPasosDesactivarExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu contraseña. Al iniciar sesión ya no te pediremos el código.'**
  String get dosPasosDesactivarExplicacion;

  /// No description provided for @dosPasosActivar.
  ///
  /// In es, this message translates to:
  /// **'Activar'**
  String get dosPasosActivar;

  /// No description provided for @dosPasosDesactivar.
  ///
  /// In es, this message translates to:
  /// **'Desactivar'**
  String get dosPasosDesactivar;

  /// No description provided for @dosPasosEnviarCodigo.
  ///
  /// In es, this message translates to:
  /// **'Enviar código'**
  String get dosPasosEnviarCodigo;

  /// No description provided for @dosPasosActivada.
  ///
  /// In es, this message translates to:
  /// **'Verificación en dos pasos activada. La próxima vez que inicies sesión te pediremos un código.'**
  String get dosPasosActivada;

  /// No description provided for @dosPasosDesactivada.
  ///
  /// In es, this message translates to:
  /// **'Verificación en dos pasos desactivada.'**
  String get dosPasosDesactivada;

  /// No description provided for @fotoSubida.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil se actualizó.'**
  String get fotoSubida;

  /// No description provided for @fotoEliminada.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil se eliminó.'**
  String get fotoEliminada;

  /// No description provided for @fotoNoSeLeyo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer «{archivo}».'**
  String fotoNoSeLeyo(String archivo);

  /// No description provided for @fotoSelectorFallo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el selector de imágenes.'**
  String get fotoSelectorFallo;

  /// No description provided for @fotoSelectorFalloDetalle.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el selector de imágenes: {detalle}.'**
  String fotoSelectorFalloDetalle(String detalle);

  /// No description provided for @fotoEliminarPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la foto de perfil?'**
  String get fotoEliminarPregunta;

  /// No description provided for @fotoEliminarExplicacion.
  ///
  /// In es, this message translates to:
  /// **'En su lugar se mostrarán tus iniciales.'**
  String get fotoEliminarExplicacion;

  /// No description provided for @fotoSubiendo.
  ///
  /// In es, this message translates to:
  /// **'Subiendo…'**
  String get fotoSubiendo;

  /// No description provided for @fotoCambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get fotoCambiar;

  /// No description provided for @fotoSubir.
  ///
  /// In es, this message translates to:
  /// **'Subir foto'**
  String get fotoSubir;

  /// No description provided for @fotoEliminando.
  ///
  /// In es, this message translates to:
  /// **'Eliminando…'**
  String get fotoEliminando;

  /// No description provided for @fotoDePerfil.
  ///
  /// In es, this message translates to:
  /// **'Foto de perfil'**
  String get fotoDePerfil;

  /// No description provided for @fotoSinFoto.
  ///
  /// In es, this message translates to:
  /// **'Sin foto de perfil'**
  String get fotoSinFoto;

  /// No description provided for @fotoProcesando.
  ///
  /// In es, this message translates to:
  /// **'Procesando foto'**
  String get fotoProcesando;

  /// No description provided for @perfilTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mi perfil'**
  String get perfilTitulo;

  /// No description provided for @perfilDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta y actualiza tus datos personales.'**
  String get perfilDescripcion;

  /// No description provided for @perfilCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando perfil'**
  String get perfilCargando;

  /// No description provided for @perfilErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el perfil.'**
  String get perfilErrorCarga;

  /// No description provided for @perfilDatosCuenta.
  ///
  /// In es, this message translates to:
  /// **'Datos de la cuenta'**
  String get perfilDatosCuenta;

  /// No description provided for @perfilDatosCuentaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Estos datos los gestiona la institución y no se pueden editar.'**
  String get perfilDatosCuentaAyuda;

  /// No description provided for @perfilTipoUsuario.
  ///
  /// In es, this message translates to:
  /// **'Tipo de usuario'**
  String get perfilTipoUsuario;

  /// No description provided for @perfilDatosContacto.
  ///
  /// In es, this message translates to:
  /// **'Datos de contacto'**
  String get perfilDatosContacto;

  /// No description provided for @perfilModificar.
  ///
  /// In es, this message translates to:
  /// **'Modificar información'**
  String get perfilModificar;

  /// No description provided for @perfilTelefonoEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej. 099 123 456'**
  String get perfilTelefonoEjemplo;

  /// No description provided for @perfilDomicilioEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Calle, número, apartamento, ciudad'**
  String get perfilDomicilioEjemplo;

  /// No description provided for @perfilGuardado.
  ///
  /// In es, this message translates to:
  /// **'Los datos del perfil se guardaron correctamente.'**
  String get perfilGuardado;

  /// No description provided for @perfilTelefonoLargo.
  ///
  /// In es, this message translates to:
  /// **'El teléfono no puede superar los {largo} caracteres.'**
  String perfilTelefonoLargo(int largo);

  /// No description provided for @perfilDomicilioLargo.
  ///
  /// In es, this message translates to:
  /// **'El domicilio no puede superar los {largo} caracteres.'**
  String perfilDomicilioLargo(int largo);

  /// No description provided for @correoAvisosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Recibir notificaciones por correo electrónico'**
  String get correoAvisosTitulo;

  /// No description provided for @correoAvisosAyuda.
  ///
  /// In es, this message translates to:
  /// **'Avisos de consultas disponibles, pases y recordatorios. Los correos de acceso y recuperación de cuenta seguirán llegando.'**
  String get correoAvisosAyuda;

  /// No description provided for @generoMasculino.
  ///
  /// In es, this message translates to:
  /// **'Masculino'**
  String get generoMasculino;

  /// No description provided for @generoFemenino.
  ///
  /// In es, this message translates to:
  /// **'Femenino'**
  String get generoFemenino;

  /// No description provided for @generoOtro.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get generoOtro;

  /// No description provided for @comunProximamente.
  ///
  /// In es, this message translates to:
  /// **'Próximamente'**
  String get comunProximamente;

  /// No description provided for @comunSesionNoActiva.
  ///
  /// In es, this message translates to:
  /// **'No hay una sesión activa.'**
  String get comunSesionNoActiva;

  /// No description provided for @novedadesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Novedades'**
  String get novedadesTitulo;

  /// No description provided for @novedadesSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Noticias de la institución.'**
  String get novedadesSubtitulo;

  /// No description provided for @novedadesVacio.
  ///
  /// In es, this message translates to:
  /// **'No hay novedades institucionales disponibles.'**
  String get novedadesVacio;

  /// No description provided for @novedadesLeerMas.
  ///
  /// In es, this message translates to:
  /// **'Leer más'**
  String get novedadesLeerMas;

  /// No description provided for @novedadesMesesCortos.
  ///
  /// In es, this message translates to:
  /// **'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic'**
  String get novedadesMesesCortos;

  /// No description provided for @novedadesFechaCorta.
  ///
  /// In es, this message translates to:
  /// **'{dia} {mes} {anio}'**
  String novedadesFechaCorta(int dia, String mes, int anio);

  /// No description provided for @novedadesSoloFuncionarioPublica.
  ///
  /// In es, this message translates to:
  /// **'Solo un funcionario puede publicar anuncios.'**
  String get novedadesSoloFuncionarioPublica;

  /// No description provided for @novedadesSinSesionPublicar.
  ///
  /// In es, this message translates to:
  /// **'No hay una sesión activa para publicar.'**
  String get novedadesSinSesionPublicar;

  /// No description provided for @novedadesSoloFuncionarioEdita.
  ///
  /// In es, this message translates to:
  /// **'Solo un funcionario puede editar o eliminar anuncios.'**
  String get novedadesSoloFuncionarioEdita;

  /// No description provided for @carruselImagenFallo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar una imagen de esta novedad.'**
  String get carruselImagenFallo;

  /// No description provided for @carruselArchivoDe.
  ///
  /// In es, this message translates to:
  /// **'Archivo {actual} de {total}'**
  String carruselArchivoDe(int actual, int total);

  /// No description provided for @carruselAnterior.
  ///
  /// In es, this message translates to:
  /// **'Imagen anterior'**
  String get carruselAnterior;

  /// No description provided for @carruselSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Imagen siguiente'**
  String get carruselSiguiente;

  /// No description provided for @carruselVideoFallo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reproducir el video.'**
  String get carruselVideoFallo;

  /// No description provided for @carruselPausar.
  ///
  /// In es, this message translates to:
  /// **'Pausar video'**
  String get carruselPausar;

  /// No description provided for @carruselReproducir.
  ///
  /// In es, this message translates to:
  /// **'Reproducir video'**
  String get carruselReproducir;

  /// No description provided for @carruselActivarSonido.
  ///
  /// In es, this message translates to:
  /// **'Activar sonido'**
  String get carruselActivarSonido;

  /// No description provided for @carruselSilenciar.
  ///
  /// In es, this message translates to:
  /// **'Silenciar'**
  String get carruselSilenciar;

  /// No description provided for @carruselIrAArchivo.
  ///
  /// In es, this message translates to:
  /// **'Ir al archivo {numero}'**
  String carruselIrAArchivo(int numero);

  /// No description provided for @cuentaSeguridad.
  ///
  /// In es, this message translates to:
  /// **'Seguridad'**
  String get cuentaSeguridad;

  /// No description provided for @cuentaSeguridadDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Administra tu contraseña y la verificación en dos pasos.'**
  String get cuentaSeguridadDescripcion;

  /// No description provided for @cuentaContrasenaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Usa una contraseña que no uses en otros sitios y no la compartas con nadie. Al cambiarla se cierran las demás sesiones abiertas de tu cuenta.'**
  String get cuentaContrasenaAyuda;

  /// No description provided for @cuentaAvisosGuardado.
  ///
  /// In es, this message translates to:
  /// **'Tu preferencia de avisos por correo se guardó.'**
  String get cuentaAvisosGuardado;

  /// No description provided for @publicaInicio.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get publicaInicio;

  /// No description provided for @publicaContacto.
  ///
  /// In es, this message translates to:
  /// **'Contacto'**
  String get publicaContacto;

  /// No description provided for @publicaAbrirNavegacion.
  ///
  /// In es, this message translates to:
  /// **'Abrir navegación'**
  String get publicaAbrirNavegacion;

  /// No description provided for @comunAceptar.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get comunAceptar;

  /// No description provided for @comunBorrar.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get comunBorrar;

  /// No description provided for @comunCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando'**
  String get comunCargando;

  /// No description provided for @comunCerrarSesion.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get comunCerrarSesion;

  /// No description provided for @comunAcceder.
  ///
  /// In es, this message translates to:
  /// **'Acceder'**
  String get comunAcceder;

  /// No description provided for @comunVolverArriba.
  ///
  /// In es, this message translates to:
  /// **'Volver arriba'**
  String get comunVolverArriba;

  /// No description provided for @comunPendienteImplementacion.
  ///
  /// In es, this message translates to:
  /// **'Esta funcionalidad está pendiente de implementación.'**
  String get comunPendienteImplementacion;

  /// No description provided for @cuentaVerMiPerfil.
  ///
  /// In es, this message translates to:
  /// **'Ver mi perfil'**
  String get cuentaVerMiPerfil;

  /// No description provided for @cuentaAbrirMenu.
  ///
  /// In es, this message translates to:
  /// **'Abrir menú de la cuenta'**
  String get cuentaAbrirMenu;

  /// No description provided for @cuentaConfirmarCierre.
  ///
  /// In es, this message translates to:
  /// **'¿Quieres cerrar la sesión?'**
  String get cuentaConfirmarCierre;

  /// No description provided for @avatarFotoDe.
  ///
  /// In es, this message translates to:
  /// **'Foto de perfil de {nombre}'**
  String avatarFotoDe(String nombre);

  /// No description provided for @servidorConectando.
  ///
  /// In es, this message translates to:
  /// **'Conectando con el servidor… La primera conexión puede tardar hasta 2 minutos.'**
  String get servidorConectando;

  /// No description provided for @horaSeleccionar.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar hora'**
  String get horaSeleccionar;

  /// No description provided for @notificacionesVacio.
  ///
  /// In es, this message translates to:
  /// **'No tienes notificaciones.'**
  String get notificacionesVacio;

  /// No description provided for @notificacionesError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las notificaciones.'**
  String get notificacionesError;

  /// No description provided for @notificacionesErrorBorrar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo borrar. Inténtalo de nuevo.'**
  String get notificacionesErrorBorrar;

  /// No description provided for @notificacionesBorrarTodas.
  ///
  /// In es, this message translates to:
  /// **'Borrar todas'**
  String get notificacionesBorrarTodas;

  /// No description provided for @notificacionesConfirmarBorrarTodas.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar todas?'**
  String get notificacionesConfirmarBorrarTodas;

  /// No description provided for @notificacionesBorrarUna.
  ///
  /// In es, this message translates to:
  /// **'Borrar notificación'**
  String get notificacionesBorrarUna;

  /// No description provided for @notificacionesSinLeer.
  ///
  /// In es, this message translates to:
  /// **'{titulo}, {cantidad} sin leer'**
  String notificacionesSinLeer(String titulo, int cantidad);

  /// No description provided for @rutaNoEncontrada.
  ///
  /// In es, this message translates to:
  /// **'Página no encontrada'**
  String get rutaNoEncontrada;

  /// No description provided for @rutaVolverInicioPublico.
  ///
  /// In es, this message translates to:
  /// **'Volver al inicio público'**
  String get rutaVolverInicioPublico;

  /// No description provided for @cierreSesionAvisoServidor.
  ///
  /// In es, this message translates to:
  /// **'Se cerró la sesión en este dispositivo, pero el servidor informó: {detalle}'**
  String cierreSesionAvisoServidor(String detalle);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
