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

  /// No description provided for @servidorCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando… Puede tardar unos segundos.'**
  String get servidorCargando;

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

  /// No description provided for @fechaDias.
  ///
  /// In es, this message translates to:
  /// **'Lunes,Martes,Miércoles,Jueves,Viernes,Sábado,Domingo'**
  String get fechaDias;

  /// No description provided for @fechaMeses.
  ///
  /// In es, this message translates to:
  /// **'enero,febrero,marzo,abril,mayo,junio,julio,agosto,septiembre,octubre,noviembre,diciembre'**
  String get fechaMeses;

  /// No description provided for @fechaDiaMes.
  ///
  /// In es, this message translates to:
  /// **'{dia} de {mes}'**
  String fechaDiaMes(int dia, String mes);

  /// No description provided for @fechaLarga.
  ///
  /// In es, this message translates to:
  /// **'{dia} de {mes} de {anio}'**
  String fechaLarga(int dia, String mes, int anio);

  /// No description provided for @fechaConDia.
  ///
  /// In es, this message translates to:
  /// **'{dia} {fecha}'**
  String fechaConDia(String dia, String fecha);

  /// No description provided for @pacHorarios.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 horario} other{{cantidad} horarios}}'**
  String pacHorarios(int cantidad);

  /// No description provided for @pacHorariosLibres.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 horario libre} other{{cantidad} horarios libres}}'**
  String pacHorariosLibres(int cantidad);

  /// No description provided for @pacReservasCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 reserva} other{{cantidad} reservas}}'**
  String pacReservasCantidad(int cantidad);

  /// No description provided for @pacFechaYHora.
  ///
  /// In es, this message translates to:
  /// **'{fecha}, {hora}'**
  String pacFechaYHora(String fecha, String hora);

  /// No description provided for @pacPaseVence.
  ///
  /// In es, this message translates to:
  /// **'{dias, plural, =0{vence hoy} =1{vence mañana} other{vence en {dias} días}}'**
  String pacPaseVence(int dias);

  /// No description provided for @pacPasePorVencer.
  ///
  /// In es, this message translates to:
  /// **'Tu pase de {especialidad} {cuando} ({fecha}). Si lo necesitas, pide a tu médico que lo renueve.'**
  String pacPasePorVencer(String especialidad, String cuando, String fecha);

  /// No description provided for @pacDiaSinPase.
  ///
  /// In es, this message translates to:
  /// **'{dia}, no hay pase válido para este turno'**
  String pacDiaSinPase(int dia);

  /// No description provided for @pacDiaSinCupos.
  ///
  /// In es, this message translates to:
  /// **'{dia}, sin cupos disponibles'**
  String pacDiaSinCupos(int dia);

  /// No description provided for @pacDiaSinTurno.
  ///
  /// In es, this message translates to:
  /// **'{dia}, sin turno'**
  String pacDiaSinTurno(int dia);

  /// No description provided for @pacDiaHorarios.
  ///
  /// In es, this message translates to:
  /// **'{dia}, {horarios}'**
  String pacDiaHorarios(int dia, String horarios);

  /// No description provided for @pacVerMisPases.
  ///
  /// In es, this message translates to:
  /// **'Ver mis pases'**
  String get pacVerMisPases;

  /// No description provided for @pacPaseNoRequerido.
  ///
  /// In es, this message translates to:
  /// **'Esta especialidad no requiere pase.'**
  String get pacPaseNoRequerido;

  /// No description provided for @pacPaseRequerido.
  ///
  /// In es, this message translates to:
  /// **'Esta especialidad requiere un pase vigente otorgado por tu médico.'**
  String get pacPaseRequerido;

  /// No description provided for @pacPaseSinPase.
  ///
  /// In es, this message translates to:
  /// **'Esta especialidad requiere un pase vigente y no tienes uno. Pídeselo a tu médico para poder reservar.'**
  String get pacPaseSinPase;

  /// No description provided for @pacPaseEnUso.
  ///
  /// In es, this message translates to:
  /// **'Esta especialidad requiere pase y el tuyo ya lo usa otra reserva activa. Si cancelas esa reserva, el pase vuelve a quedar disponible.'**
  String get pacPaseEnUso;

  /// No description provided for @pacPaseVigenteHasta.
  ///
  /// In es, this message translates to:
  /// **'Esta especialidad requiere pase. Tienes uno vigente hasta el {fecha}.'**
  String pacPaseVigenteHasta(String fecha);

  /// No description provided for @pacPaseVenceAntes.
  ///
  /// In es, this message translates to:
  /// **'Esta especialidad requiere pase y el tuyo vence el {fecha}, antes del día elegido. Elige un día hasta esa fecha.'**
  String pacPaseVenceAntes(String fecha);

  /// No description provided for @pacRequierePase.
  ///
  /// In es, this message translates to:
  /// **'requiere pase'**
  String get pacRequierePase;

  /// No description provided for @pacTienesPase.
  ///
  /// In es, this message translates to:
  /// **'tienes pase'**
  String get pacTienesPase;

  /// No description provided for @pacCancelarReserva.
  ///
  /// In es, this message translates to:
  /// **'Cancelar reserva'**
  String get pacCancelarReserva;

  /// No description provided for @pacConfirmarCancelacion.
  ///
  /// In es, this message translates to:
  /// **'Confirmar cancelación'**
  String get pacConfirmarCancelacion;

  /// No description provided for @pacNoSePuedeCancelar.
  ///
  /// In es, this message translates to:
  /// **'No se puede cancelar'**
  String get pacNoSePuedeCancelar;

  /// No description provided for @comunEntendido.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get comunEntendido;

  /// No description provided for @pacInicioDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Tu espacio de atención y novedades institucionales.'**
  String get pacInicioDescripcion;

  /// No description provided for @pacReservarOrden.
  ///
  /// In es, this message translates to:
  /// **'Reservar orden'**
  String get pacReservarOrden;

  /// No description provided for @pacReservarOrdenDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Elige especialidad, médico y horario para tu consulta.'**
  String get pacReservarOrdenDescripcion;

  /// No description provided for @pacHistoriaClinica.
  ///
  /// In es, this message translates to:
  /// **'Historia clínica'**
  String get pacHistoriaClinica;

  /// No description provided for @pacHistoriaClinicaDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta la información de tus consultas realizadas.'**
  String get pacHistoriaClinicaDescripcion;

  /// No description provided for @pacReservas.
  ///
  /// In es, this message translates to:
  /// **'Reservas'**
  String get pacReservas;

  /// No description provided for @pacReservasDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Revisa tus reservas próximas y pasadas, o cancela una.'**
  String get pacReservasDescripcion;

  /// No description provided for @pacMisPases.
  ///
  /// In es, this message translates to:
  /// **'Mis pases'**
  String get pacMisPases;

  /// No description provided for @pacMisPasesDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Mira tus pases a especialidades y cuándo vencen.'**
  String get pacMisPasesDescripcion;

  /// No description provided for @pacNovedadesDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Avisos y novedades de la institución.'**
  String get pacNovedadesDescripcion;

  /// No description provided for @pacPerfilDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta y actualiza tus datos personales.'**
  String get pacPerfilDescripcion;

  /// No description provided for @pacPreferenciasDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Avisos, apariencia e idioma.'**
  String get pacPreferenciasDescripcion;

  /// No description provided for @pacSeguridadDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Contraseña y verificación en dos pasos.'**
  String get pacSeguridadDescripcion;

  /// No description provided for @pacTituloPestana.
  ///
  /// In es, this message translates to:
  /// **'Paciente - MediSync'**
  String get pacTituloPestana;

  /// No description provided for @pacAbrirNavegacion.
  ///
  /// In es, this message translates to:
  /// **'Abrir navegación'**
  String get pacAbrirNavegacion;

  /// No description provided for @pacOrdenCreadas.
  ///
  /// In es, this message translates to:
  /// **'Creadas recientemente'**
  String get pacOrdenCreadas;

  /// No description provided for @pacOrdenPorFecha.
  ///
  /// In es, this message translates to:
  /// **'Por fecha'**
  String get pacOrdenPorFecha;

  /// No description provided for @pacOrdenAscendente.
  ///
  /// In es, this message translates to:
  /// **'Orden ascendente'**
  String get pacOrdenAscendente;

  /// No description provided for @pacOrdenDescendente.
  ///
  /// In es, this message translates to:
  /// **'Orden descendente'**
  String get pacOrdenDescendente;

  /// No description provided for @pacSinDatosReserva.
  ///
  /// In es, this message translates to:
  /// **'No hay datos de la reserva para mostrar.'**
  String get pacSinDatosReserva;

  /// No description provided for @pacReservaConfirmada.
  ///
  /// In es, this message translates to:
  /// **'¡Reserva confirmada!'**
  String get pacReservaConfirmada;

  /// No description provided for @pacReservaConfirmadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tu consulta médica fue agendada correctamente.'**
  String get pacReservaConfirmadaDetalle;

  /// No description provided for @pacDatosPaciente.
  ///
  /// In es, this message translates to:
  /// **'Datos del paciente'**
  String get pacDatosPaciente;

  /// No description provided for @comunNombreCompleto.
  ///
  /// In es, this message translates to:
  /// **'Nombre completo'**
  String get comunNombreCompleto;

  /// No description provided for @comunCedula.
  ///
  /// In es, this message translates to:
  /// **'Cédula de identidad'**
  String get comunCedula;

  /// No description provided for @pacCorreoContacto.
  ///
  /// In es, this message translates to:
  /// **'Correo de contacto'**
  String get pacCorreoContacto;

  /// No description provided for @pacDetallesReserva.
  ///
  /// In es, this message translates to:
  /// **'Detalles de la reserva'**
  String get pacDetallesReserva;

  /// No description provided for @comunEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Especialidad'**
  String get comunEspecialidad;

  /// No description provided for @pacDiaYHora.
  ///
  /// In es, this message translates to:
  /// **'Día y hora'**
  String get pacDiaYHora;

  /// No description provided for @comunEstado.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get comunEstado;

  /// No description provided for @comunConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Consultorio'**
  String get comunConsultorio;

  /// No description provided for @pacNumeroAtencion.
  ///
  /// In es, this message translates to:
  /// **'Número de atención'**
  String get pacNumeroAtencion;

  /// No description provided for @pacGuardaIdentificador.
  ///
  /// In es, this message translates to:
  /// **'Guarda este identificador y preséntalo en ventanilla al menos 15 minutos antes de la consulta.'**
  String get pacGuardaIdentificador;

  /// No description provided for @pacNuevaReserva.
  ///
  /// In es, this message translates to:
  /// **'Nueva reserva'**
  String get pacNuevaReserva;

  /// No description provided for @pacCodigo.
  ///
  /// In es, this message translates to:
  /// **'Código: {id}'**
  String pacCodigo(Object id);

  /// No description provided for @pacInicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Inicio de paciente'**
  String get pacInicioTitulo;

  /// No description provided for @pacInicioSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu espacio de atención y novedades institucionales'**
  String get pacInicioSubtitulo;

  /// No description provided for @pacProximaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Próxima consulta'**
  String get pacProximaConsulta;

  /// No description provided for @pacBuscandoProximaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Buscando tu próxima consulta…'**
  String get pacBuscandoProximaConsulta;

  /// No description provided for @pacSinProximasConsultas.
  ///
  /// In es, this message translates to:
  /// **'No hay próximas consultas disponibles.'**
  String get pacSinProximasConsultas;

  /// No description provided for @pacMedicoDato.
  ///
  /// In es, this message translates to:
  /// **'Médico: {medico}'**
  String pacMedicoDato(String medico);

  /// No description provided for @pacEspecialidadDato.
  ///
  /// In es, this message translates to:
  /// **'Especialidad: {especialidad}'**
  String pacEspecialidadDato(String especialidad);

  /// No description provided for @pacFechaDato.
  ///
  /// In es, this message translates to:
  /// **'Fecha: {fecha}'**
  String pacFechaDato(String fecha);

  /// No description provided for @pacConsultorioDato.
  ///
  /// In es, this message translates to:
  /// **'Consultorio: {consultorio}'**
  String pacConsultorioDato(String consultorio);

  /// No description provided for @pacVerTodasReservas.
  ///
  /// In es, this message translates to:
  /// **'Ver todas mis reservas'**
  String get pacVerTodasReservas;

  /// No description provided for @pacPasesVigentes.
  ///
  /// In es, this message translates to:
  /// **'Pases vigentes'**
  String get pacPasesVigentes;

  /// No description provided for @pacReservasProximas.
  ///
  /// In es, this message translates to:
  /// **'Reservas próximas'**
  String get pacReservasProximas;

  /// No description provided for @pacOrdenesEmitidas.
  ///
  /// In es, this message translates to:
  /// **'Órdenes emitidas'**
  String get pacOrdenesEmitidas;

  /// No description provided for @pacConsultasRealizadas.
  ///
  /// In es, this message translates to:
  /// **'Consultas realizadas'**
  String get pacConsultasRealizadas;

  /// No description provided for @pacNovedadesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Novedades institucionales'**
  String get pacNovedadesTitulo;

  /// No description provided for @pacNovedadesSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Avisos, campañas y noticias de la institución.'**
  String get pacNovedadesSubtitulo;

  /// No description provided for @pacMisPasesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Los pases los otorga tu médico. Con un pase vigente puedes reservar en las especialidades que lo requieren, hasta su fecha de vencimiento.'**
  String get pacMisPasesExplicacion;

  /// No description provided for @pacSinPases.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes pases asignados.'**
  String get pacSinPases;

  /// No description provided for @pacCargandoPases.
  ///
  /// In es, this message translates to:
  /// **'Cargando pases'**
  String get pacCargandoPases;

  /// No description provided for @pacPaseVencio.
  ///
  /// In es, this message translates to:
  /// **'Venció el {fecha}'**
  String pacPaseVencio(String fecha);

  /// No description provided for @pacPaseUsado.
  ///
  /// In es, this message translates to:
  /// **'Se usó en una orden emitida'**
  String get pacPaseUsado;

  /// No description provided for @pacPaseEnUsoVence.
  ///
  /// In es, this message translates to:
  /// **'Lo usa una reserva activa · vence el {fecha}'**
  String pacPaseEnUsoVence(String fecha);

  /// No description provided for @pacPaseVenceEl.
  ///
  /// In es, this message translates to:
  /// **'Vence el {fecha}'**
  String pacPaseVenceEl(String fecha);

  /// No description provided for @pacOtorgadoPor.
  ///
  /// In es, this message translates to:
  /// **'Otorgado por {medico}'**
  String pacOtorgadoPor(String medico);

  /// No description provided for @pacErrorCargarPases.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar tus pases.'**
  String get pacErrorCargarPases;

  /// No description provided for @pacRegistrarse.
  ///
  /// In es, this message translates to:
  /// **'Registrarse'**
  String get pacRegistrarse;

  /// No description provided for @pacCuentaCreada.
  ///
  /// In es, this message translates to:
  /// **'Cuenta creada'**
  String get pacCuentaCreada;

  /// No description provided for @pacCuentaCreadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Te registraste con éxito. Para acceder a tu cuenta, inicia sesión con tu correo y contraseña.'**
  String get pacCuentaCreadaDetalle;

  /// No description provided for @comunListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get comunListo;

  /// No description provided for @pacRegistroIntro.
  ///
  /// In es, this message translates to:
  /// **'Completa el formulario para crear tu cuenta.'**
  String get pacRegistroIntro;

  /// No description provided for @pacCedulaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Ingresa 7 u 8 dígitos, sin puntos ni guiones.'**
  String get pacCedulaAyuda;

  /// No description provided for @pacCedulaInvalida.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una cédula de 7 u 8 dígitos.'**
  String get pacCedulaInvalida;

  /// No description provided for @pacCorreoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un correo válido.'**
  String get pacCorreoInvalido;

  /// No description provided for @pacClaveMinimo8.
  ///
  /// In es, this message translates to:
  /// **'Ingresa al menos 8 caracteres.'**
  String get pacClaveMinimo8;

  /// No description provided for @pacConfirmarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Confirmar contraseña'**
  String get pacConfirmarContrasena;

  /// No description provided for @pacConfirmaContrasena.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu contraseña.'**
  String get pacConfirmaContrasena;

  /// No description provided for @pacContrasenasNoCoinciden.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden.'**
  String get pacContrasenasNoCoinciden;

  /// No description provided for @pacCreandoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Creando cuenta…'**
  String get pacCreandoCuenta;

  /// No description provided for @pacCrearCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get pacCrearCuenta;

  /// No description provided for @pacRegistroSinConfirmar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos confirmar el registro. Verifica tu conexión. Si el problema continúa, contacta a atención al usuario.'**
  String get pacRegistroSinConfirmar;

  /// No description provided for @pacRegistroFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar el registro. Contacta a atención al usuario.'**
  String get pacRegistroFallo;

  /// No description provided for @pacSinPaseValido.
  ///
  /// In es, this message translates to:
  /// **'No hay pase válido para este turno'**
  String get pacSinPaseValido;

  /// No description provided for @pacMesAnterior.
  ///
  /// In es, this message translates to:
  /// **'Mes anterior'**
  String get pacMesAnterior;

  /// No description provided for @pacMesSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Mes siguiente'**
  String get pacMesSiguiente;

  /// No description provided for @pacConCupos.
  ///
  /// In es, this message translates to:
  /// **'Con cupos disponibles'**
  String get pacConCupos;

  /// No description provided for @pacSinCupos.
  ///
  /// In es, this message translates to:
  /// **'Sin cupos disponibles'**
  String get pacSinCupos;

  /// No description provided for @pacSinTurno.
  ///
  /// In es, this message translates to:
  /// **'Sin turno'**
  String get pacSinTurno;

  /// No description provided for @pacSeleccionarEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar especialidad'**
  String get pacSeleccionarEspecialidad;

  /// No description provided for @pacConsultorioNumero.
  ///
  /// In es, this message translates to:
  /// **'Consultorio {id}'**
  String pacConsultorioNumero(Object id);

  /// No description provided for @pacSinDisponibilidad.
  ///
  /// In es, this message translates to:
  /// **'Sin disponibilidad en las próximas cuatro semanas'**
  String get pacSinDisponibilidad;

  /// No description provided for @pacProximoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Próximo disponible: {proximoTexto}'**
  String pacProximoDisponible(String proximoTexto);

  /// No description provided for @pacSeleccionaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Selecciona tu consulta médica'**
  String get pacSeleccionaConsulta;

  /// No description provided for @pacHorariosDisponibles.
  ///
  /// In es, this message translates to:
  /// **'Horarios disponibles'**
  String get pacHorariosDisponibles;

  /// No description provided for @pacFechaHorarioElegidos.
  ///
  /// In es, this message translates to:
  /// **'Fecha y horario elegidos'**
  String get pacFechaHorarioElegidos;

  /// No description provided for @pacConfirmarReserva.
  ///
  /// In es, this message translates to:
  /// **'Confirmar reserva'**
  String get pacConfirmarReserva;

  /// No description provided for @pacSinTurnosHabilitados.
  ///
  /// In es, this message translates to:
  /// **'No hay turnos habilitados para reservar en este momento.'**
  String get pacSinTurnosHabilitados;

  /// No description provided for @pacEligeDiaVerde.
  ///
  /// In es, this message translates to:
  /// **'Elige un día en verde para ver sus horarios.'**
  String get pacEligeDiaVerde;

  /// No description provided for @pacConsultorioSinDefinir.
  ///
  /// In es, this message translates to:
  /// **'Consultorio sin definir'**
  String get pacConsultorioSinDefinir;

  /// No description provided for @pacSeleccionaParaConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Selecciona especialidad, médico y horario para confirmar la reserva.'**
  String get pacSeleccionaParaConfirmar;

  /// No description provided for @pacSinHorariosMedico.
  ///
  /// In es, this message translates to:
  /// **'No hay horarios disponibles para este médico en las próximas cuatro semanas.'**
  String get pacSinHorariosMedico;

  /// No description provided for @pacMedicoNumero.
  ///
  /// In es, this message translates to:
  /// **'Médico #{id}'**
  String pacMedicoNumero(Object id);

  /// No description provided for @pacEspecialidadDesconocida.
  ///
  /// In es, this message translates to:
  /// **'Especialidad #?'**
  String get pacEspecialidadDesconocida;

  /// No description provided for @pacEspecialidadNumero.
  ///
  /// In es, this message translates to:
  /// **'Especialidad #{id}'**
  String pacEspecialidadNumero(Object id);

  /// No description provided for @pacLimpiarFiltros.
  ///
  /// In es, this message translates to:
  /// **'Limpiar filtros'**
  String get pacLimpiarFiltros;

  /// No description provided for @comunTodas.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get comunTodas;

  /// No description provided for @comunDesde.
  ///
  /// In es, this message translates to:
  /// **'Desde'**
  String get comunDesde;

  /// No description provided for @comunHasta.
  ///
  /// In es, this message translates to:
  /// **'Hasta'**
  String get comunHasta;

  /// No description provided for @pacEtiquetaMedico.
  ///
  /// In es, this message translates to:
  /// **'MÉDICO'**
  String get pacEtiquetaMedico;

  /// No description provided for @pacEtiquetaEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'ESPECIALIDAD'**
  String get pacEtiquetaEspecialidad;

  /// No description provided for @pacEtiquetaConsultorio.
  ///
  /// In es, this message translates to:
  /// **'CONSULTORIO'**
  String get pacEtiquetaConsultorio;

  /// No description provided for @pacEtiquetaCodigo.
  ///
  /// In es, this message translates to:
  /// **'CÓDIGO'**
  String get pacEtiquetaCodigo;

  /// No description provided for @pacEtiquetaNumeroTurno.
  ///
  /// In es, this message translates to:
  /// **'NÚMERO EN TURNO'**
  String get pacEtiquetaNumeroTurno;

  /// No description provided for @pacProximas.
  ///
  /// In es, this message translates to:
  /// **'Próximas'**
  String get pacProximas;

  /// No description provided for @pacPasadas.
  ///
  /// In es, this message translates to:
  /// **'Pasadas'**
  String get pacPasadas;

  /// No description provided for @pacReservasPasadas.
  ///
  /// In es, this message translates to:
  /// **'Reservas pasadas'**
  String get pacReservasPasadas;

  /// No description provided for @pacSinReservasProximas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes reservas próximas.'**
  String get pacSinReservasProximas;

  /// No description provided for @pacSinReservasProximasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando agendes una consulta, la verás aquí.'**
  String get pacSinReservasProximasDetalle;

  /// No description provided for @pacSinReservasRango.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas en el rango seleccionado.'**
  String get pacSinReservasRango;

  /// No description provided for @pacSinReservasRangoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Intenta ampliar el rango de fechas o cambiar los filtros.'**
  String get pacSinReservasRangoDetalle;

  /// No description provided for @pacSinReservasPasadas.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas pasadas todavía.'**
  String get pacSinReservasPasadas;

  /// No description provided for @pacSinReservasPasadasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando tus consultas se realicen, aparecerán aquí.'**
  String get pacSinReservasPasadasDetalle;

  /// No description provided for @pacBuscandoReservas.
  ///
  /// In es, this message translates to:
  /// **'Buscando tus reservas…'**
  String get pacBuscandoReservas;

  /// No description provided for @pacReservasSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Todo el historial de tus consultas ordenadas por fecha, con filtros de especialidad y orden.'**
  String get pacReservasSubtitulo;

  /// No description provided for @pacReservaCancelada.
  ///
  /// In es, this message translates to:
  /// **'La reserva fue cancelada.'**
  String get pacReservaCancelada;

  /// No description provided for @fechaDiasEnFrase.
  ///
  /// In es, this message translates to:
  /// **'lunes,martes,miércoles,jueves,viernes,sábado,domingo'**
  String get fechaDiasEnFrase;

  /// No description provided for @pacFechaHoraTarjeta.
  ///
  /// In es, this message translates to:
  /// **'{dia} {fecha}, {hora} h'**
  String pacFechaHoraTarjeta(String dia, String fecha, String hora);

  /// No description provided for @pacSufijoHorario.
  ///
  /// In es, this message translates to:
  /// **'horario'**
  String get pacSufijoHorario;

  /// No description provided for @pacSufijoHorarios.
  ///
  /// In es, this message translates to:
  /// **'horarios'**
  String get pacSufijoHorarios;

  /// No description provided for @pacSufijoHorariosLibres.
  ///
  /// In es, this message translates to:
  /// **'horarios libres'**
  String get pacSufijoHorariosLibres;

  /// No description provided for @pacProximoDisponibleEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Próximo disponible:'**
  String get pacProximoDisponibleEtiqueta;

  /// No description provided for @pacConsultasCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 consulta} other{{cantidad} consultas}}'**
  String pacConsultasCantidad(int cantidad);

  /// No description provided for @pacLugarReserva.
  ///
  /// In es, this message translates to:
  /// **'{consultorio} · Orden {codigo} · Número {numero}'**
  String pacLugarReserva(String consultorio, String codigo, Object numero);

  /// No description provided for @pacSaludo.
  ///
  /// In es, this message translates to:
  /// **'Hola, {nombre}'**
  String pacSaludo(String nombre);

  /// No description provided for @pacTabHistoria.
  ///
  /// In es, this message translates to:
  /// **'Historia'**
  String get pacTabHistoria;

  /// No description provided for @pacCrearNuevaReserva.
  ///
  /// In es, this message translates to:
  /// **'Crear nueva reserva'**
  String get pacCrearNuevaReserva;

  /// No description provided for @pacPortal.
  ///
  /// In es, this message translates to:
  /// **'Portal del paciente'**
  String get pacPortal;

  /// No description provided for @pacMisReservas.
  ///
  /// In es, this message translates to:
  /// **'Mis reservas'**
  String get pacMisReservas;

  /// No description provided for @pacMisReservasDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Gestiona tus consultas agendadas y realizadas.'**
  String get pacMisReservasDescripcion;

  /// No description provided for @pacPasesDescripcionCorta.
  ///
  /// In es, this message translates to:
  /// **'Pases a especialidades y cuándo vencen.'**
  String get pacPasesDescripcionCorta;

  /// No description provided for @pacConsultaAgendada.
  ///
  /// In es, this message translates to:
  /// **'Consulta agendada'**
  String get pacConsultaAgendada;

  /// No description provided for @pacConsultorioDesconocido.
  ///
  /// In es, this message translates to:
  /// **'Consultorio ?'**
  String get pacConsultorioDesconocido;

  /// No description provided for @pacNuevaConsultaRegistrada.
  ///
  /// In es, this message translates to:
  /// **'Nueva consulta registrada'**
  String get pacNuevaConsultaRegistrada;

  /// No description provided for @pacSinConsultasRegistradas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay consultas registradas.'**
  String get pacSinConsultasRegistradas;

  /// No description provided for @pacSinConsultasRegistradasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando un médico registre los datos de tu consulta, podrás verlos aquí.'**
  String get pacSinConsultasRegistradasDetalle;

  /// No description provided for @pacMotivoConsulta.
  ///
  /// In es, this message translates to:
  /// **'Motivo de la consulta'**
  String get pacMotivoConsulta;

  /// No description provided for @pacDiagnostico.
  ///
  /// In es, this message translates to:
  /// **'Diagnóstico'**
  String get pacDiagnostico;

  /// No description provided for @pacTratamientoIndicado.
  ///
  /// In es, this message translates to:
  /// **'Tratamiento indicado'**
  String get pacTratamientoIndicado;

  /// No description provided for @pacInstruccionesSeguimiento.
  ///
  /// In es, this message translates to:
  /// **'Instrucciones de seguimiento'**
  String get pacInstruccionesSeguimiento;

  /// No description provided for @pacOtrosDatos.
  ///
  /// In es, this message translates to:
  /// **'Otros datos u observaciones'**
  String get pacOtrosDatos;

  /// No description provided for @pacRealizada.
  ///
  /// In es, this message translates to:
  /// **'Realizada'**
  String get pacRealizada;

  /// No description provided for @pacFechaYHoraEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Fecha y hora'**
  String get pacFechaYHoraEtiqueta;

  /// No description provided for @comunFecha.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get comunFecha;

  /// No description provided for @pacOcultarDetalles.
  ///
  /// In es, this message translates to:
  /// **'Ocultar detalles'**
  String get pacOcultarDetalles;

  /// No description provided for @pacVerDetalles.
  ///
  /// In es, this message translates to:
  /// **'Ver detalles'**
  String get pacVerDetalles;

  /// No description provided for @pacSinDetallesClinicos.
  ///
  /// In es, this message translates to:
  /// **'Sin detalles clínicos registrados.'**
  String get pacSinDetallesClinicos;

  /// No description provided for @pacFechaDesde.
  ///
  /// In es, this message translates to:
  /// **'Fecha desde'**
  String get pacFechaDesde;

  /// No description provided for @pacFechaHasta.
  ///
  /// In es, this message translates to:
  /// **'Fecha hasta'**
  String get pacFechaHasta;

  /// No description provided for @pacCualquierFecha.
  ///
  /// In es, this message translates to:
  /// **'Cualquier fecha'**
  String get pacCualquierFecha;

  /// No description provided for @pacBuscarConsultas.
  ///
  /// In es, this message translates to:
  /// **'Buscar consultas'**
  String get pacBuscarConsultas;

  /// No description provided for @pacEspecialidadMedico.
  ///
  /// In es, this message translates to:
  /// **'Especialidad del médico'**
  String get pacEspecialidadMedico;

  /// No description provided for @pacTodasEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Todas las especialidades'**
  String get pacTodasEspecialidades;

  /// No description provided for @pacDesdeDato.
  ///
  /// In es, this message translates to:
  /// **'Desde: {fecha}'**
  String pacDesdeDato(String fecha);

  /// No description provided for @pacHastaDato.
  ///
  /// In es, this message translates to:
  /// **'Hasta: {fecha}'**
  String pacHastaDato(String fecha);

  /// No description provided for @pacOrdenarPorFecha.
  ///
  /// In es, this message translates to:
  /// **'Ordenar por fecha'**
  String get pacOrdenarPorFecha;

  /// No description provided for @pacMasRecientes.
  ///
  /// In es, this message translates to:
  /// **'Más recientes primero'**
  String get pacMasRecientes;

  /// No description provided for @pacMasAntiguas.
  ///
  /// In es, this message translates to:
  /// **'Más antiguas primero'**
  String get pacMasAntiguas;

  /// No description provided for @pacDeMasReciente.
  ///
  /// In es, this message translates to:
  /// **'De la más reciente a la más antigua'**
  String get pacDeMasReciente;

  /// No description provided for @pacErrorEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las especialidades. Revisa tu conexión e inténtalo de nuevo.'**
  String get pacErrorEspecialidades;

  /// No description provided for @pacErrorConsultas.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus consultas. Revisa tu conexión e inténtalo de nuevo.'**
  String get pacErrorConsultas;

  /// No description provided for @pacErrorBuscarConsultas.
  ///
  /// In es, this message translates to:
  /// **'No pudimos buscar tus consultas. Revisa tu conexión e inténtalo de nuevo.'**
  String get pacErrorBuscarConsultas;

  /// No description provided for @pacDetalleConsultaMal.
  ///
  /// In es, this message translates to:
  /// **'El detalle de esta consulta no llegó bien.'**
  String get pacDetalleConsultaMal;

  /// No description provided for @pacDemoErrorCredenciales.
  ///
  /// In es, this message translates to:
  /// **'Error de credenciales'**
  String get pacDemoErrorCredenciales;

  /// No description provided for @pacDemoCuentaSinActivar.
  ///
  /// In es, this message translates to:
  /// **'Cuenta sin activar'**
  String get pacDemoCuentaSinActivar;

  /// No description provided for @pacDemoFallaServicio.
  ///
  /// In es, this message translates to:
  /// **'Falla de servicio'**
  String get pacDemoFallaServicio;

  /// No description provided for @pacSinConsultasAgendadas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes consultas agendadas.'**
  String get pacSinConsultasAgendadas;

  /// No description provided for @pacTuProximaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Tu próxima consulta'**
  String get pacTuProximaConsulta;

  /// No description provided for @pacQueNecesitas.
  ///
  /// In es, this message translates to:
  /// **'¿Qué necesitas hacer?'**
  String get pacQueNecesitas;

  /// No description provided for @pacAgendaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Agenda una consulta con uno de nuestros médicos'**
  String get pacAgendaConsulta;

  /// No description provided for @pacTuResumen.
  ///
  /// In es, this message translates to:
  /// **'Tu resumen'**
  String get pacTuResumen;

  /// No description provided for @pacSinNovedades.
  ///
  /// In es, this message translates to:
  /// **'No hay novedades institucionales disponibles.'**
  String get pacSinNovedades;

  /// No description provided for @pacCargandoNovedades.
  ///
  /// In es, this message translates to:
  /// **'Cargando novedades'**
  String get pacCargandoNovedades;

  /// No description provided for @pacCargandoPerfil.
  ///
  /// In es, this message translates to:
  /// **'Cargando perfil'**
  String get pacCargandoPerfil;

  /// No description provided for @pacErrorPerfil.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el perfil.'**
  String get pacErrorPerfil;

  /// No description provided for @pacDatosCuenta.
  ///
  /// In es, this message translates to:
  /// **'Datos de la cuenta'**
  String get pacDatosCuenta;

  /// No description provided for @pacDatosCuentaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Estos datos los gestiona la institución y no se pueden editar.'**
  String get pacDatosCuentaDetalle;

  /// No description provided for @pacTipoUsuario.
  ///
  /// In es, this message translates to:
  /// **'Tipo de usuario'**
  String get pacTipoUsuario;

  /// No description provided for @pacDatosContacto.
  ///
  /// In es, this message translates to:
  /// **'Datos de contacto'**
  String get pacDatosContacto;

  /// No description provided for @pacModificarInformacion.
  ///
  /// In es, this message translates to:
  /// **'Modificar información'**
  String get pacModificarInformacion;

  /// No description provided for @pacTelefonoEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej. 099 123 456'**
  String get pacTelefonoEjemplo;

  /// No description provided for @pacDomicilioEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Calle, número, apartamento, ciudad'**
  String get pacDomicilioEjemplo;

  /// No description provided for @pacRecuperarExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el correo de tu cuenta y te enviaremos un enlace para definir una nueva contraseña.'**
  String get pacRecuperarExplicacion;

  /// No description provided for @pacVolverIniciarSesion.
  ///
  /// In es, this message translates to:
  /// **'Volver a iniciar sesión'**
  String get pacVolverIniciarSesion;

  /// No description provided for @pacCorreoEjemplo.
  ///
  /// In es, this message translates to:
  /// **'nombre@correo.com'**
  String get pacCorreoEjemplo;

  /// No description provided for @pacEnviarEnlace.
  ///
  /// In es, this message translates to:
  /// **'Enviar enlace'**
  String get pacEnviarEnlace;

  /// No description provided for @pacCreaTuCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crea tu cuenta'**
  String get pacCreaTuCuenta;

  /// No description provided for @pacRegistroMovilIntro.
  ///
  /// In es, this message translates to:
  /// **'Regístrate con la cédula y el correo dados de alta en la institución'**
  String get pacRegistroMovilIntro;

  /// No description provided for @pacCedula.
  ///
  /// In es, this message translates to:
  /// **'Cédula'**
  String get pacCedula;

  /// No description provided for @pacCedulaMovilAyuda.
  ///
  /// In es, this message translates to:
  /// **'Complétala, incluido el dígito verificador. Puedes usar puntos y guion.'**
  String get pacCedulaMovilAyuda;

  /// No description provided for @pacCorreoEjemploTuNombre.
  ///
  /// In es, this message translates to:
  /// **'tunombre@dominio.com'**
  String get pacCorreoEjemploTuNombre;

  /// No description provided for @pacYaTienesCuenta.
  ///
  /// In es, this message translates to:
  /// **'¿Ya tienes cuenta?'**
  String get pacYaTienesCuenta;

  /// No description provided for @pacIniciaSesion.
  ///
  /// In es, this message translates to:
  /// **'Inicia sesión'**
  String get pacIniciaSesion;

  /// No description provided for @pacCuentaCreadaRedirigiendo.
  ///
  /// In es, this message translates to:
  /// **'¡Cuenta creada con éxito! Redirigiendo…'**
  String get pacCuentaCreadaRedirigiendo;

  /// No description provided for @pacCompletaObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Completa todos los campos obligatorios.'**
  String get pacCompletaObligatorios;

  /// No description provided for @pacElegirEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Elegir especialidad'**
  String get pacElegirEspecialidad;

  /// No description provided for @pacReservaCodigoConfirmada.
  ///
  /// In es, this message translates to:
  /// **'Reserva {codigoReserva} confirmada.'**
  String pacReservaCodigoConfirmada(String codigoReserva);

  /// No description provided for @pacMedicoSeleccionado.
  ///
  /// In es, this message translates to:
  /// **'Médico seleccionado'**
  String get pacMedicoSeleccionado;

  /// No description provided for @pacReservaConfirmadaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Reserva confirmada'**
  String get pacReservaConfirmadaSemantica;

  /// No description provided for @pacPrefijoCodigo.
  ///
  /// In es, this message translates to:
  /// **'Código: #'**
  String get pacPrefijoCodigo;

  /// No description provided for @pacSinDato.
  ///
  /// In es, this message translates to:
  /// **'Sin dato'**
  String get pacSinDato;

  /// No description provided for @pacConfirmada.
  ///
  /// In es, this message translates to:
  /// **'Confirmada'**
  String get pacConfirmada;

  /// No description provided for @pacNotaVentanilla.
  ///
  /// In es, this message translates to:
  /// **'Guarda el código #{codigoReserva} y preséntalo en ventanilla al menos 15 minutos antes de la consulta.'**
  String pacNotaVentanilla(String codigoReserva);

  /// No description provided for @pacTodasLasFechas.
  ///
  /// In es, this message translates to:
  /// **'Todas las fechas'**
  String get pacTodasLasFechas;

  /// No description provided for @pacRangoConsulta.
  ///
  /// In es, this message translates to:
  /// **'Rango de la consulta'**
  String get pacRangoConsulta;

  /// No description provided for @pacConsultaRealizada.
  ///
  /// In es, this message translates to:
  /// **'Consulta realizada'**
  String get pacConsultaRealizada;

  /// No description provided for @pacSinConsultasPasadas.
  ///
  /// In es, this message translates to:
  /// **'No tienes consultas pasadas todavía.'**
  String get pacSinConsultasPasadas;

  /// No description provided for @pacSinReservasFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas con esos filtros.'**
  String get pacSinReservasFiltros;

  /// No description provided for @medConsultasCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 consulta} other{{cantidad} consultas}}'**
  String medConsultasCantidad(int cantidad);

  /// No description provided for @medReservasPendientes.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 reserva pendiente} other{{cantidad} reservas pendientes}}'**
  String medReservasPendientes(int cantidad);

  /// No description provided for @medPasesCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Sin pases} =1{1 pase} other{{cantidad} pases}}'**
  String medPasesCantidad(int cantidad);

  /// No description provided for @medPasesOtorgados.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{Se otorgó 1 pase.} other{Se otorgaron {cantidad} pases.}}'**
  String medPasesOtorgados(int cantidad);

  /// No description provided for @medConsultaRegistradaConPases.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Consulta médica #{id} registrada con éxito.} =1{Consulta médica #{id} registrada con éxito con 1 pase.} other{Consulta médica #{id} registrada con éxito con {cantidad} pases.}}'**
  String medConsultaRegistradaConPases(Object id, int cantidad);

  /// No description provided for @medReservasDia.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 reserva para este día} other{{cantidad} reservas para este día}}'**
  String medReservasDia(int cantidad);

  /// No description provided for @medReservasCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 reserva} other{{cantidad} reservas}}'**
  String medReservasCantidad(int cantidad);

  /// No description provided for @medTurnosCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 turno} other{{cantidad} turnos}}'**
  String medTurnosCantidad(int cantidad);

  /// No description provided for @medAgregarALas.
  ///
  /// In es, this message translates to:
  /// **'¿Agregar «{nombre}» a las {lista} del paciente?'**
  String medAgregarALas(String nombre, String lista);

  /// No description provided for @medQuitarDeLas.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar «{nombre}» de las {lista} del paciente?'**
  String medQuitarDeLas(String nombre, String lista);

  /// No description provided for @medVenceEl.
  ///
  /// In es, this message translates to:
  /// **'Vence el {fecha}'**
  String medVenceEl(String fecha);

  /// No description provided for @medSemanaDel.
  ///
  /// In es, this message translates to:
  /// **'Semana del {inicio} al {fin}'**
  String medSemanaDel(String inicio, String fin);

  /// No description provided for @medCedulaDato.
  ///
  /// In es, this message translates to:
  /// **'Cédula: {ci}'**
  String medCedulaDato(String ci);

  /// No description provided for @medConsultaNumero.
  ///
  /// In es, this message translates to:
  /// **'Consulta · número {numero}'**
  String medConsultaNumero(Object numero);

  /// No description provided for @medVolverCrearConsulta.
  ///
  /// In es, this message translates to:
  /// **'Volver a «Crear consulta»'**
  String get medVolverCrearConsulta;

  /// No description provided for @medSinConsultasPaciente.
  ///
  /// In es, this message translates to:
  /// **'El paciente no tiene consultas registradas.'**
  String get medSinConsultasPaciente;

  /// No description provided for @medErrorDetalleConsulta.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el detalle de la consulta.'**
  String get medErrorDetalleConsulta;

  /// No description provided for @medDiagnosticoDato.
  ///
  /// In es, this message translates to:
  /// **'Diagnóstico: {diagnostico}'**
  String medDiagnosticoDato(String diagnostico);

  /// No description provided for @medInicioDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Módulos y funciones disponibles para médicos.'**
  String get medInicioDescripcion;

  /// No description provided for @medMisTurnos.
  ///
  /// In es, this message translates to:
  /// **'Mis turnos'**
  String get medMisTurnos;

  /// No description provided for @medMisTurnosDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta tu agenda semanal y quién reservó en cada turno.'**
  String get medMisTurnosDescripcion;

  /// No description provided for @medCrearConsulta.
  ///
  /// In es, this message translates to:
  /// **'Crear consulta'**
  String get medCrearConsulta;

  /// No description provided for @medCrearConsultaDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Elige un paciente con la orden emitida y registra su consulta.'**
  String get medCrearConsultaDescripcion;

  /// No description provided for @medOtorgarPase.
  ///
  /// In es, this message translates to:
  /// **'Otorgar pase'**
  String get medOtorgarPase;

  /// No description provided for @medOtorgarPaseDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Otorga un pase a otra especialidad o renueva uno existente.'**
  String get medOtorgarPaseDescripcion;

  /// No description provided for @medNovedadesDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta los avisos y novedades de la institución.'**
  String get medNovedadesDescripcion;

  /// No description provided for @medPerfilDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta y actualiza tu información personal.'**
  String get medPerfilDescripcion;

  /// No description provided for @medTituloPestana.
  ///
  /// In es, this message translates to:
  /// **'Médico - MediSync'**
  String get medTituloPestana;

  /// No description provided for @medCambiosAlConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Los cambios se guardan al confirmar la consulta.'**
  String get medCambiosAlConfirmar;

  /// No description provided for @medErrorAntecedentes.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las enfermedades y alergias.'**
  String get medErrorAntecedentes;

  /// No description provided for @medEscribeAAgregar.
  ///
  /// In es, this message translates to:
  /// **'Escribe la {singular} a agregar.'**
  String medEscribeAAgregar(String singular);

  /// No description provided for @medMaximoCaracteres.
  ///
  /// In es, this message translates to:
  /// **'Admite como máximo {maximo} caracteres.'**
  String medMaximoCaracteres(int maximo);

  /// No description provided for @medYaEnLista.
  ///
  /// In es, this message translates to:
  /// **'Ya está en la lista.'**
  String get medYaEnLista;

  /// No description provided for @comunAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get comunAgregar;

  /// No description provided for @comunQuitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get comunQuitar;

  /// No description provided for @medSeAgregaAlConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Se agrega al confirmar la consulta'**
  String get medSeAgregaAlConfirmar;

  /// No description provided for @medSeQuitaAlConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Se quita al confirmar la consulta'**
  String get medSeQuitaAlConfirmar;

  /// No description provided for @comunDeshacer.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get comunDeshacer;

  /// No description provided for @medAgregarSingular.
  ///
  /// In es, this message translates to:
  /// **'Agregar {singular}'**
  String medAgregarSingular(String singular);

  /// No description provided for @medSinConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Sin confirmar'**
  String get medSinConfirmar;

  /// No description provided for @medAgregarPase.
  ///
  /// In es, this message translates to:
  /// **'Agregar pase'**
  String get medAgregarPase;

  /// No description provided for @medSinEspecialidadesConPase.
  ///
  /// In es, this message translates to:
  /// **'No hay más especialidades que requieran pase.'**
  String get medSinEspecialidadesConPase;

  /// No description provided for @medIndicaVigencia.
  ///
  /// In es, this message translates to:
  /// **'Indica la vigencia del pase (de {minimo} a {maximo} meses).'**
  String medIndicaVigencia(int minimo, int maximo);

  /// No description provided for @medVigenciaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La vigencia del pase debe ser de {minimo} a {maximo} meses.'**
  String medVigenciaInvalida(int minimo, int maximo);

  /// No description provided for @medErrorEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las especialidades.'**
  String get medErrorEspecialidades;

  /// No description provided for @medSeleccionaEspecialidadPase.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la especialidad del pase.'**
  String get medSeleccionaEspecialidadPase;

  /// No description provided for @medPases.
  ///
  /// In es, this message translates to:
  /// **'Pases'**
  String get medPases;

  /// No description provided for @medPasesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Agrega los pases que necesite el paciente. Un pase a la especialidad de la consulta es una renovación; a otra, una derivación.'**
  String get medPasesExplicacion;

  /// No description provided for @medConsultaSinPases.
  ///
  /// In es, this message translates to:
  /// **'La consulta no tiene pases.'**
  String get medConsultaSinPases;

  /// No description provided for @medNuevoPase.
  ///
  /// In es, this message translates to:
  /// **'Nuevo pase'**
  String get medNuevoPase;

  /// No description provided for @medAgregarALista.
  ///
  /// In es, this message translates to:
  /// **'Agregar a la lista'**
  String get medAgregarALista;

  /// No description provided for @medReintentarEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Reintentar especialidades'**
  String get medReintentarEspecialidades;

  /// No description provided for @medBuscarEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Buscar especialidad'**
  String get medBuscarEspecialidad;

  /// No description provided for @medSinCoincidenciasEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'No hay especialidades que coincidan con la búsqueda.'**
  String get medSinCoincidenciasEspecialidad;

  /// No description provided for @medVigenciaPase.
  ///
  /// In es, this message translates to:
  /// **'Vigencia del pase'**
  String get medVigenciaPase;

  /// No description provided for @medVigenciaRango.
  ///
  /// In es, this message translates to:
  /// **'Vigencia ({minimo} a {maximo} meses)'**
  String medVigenciaRango(int minimo, int maximo);

  /// No description provided for @medUnMesMenos.
  ///
  /// In es, this message translates to:
  /// **'Un mes menos'**
  String get medUnMesMenos;

  /// No description provided for @medMeses.
  ///
  /// In es, this message translates to:
  /// **'Meses'**
  String get medMeses;

  /// No description provided for @medUnMesMas.
  ///
  /// In es, this message translates to:
  /// **'Un mes más'**
  String get medUnMesMas;

  /// No description provided for @medQuitarPase.
  ///
  /// In es, this message translates to:
  /// **'Quitar pase'**
  String get medQuitarPase;

  /// No description provided for @medCrearConsultaExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Reservas de hoy con la orden emitida que todavía no tienen consulta. La consulta se registra el mismo día de la reserva. Elige al paciente para registrarla.'**
  String get medCrearConsultaExplicacion;

  /// No description provided for @medSinReservasHoy.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas de hoy con la orden emitida pendientes de consulta.'**
  String get medSinReservasHoy;

  /// No description provided for @medSinCoincidenciasPaciente.
  ///
  /// In es, this message translates to:
  /// **'Ningún paciente coincide con la búsqueda.'**
  String get medSinCoincidenciasPaciente;

  /// No description provided for @medHoyNombre.
  ///
  /// In es, this message translates to:
  /// **'Hoy · {nombre}'**
  String medHoyNombre(String nombre);

  /// No description provided for @medAyerNombre.
  ///
  /// In es, this message translates to:
  /// **'Ayer · {nombre}'**
  String medAyerNombre(String nombre);

  /// No description provided for @medBuscarPaciente.
  ///
  /// In es, this message translates to:
  /// **'Buscar paciente por nombre o cédula'**
  String get medBuscarPaciente;

  /// No description provided for @medPacienteSinNombre.
  ///
  /// In es, this message translates to:
  /// **'Paciente sin nombre disponible'**
  String get medPacienteSinNombre;

  /// No description provided for @medCiDato.
  ///
  /// In es, this message translates to:
  /// **'CI {ci}'**
  String medCiDato(String ci);

  /// No description provided for @medHorarioNoInformado.
  ///
  /// In es, this message translates to:
  /// **'Horario no informado'**
  String get medHorarioNoInformado;

  /// No description provided for @medNumeroDato.
  ///
  /// In es, this message translates to:
  /// **'Número {numero}'**
  String medNumeroDato(Object numero);

  /// No description provided for @medVerHistoriaClinica.
  ///
  /// In es, this message translates to:
  /// **'Ver historia clínica'**
  String get medVerHistoriaClinica;

  /// No description provided for @medEtiquetaHistoria.
  ///
  /// In es, this message translates to:
  /// **'MÉDICO · HISTORIA CLÍNICA'**
  String get medEtiquetaHistoria;

  /// No description provided for @medTodasLasConsultas.
  ///
  /// In es, this message translates to:
  /// **'Todas las consultas del paciente, también las de otros médicos.'**
  String get medTodasLasConsultas;

  /// No description provided for @medInicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Inicio de médico'**
  String get medInicioTitulo;

  /// No description provided for @medInicioSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Módulos y funciones disponibles'**
  String get medInicioSubtitulo;

  /// No description provided for @medTurnosAsignados.
  ///
  /// In es, this message translates to:
  /// **'Turnos asignados'**
  String get medTurnosAsignados;

  /// No description provided for @medTurnosHabilitados.
  ///
  /// In es, this message translates to:
  /// **'Turnos habilitados'**
  String get medTurnosHabilitados;

  /// No description provided for @medTurnosHoy.
  ///
  /// In es, this message translates to:
  /// **'Turnos de hoy'**
  String get medTurnosHoy;

  /// No description provided for @medReservasActivas.
  ///
  /// In es, this message translates to:
  /// **'Reservas activas'**
  String get medReservasActivas;

  /// No description provided for @medOtorgarPaseExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Consultas que registraste, de la más reciente a la más antigua. Elige una para agregarle pases (hasta {dias} días después de la consulta); los datos de la consulta no se modifican.'**
  String medOtorgarPaseExplicacion(int dias);

  /// No description provided for @medSinConsultasRegistradas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no registraste consultas.'**
  String get medSinConsultasRegistradas;

  /// No description provided for @medSinCoincidenciasFiltro.
  ///
  /// In es, this message translates to:
  /// **'Ninguna consulta coincide con el filtro.'**
  String get medSinCoincidenciasFiltro;

  /// No description provided for @medFechaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Fecha de la consulta'**
  String get medFechaConsulta;

  /// No description provided for @medFiltrarPorFecha.
  ///
  /// In es, this message translates to:
  /// **'Filtrar por fecha'**
  String get medFiltrarPorFecha;

  /// No description provided for @medQuitarFiltroFecha.
  ///
  /// In es, this message translates to:
  /// **'Quitar filtro de fecha'**
  String get medQuitarFiltroFecha;

  /// No description provided for @medCargandoPuntos.
  ///
  /// In es, this message translates to:
  /// **'Cargando...'**
  String get medCargandoPuntos;

  /// No description provided for @medVerMasConsultas.
  ///
  /// In es, this message translates to:
  /// **'Ver más consultas'**
  String get medVerMasConsultas;

  /// No description provided for @medFueraDePlazo.
  ///
  /// In es, this message translates to:
  /// **'Fuera de plazo para pases'**
  String get medFueraDePlazo;

  /// No description provided for @medAgregarPasesConsulta.
  ///
  /// In es, this message translates to:
  /// **'Agregar pases a la consulta'**
  String get medAgregarPasesConsulta;

  /// No description provided for @medErrorOtorgarPases.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron otorgar los pases. Inténtalo de nuevo.'**
  String get medErrorOtorgarPases;

  /// No description provided for @medVolverOtorgarPase.
  ///
  /// In es, this message translates to:
  /// **'Volver a «Otorgar pase»'**
  String get medVolverOtorgarPase;

  /// No description provided for @medEtiquetaPases.
  ///
  /// In es, this message translates to:
  /// **'MÉDICO · PASES'**
  String get medEtiquetaPases;

  /// No description provided for @medDatosNoModificables.
  ///
  /// In es, this message translates to:
  /// **'Los datos de la consulta no se pueden modificar; solo puedes agregarle pases.'**
  String get medDatosNoModificables;

  /// No description provided for @medDatosConsulta.
  ///
  /// In es, this message translates to:
  /// **'Datos de la consulta'**
  String get medDatosConsulta;

  /// No description provided for @medPasesOriginados.
  ///
  /// In es, this message translates to:
  /// **'Pases que originó la consulta. Puedes agregar más (hasta {dias} días después de la consulta): uno a la especialidad de la consulta es una renovación; a otra, una derivación.'**
  String medPasesOriginados(int dias);

  /// No description provided for @medPasesOriginadosFueraPlazo.
  ///
  /// In es, this message translates to:
  /// **'Pases que originó la consulta. Pasaron más de {dias} días desde la consulta: ya no se le pueden agregar pases.'**
  String medPasesOriginadosFueraPlazo(int dias);

  /// No description provided for @medOtorgandoPases.
  ///
  /// In es, this message translates to:
  /// **'Otorgando pases…'**
  String get medOtorgandoPases;

  /// No description provided for @medConfirmarPases.
  ///
  /// In es, this message translates to:
  /// **'Confirmar pases'**
  String get medConfirmarPases;

  /// No description provided for @medErrorInesperadoRegistrar.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un error inesperado al registrar la consulta: {error}'**
  String medErrorInesperadoRegistrar(Object error);

  /// No description provided for @comunOcultar.
  ///
  /// In es, this message translates to:
  /// **'Ocultar'**
  String get comunOcultar;

  /// No description provided for @comunVer.
  ///
  /// In es, this message translates to:
  /// **'Ver'**
  String get comunVer;

  /// No description provided for @medContraerHistoria.
  ///
  /// In es, this message translates to:
  /// **'Contraer historia clínica'**
  String get medContraerHistoria;

  /// No description provided for @medExpandirHistoria.
  ///
  /// In es, this message translates to:
  /// **'Expandir historia clínica'**
  String get medExpandirHistoria;

  /// No description provided for @medEtiquetaConsulta.
  ///
  /// In es, this message translates to:
  /// **'MÉDICO · CONSULTA CLÍNICA'**
  String get medEtiquetaConsulta;

  /// No description provided for @medRegistrarDatosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Registrar datos de consulta médica'**
  String get medRegistrarDatosTitulo;

  /// No description provided for @medRegistrarDatosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Registra en la historia clínica del paciente los datos de la consulta realizada e indica diagnóstico, tratamiento y seguimiento.'**
  String get medRegistrarDatosExplicacion;

  /// No description provided for @medDatosConsultaRealizada.
  ///
  /// In es, this message translates to:
  /// **'Datos de la consulta realizada'**
  String get medDatosConsultaRealizada;

  /// No description provided for @medCedulaPacienteObligatoria.
  ///
  /// In es, this message translates to:
  /// **'Cédula de identidad del paciente *'**
  String get medCedulaPacienteObligatoria;

  /// No description provided for @medCedulaEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Si la cédula es 1.234.567-8, ingresa: 12345678'**
  String get medCedulaEjemplo;

  /// No description provided for @medIngresaCedula.
  ///
  /// In es, this message translates to:
  /// **'Ingresa la cédula del paciente'**
  String get medIngresaCedula;

  /// No description provided for @medCedulaSoloNumeros.
  ///
  /// In es, this message translates to:
  /// **'Ingresa la cédula usando solo números, puntos o guion'**
  String get medCedulaSoloNumeros;

  /// No description provided for @medCedulaDigitos.
  ///
  /// In es, this message translates to:
  /// **'La cédula debe contener 7 u 8 dígitos numéricos'**
  String get medCedulaDigitos;

  /// No description provided for @medIdReservaObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Identificador de la reserva *'**
  String get medIdReservaObligatorio;

  /// No description provided for @medIdReservaEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej. 28'**
  String get medIdReservaEjemplo;

  /// No description provided for @medIngresaIdReserva.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el identificador de la reserva'**
  String get medIngresaIdReserva;

  /// No description provided for @medIdReservaInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un identificador de reserva válido'**
  String get medIdReservaInvalido;

  /// No description provided for @medMotivoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Motivo de la consulta *'**
  String get medMotivoObligatorio;

  /// No description provided for @medMotivoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Describe el motivo expresado por el paciente o causa de la atención…'**
  String get medMotivoAyuda;

  /// No description provided for @medIngresaMotivo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el motivo de la consulta'**
  String get medIngresaMotivo;

  /// No description provided for @medDiagnosticoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Diagnóstico *'**
  String get medDiagnosticoObligatorio;

  /// No description provided for @medDiagnosticoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Diagnóstico clínico, hallazgos médicos o impresión diagnóstica…'**
  String get medDiagnosticoAyuda;

  /// No description provided for @medIngresaDiagnostico.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el diagnóstico'**
  String get medIngresaDiagnostico;

  /// No description provided for @medTratamientoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Tratamiento indicado *'**
  String get medTratamientoObligatorio;

  /// No description provided for @medTratamientoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Medicamentos, dosis, pautas terapéuticas o procedimientos a seguir…'**
  String get medTratamientoAyuda;

  /// No description provided for @medIngresaTratamiento.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el tratamiento indicado'**
  String get medIngresaTratamiento;

  /// No description provided for @medSeguimientoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Instrucciones de seguimiento *'**
  String get medSeguimientoObligatorio;

  /// No description provided for @medSeguimientoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Pautas de alarma, cuidados complementarios, fecha prevista de próximo control…'**
  String get medSeguimientoAyuda;

  /// No description provided for @medIngresaSeguimiento.
  ///
  /// In es, this message translates to:
  /// **'Ingresa las instrucciones de seguimiento'**
  String get medIngresaSeguimiento;

  /// No description provided for @medOtrosDatosOpcional.
  ///
  /// In es, this message translates to:
  /// **'Otros datos u observaciones (opcional)'**
  String get medOtrosDatosOpcional;

  /// No description provided for @medOtrosDatosAyuda.
  ///
  /// In es, this message translates to:
  /// **'Observaciones complementarias, antecedentes relevantes…'**
  String get medOtrosDatosAyuda;

  /// No description provided for @medOtorgado.
  ///
  /// In es, this message translates to:
  /// **'Otorgado'**
  String get medOtorgado;

  /// No description provided for @medSeOtorgaAlConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Se otorga al confirmar'**
  String get medSeOtorgaAlConfirmar;

  /// No description provided for @medFueraPlazoPases.
  ///
  /// In es, this message translates to:
  /// **'Pasaron más de {dias} días desde la consulta: ya no se pueden otorgar pases a partir de ella.'**
  String medFueraPlazoPases(int dias);

  /// No description provided for @medConsultaRegistrada.
  ///
  /// In es, this message translates to:
  /// **'Consulta registrada'**
  String get medConsultaRegistrada;

  /// No description provided for @medRegistrandoConsulta.
  ///
  /// In es, this message translates to:
  /// **'Registrando consulta…'**
  String get medRegistrandoConsulta;

  /// No description provided for @medConfirmarRegistrar.
  ///
  /// In es, this message translates to:
  /// **'Confirmar y registrar consulta'**
  String get medConfirmarRegistrar;

  /// No description provided for @comunLimpiar.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get comunLimpiar;

  /// No description provided for @medReservasDeEseDia.
  ///
  /// In es, this message translates to:
  /// **'Reservas de ese día'**
  String get medReservasDeEseDia;

  /// No description provided for @medSeleccionaDia.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un día para ver quién reservó en cada turno.'**
  String get medSeleccionaDia;

  /// No description provided for @medSinTurnosDia.
  ///
  /// In es, this message translates to:
  /// **'No tienes turnos este día.'**
  String get medSinTurnosDia;

  /// No description provided for @medTurnoHorario.
  ///
  /// In es, this message translates to:
  /// **'Turno {horaInicio}–{horaFin}'**
  String medTurnoHorario(String horaInicio, String horaFin);

  /// No description provided for @medNadieReservo.
  ///
  /// In es, this message translates to:
  /// **'Nadie reservó en este turno.'**
  String get medNadieReservo;

  /// No description provided for @medOrdenEmitida.
  ///
  /// In es, this message translates to:
  /// **'Orden emitida'**
  String get medOrdenEmitida;

  /// No description provided for @medReservada.
  ///
  /// In es, this message translates to:
  /// **'Reservada'**
  String get medReservada;

  /// No description provided for @medTurnosSemana.
  ///
  /// In es, this message translates to:
  /// **'Turnos de la semana'**
  String get medTurnosSemana;

  /// No description provided for @medSeleccionarSemana.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar una semana'**
  String get medSeleccionarSemana;

  /// No description provided for @medFechaSemana.
  ///
  /// In es, this message translates to:
  /// **'Fecha de la semana'**
  String get medFechaSemana;

  /// No description provided for @medFechaInvalida.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una fecha válida.'**
  String get medFechaInvalida;

  /// No description provided for @medFechaNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una fecha disponible.'**
  String get medFechaNoDisponible;

  /// No description provided for @medSemanaAnterior.
  ///
  /// In es, this message translates to:
  /// **'Semana anterior'**
  String get medSemanaAnterior;

  /// No description provided for @medElegirSemana.
  ///
  /// In es, this message translates to:
  /// **'Elegir semana'**
  String get medElegirSemana;

  /// No description provided for @medSemanaSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Semana siguiente'**
  String get medSemanaSiguiente;

  /// No description provided for @medEstaSemana.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get medEstaSemana;

  /// No description provided for @medCargandoReservasSemana.
  ///
  /// In es, this message translates to:
  /// **'Cargando las reservas de la semana…'**
  String get medCargandoReservasSemana;

  /// No description provided for @medErrorReservasSemana.
  ///
  /// In es, this message translates to:
  /// **'No se pueden calcular las reservas de la semana. Vuelve a intentarlo.'**
  String get medErrorReservasSemana;

  /// No description provided for @medSinDiasRango.
  ///
  /// In es, this message translates to:
  /// **'No hay días que cumplan el rango de reservas en esta semana.'**
  String get medSinDiasRango;

  /// No description provided for @medSinTurnosSemana.
  ///
  /// In es, this message translates to:
  /// **'No tienes turnos habilitados para esta semana.'**
  String get medSinTurnosSemana;

  /// No description provided for @medMisTurnosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Elige un día para ver quién reservó en cada turno. Las consultas se cargan desde «Crear consulta».'**
  String get medMisTurnosExplicacion;

  /// No description provided for @medErrorPacientesTurno.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los pacientes del turno.'**
  String get medErrorPacientesTurno;

  /// No description provided for @medCantidadesInvalidas.
  ///
  /// In es, this message translates to:
  /// **'Ingresa cantidades de reservas válidas.'**
  String get medCantidadesInvalidas;

  /// No description provided for @medMinimoSuperaMaximo.
  ///
  /// In es, this message translates to:
  /// **'El mínimo no puede superar al máximo.'**
  String get medMinimoSuperaMaximo;

  /// No description provided for @medReservasPorDia.
  ///
  /// In es, this message translates to:
  /// **'Reservas por día'**
  String get medReservasPorDia;

  /// No description provided for @medReservasPorDiaExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Suma las reservas de todos los turnos del día en la semana seleccionada.'**
  String get medReservasPorDiaExplicacion;

  /// No description provided for @medMinimoReservas.
  ///
  /// In es, this message translates to:
  /// **'Mínimo de reservas'**
  String get medMinimoReservas;

  /// No description provided for @medMaximoReservas.
  ///
  /// In es, this message translates to:
  /// **'Máximo de reservas'**
  String get medMaximoReservas;

  /// No description provided for @medFiltrarDias.
  ///
  /// In es, this message translates to:
  /// **'Filtrar días'**
  String get medFiltrarDias;

  /// No description provided for @medLimpiarFiltro.
  ///
  /// In es, this message translates to:
  /// **'Limpiar filtro'**
  String get medLimpiarFiltro;

  /// No description provided for @medFiltrosAplicados.
  ///
  /// In es, this message translates to:
  /// **'Filtros aplicados:'**
  String get medFiltrosAplicados;

  /// No description provided for @medSinFiltrosReservas.
  ///
  /// In es, this message translates to:
  /// **'Sin filtros de reservas'**
  String get medSinFiltrosReservas;

  /// No description provided for @medMinimoDato.
  ///
  /// In es, this message translates to:
  /// **'Mínimo: {minimo} reservas/día'**
  String medMinimoDato(Object minimo);

  /// No description provided for @medMaximoDato.
  ///
  /// In es, this message translates to:
  /// **'Máximo: {maximo} reservas/día'**
  String medMaximoDato(Object maximo);

  /// No description provided for @medReintentarPacientes.
  ///
  /// In es, this message translates to:
  /// **'Reintentar pacientes'**
  String get medReintentarPacientes;

  /// No description provided for @medEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Especialidades'**
  String get medEspecialidades;

  /// No description provided for @medEspecialidadesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Busca por nombre y consulta si se requiere pase previo.'**
  String get medEspecialidadesExplicacion;

  /// No description provided for @medBuscarEspecialidadNombre.
  ///
  /// In es, this message translates to:
  /// **'Buscar especialidad por nombre'**
  String get medBuscarEspecialidadNombre;

  /// No description provided for @medSinEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'No hay especialidades disponibles.'**
  String get medSinEspecialidades;

  /// No description provided for @medSinEspecialidadesNombre.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron especialidades con ese nombre.'**
  String get medSinEspecialidadesNombre;

  /// No description provided for @medRequierePase.
  ///
  /// In es, this message translates to:
  /// **'Requiere pase'**
  String get medRequierePase;

  /// No description provided for @medNoRequierePase.
  ///
  /// In es, this message translates to:
  /// **'No requiere pase'**
  String get medNoRequierePase;

  /// No description provided for @medMesesCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 mes} other{{cantidad} meses}}'**
  String medMesesCantidad(int cantidad);

  /// No description provided for @medPaseDetalle.
  ///
  /// In es, this message translates to:
  /// **'{tipo} · {meses}Vence el {fecha} · {estado}'**
  String medPaseDetalle(String tipo, String meses, String fecha, String estado);

  /// No description provided for @medEnfermedades.
  ///
  /// In es, this message translates to:
  /// **'Enfermedades'**
  String get medEnfermedades;

  /// No description provided for @medEnfermedad.
  ///
  /// In es, this message translates to:
  /// **'enfermedad'**
  String get medEnfermedad;

  /// No description provided for @medSinEnfermedades.
  ///
  /// In es, this message translates to:
  /// **'Sin enfermedades registradas.'**
  String get medSinEnfermedades;

  /// No description provided for @medAlergias.
  ///
  /// In es, this message translates to:
  /// **'Alergias'**
  String get medAlergias;

  /// No description provided for @medAlergia.
  ///
  /// In es, this message translates to:
  /// **'alergia'**
  String get medAlergia;

  /// No description provided for @medSinAlergias.
  ///
  /// In es, this message translates to:
  /// **'Sin alergias registradas.'**
  String get medSinAlergias;

  /// No description provided for @medRenovacion.
  ///
  /// In es, this message translates to:
  /// **'Renovación de especialidad'**
  String get medRenovacion;

  /// No description provided for @medDerivacion.
  ///
  /// In es, this message translates to:
  /// **'Derivación a otra especialidad'**
  String get medDerivacion;

  /// No description provided for @medPaseHabilitado.
  ///
  /// In es, this message translates to:
  /// **'Habilitado'**
  String get medPaseHabilitado;

  /// No description provided for @medPaseEnUso.
  ///
  /// In es, this message translates to:
  /// **'En uso'**
  String get medPaseEnUso;

  /// No description provided for @medPaseConsumido.
  ///
  /// In es, this message translates to:
  /// **'Consumido'**
  String get medPaseConsumido;

  /// No description provided for @funNumerosAsignaran.
  ///
  /// In es, this message translates to:
  /// **'Números que se asignarán:'**
  String get funNumerosAsignaran;

  /// No description provided for @funReservasEncontradas.
  ///
  /// In es, this message translates to:
  /// **'Reservas de hoy · {mostradas} de {total} {cantidad, plural, =1{reserva encontrada} other{reservas encontradas}}'**
  String funReservasEncontradas(int mostradas, int total, num cantidad);

  /// No description provided for @funFechaALas.
  ///
  /// In es, this message translates to:
  /// **'{fecha} a las {hora}'**
  String funFechaALas(String fecha, String hora);

  /// No description provided for @funReservasSeMantienen.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{Se mantiene 1 reserva confirmada. La suspensión comienza después de la última consulta reservada.} other{Se mantienen {cantidad} reservas confirmadas. La suspensión comienza después de la última consulta reservada.}}'**
  String funReservasSeMantienen(int cantidad);

  /// No description provided for @funNumerosCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 número} other{{cantidad} números}}'**
  String funNumerosCantidad(int cantidad);

  /// No description provided for @funTurnosAtencionCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 turno de atención} other{{cantidad} turnos de atención}}'**
  String funTurnosAtencionCantidad(int cantidad);

  /// No description provided for @funPiso.
  ///
  /// In es, this message translates to:
  /// **'Piso {piso}'**
  String funPiso(Object piso);

  /// No description provided for @funEtiquetaAtencionSemanal.
  ///
  /// In es, this message translates to:
  /// **'Funcionario · Atención semanal'**
  String get funEtiquetaAtencionSemanal;

  /// No description provided for @funAltaTurno.
  ///
  /// In es, this message translates to:
  /// **'Alta de turno'**
  String get funAltaTurno;

  /// No description provided for @funAltaTurnoExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Registra un horario de atención que se repetirá cada semana.'**
  String get funAltaTurnoExplicacion;

  /// No description provided for @funDatosTurno.
  ///
  /// In es, this message translates to:
  /// **'Datos del turno'**
  String get funDatosTurno;

  /// No description provided for @funTurnoRegistrado.
  ///
  /// In es, this message translates to:
  /// **'Turno registrado'**
  String get funTurnoRegistrado;

  /// No description provided for @funDiaSemana.
  ///
  /// In es, this message translates to:
  /// **'Día de la semana'**
  String get funDiaSemana;

  /// No description provided for @funHoraInicio.
  ///
  /// In es, this message translates to:
  /// **'Hora de inicio'**
  String get funHoraInicio;

  /// No description provided for @funHoraFin.
  ///
  /// In es, this message translates to:
  /// **'Hora de fin'**
  String get funHoraFin;

  /// No description provided for @funSeleccionarDia.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar día'**
  String get funSeleccionarDia;

  /// No description provided for @funSeleccionarMedico.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar médico'**
  String get funSeleccionarMedico;

  /// No description provided for @funSeleccionarConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar consultorio'**
  String get funSeleccionarConsultorio;

  /// No description provided for @funEspecialidadPrimero.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una especialidad primero'**
  String get funEspecialidadPrimero;

  /// No description provided for @funSinMedicosEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'No hay médicos registrados para esta especialidad.'**
  String get funSinMedicosEspecialidad;

  /// No description provided for @funSeleccionaDia.
  ///
  /// In es, this message translates to:
  /// **'Selecciona el día'**
  String get funSeleccionaDia;

  /// No description provided for @funSeleccionaEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la especialidad'**
  String get funSeleccionaEspecialidad;

  /// No description provided for @funSeleccionaHora.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la hora'**
  String get funSeleccionaHora;

  /// No description provided for @funSeleccionaMedico.
  ///
  /// In es, this message translates to:
  /// **'Selecciona el médico'**
  String get funSeleccionaMedico;

  /// No description provided for @funSeleccionaConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Selecciona el consultorio'**
  String get funSeleccionaConsultorio;

  /// No description provided for @funDarDeAltaTurno.
  ///
  /// In es, this message translates to:
  /// **'Dar de alta turno'**
  String get funDarDeAltaTurno;

  /// No description provided for @funVerTurnosAtencion.
  ///
  /// In es, this message translates to:
  /// **'Ver turnos de atención'**
  String get funVerTurnosAtencion;

  /// No description provided for @funDia.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get funDia;

  /// No description provided for @funHorario.
  ///
  /// In es, this message translates to:
  /// **'Horario'**
  String get funHorario;

  /// No description provided for @funNumerosDisponibles.
  ///
  /// In es, this message translates to:
  /// **'Números disponibles'**
  String get funNumerosDisponibles;

  /// No description provided for @funAltaTurnoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Completa los campos, indica un horario de fin posterior al inicio y horas en punto o y media.'**
  String get funAltaTurnoInvalido;

  /// No description provided for @funTurnoDadoDeAlta.
  ///
  /// In es, this message translates to:
  /// **'Turno dado de alta. Ya está disponible para reservar órdenes.'**
  String get funTurnoDadoDeAlta;

  /// No description provided for @funNumerosDetalle.
  ///
  /// In es, this message translates to:
  /// **'(1 cada 30 minutos)'**
  String get funNumerosDetalle;

  /// No description provided for @funInicioDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Módulos y funciones disponibles para funcionarios.'**
  String get funInicioDescripcion;

  /// No description provided for @funAltaTurnoDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Registra un nuevo turno semanal de atención.'**
  String get funAltaTurnoDescripcion;

  /// No description provided for @funSuspenderTurno.
  ///
  /// In es, this message translates to:
  /// **'Suspender turno'**
  String get funSuspenderTurno;

  /// No description provided for @funSuspenderTurnoDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Suspende temporal o permanentemente un turno semanal.'**
  String get funSuspenderTurnoDescripcion;

  /// No description provided for @funHabilitarTurno.
  ///
  /// In es, this message translates to:
  /// **'Habilitar turno'**
  String get funHabilitarTurno;

  /// No description provided for @funHabilitarTurnoDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Rehabilita un turno suspendido y, si es necesario, cambia el día o el horario semanal.'**
  String get funHabilitarTurnoDescripcion;

  /// No description provided for @funTurnosPorConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Turnos por consultorio'**
  String get funTurnosPorConsultorio;

  /// No description provided for @funTurnosPorConsultorioDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Filtra los turnos existentes por consultorio y, opcionalmente, por día de la semana.'**
  String get funTurnosPorConsultorioDescripcion;

  /// No description provided for @funEmitirOrden.
  ///
  /// In es, this message translates to:
  /// **'Emitir orden'**
  String get funEmitirOrden;

  /// No description provided for @funEmitirOrdenDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Emite una orden a partir de una reserva confirmada.'**
  String get funEmitirOrdenDescripcion;

  /// No description provided for @funPerfilDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Información personal disponible.'**
  String get funPerfilDescripcion;

  /// No description provided for @funTituloPestana.
  ///
  /// In es, this message translates to:
  /// **'Funcionario - MediSync'**
  String get funTituloPestana;

  /// No description provided for @funPdfSoloWeb.
  ///
  /// In es, this message translates to:
  /// **'La descarga del PDF está disponible en la versión web.'**
  String get funPdfSoloWeb;

  /// No description provided for @funCedulaConNumeros.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una cédula que contenga números.'**
  String get funCedulaConNumeros;

  /// No description provided for @funIdReservaInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un identificador de reserva válido.'**
  String get funIdReservaInvalido;

  /// No description provided for @funConfirmarEmision.
  ///
  /// In es, this message translates to:
  /// **'Vas a emitir la orden de {paciente} para {especialidad}. Esta acción no se puede deshacer.'**
  String funConfirmarEmision(String paciente, String especialidad);

  /// No description provided for @funOrdenEmitidaPreparando.
  ///
  /// In es, this message translates to:
  /// **'Orden emitida. Preparando la descarga del PDF…'**
  String get funOrdenEmitidaPreparando;

  /// No description provided for @funOrdenEmitidaDescargada.
  ///
  /// In es, this message translates to:
  /// **'Orden emitida y PDF descargado.'**
  String get funOrdenEmitidaDescargada;

  /// No description provided for @funPdfNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'La orden se emitió correctamente, pero esta plataforma no permite descargar el PDF: {error}'**
  String funPdfNoPermitido(Object error);

  /// No description provided for @funPdfNoDescargado.
  ///
  /// In es, this message translates to:
  /// **'La orden se emitió correctamente, pero no se pudo descargar el PDF: {error}'**
  String funPdfNoDescargado(Object error);

  /// No description provided for @funEtiquetaVentanilla.
  ///
  /// In es, this message translates to:
  /// **'FUNCIONARIO · ATENCIÓN EN VENTANILLA'**
  String get funEtiquetaVentanilla;

  /// No description provided for @funEmitirOrdenExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Busca la reserva del paciente que se presenta en ventanilla y emite su orden de atención.'**
  String get funEmitirOrdenExplicacion;

  /// No description provided for @funBuscarReservasHoy.
  ///
  /// In es, this message translates to:
  /// **'Buscar reservas de hoy'**
  String get funBuscarReservasHoy;

  /// No description provided for @funIdReserva.
  ///
  /// In es, this message translates to:
  /// **'ID de la reserva'**
  String get funIdReserva;

  /// No description provided for @funNombrePaciente.
  ///
  /// In es, this message translates to:
  /// **'Nombre del paciente'**
  String get funNombrePaciente;

  /// No description provided for @funBuscarReservas.
  ///
  /// In es, this message translates to:
  /// **'Buscar reservas'**
  String get funBuscarReservas;

  /// No description provided for @funSinReservasPendientes.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas pendientes de emisión que coincidan con la búsqueda.'**
  String get funSinReservasPendientes;

  /// No description provided for @funCargarMasReservas.
  ///
  /// In es, this message translates to:
  /// **'Cargar más reservas'**
  String get funCargarMasReservas;

  /// No description provided for @funReservaEncontrada.
  ///
  /// In es, this message translates to:
  /// **'Reserva encontrada · {identificador}'**
  String funReservaEncontrada(Object identificador);

  /// No description provided for @funNumero.
  ///
  /// In es, this message translates to:
  /// **'Número'**
  String get funNumero;

  /// No description provided for @funEmitirDescargar.
  ///
  /// In es, this message translates to:
  /// **'Emitir y descargar PDF'**
  String get funEmitirDescargar;

  /// No description provided for @funEmisionExpirada.
  ///
  /// In es, this message translates to:
  /// **'Emisión expirada'**
  String get funEmisionExpirada;

  /// No description provided for @funListaParaEmitir.
  ///
  /// In es, this message translates to:
  /// **'Lista para emitir'**
  String get funListaParaEmitir;

  /// No description provided for @funExpiroEmision.
  ///
  /// In es, this message translates to:
  /// **'Expiró la emisión'**
  String get funExpiroEmision;

  /// No description provided for @funHabilitarTurnoExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un turno suspendido temporalmente. Puedes mantener o modificar su día y franja horaria semanal.'**
  String get funHabilitarTurnoExplicacion;

  /// No description provided for @funSinTurnosSuspendidos.
  ///
  /// In es, this message translates to:
  /// **'No hay turnos suspendidos temporalmente.'**
  String get funSinTurnosSuspendidos;

  /// No description provided for @funTurnoNumero.
  ///
  /// In es, this message translates to:
  /// **'Turno #{id}'**
  String funTurnoNumero(Object id);

  /// No description provided for @funConsultorioMedico.
  ///
  /// In es, this message translates to:
  /// **'Consultorio {consultorioId} · Médico {medicoId}'**
  String funConsultorioMedico(Object consultorioId, Object medicoId);

  /// No description provided for @funDiaSemanal.
  ///
  /// In es, this message translates to:
  /// **'Día semanal'**
  String get funDiaSemanal;

  /// No description provided for @funInicioDato.
  ///
  /// In es, this message translates to:
  /// **'Inicio: {hora}'**
  String funInicioDato(String hora);

  /// No description provided for @funFinDato.
  ///
  /// In es, this message translates to:
  /// **'Fin: {hora}'**
  String funFinDato(String hora);

  /// No description provided for @funHorasEnPunto.
  ///
  /// In es, this message translates to:
  /// **'Las horas deben estar en punto o y media. El sistema verificará que el médico y el consultorio estén disponibles.'**
  String get funHorasEnPunto;

  /// No description provided for @funHabilitando.
  ///
  /// In es, this message translates to:
  /// **'Habilitando…'**
  String get funHabilitando;

  /// No description provided for @funErrorListadoTurnos.
  ///
  /// In es, this message translates to:
  /// **'El servidor devolvió un listado de turnos inválido.'**
  String get funErrorListadoTurnos;

  /// No description provided for @funErrorDatosTurnos.
  ///
  /// In es, this message translates to:
  /// **'El servidor devolvió datos de turnos inválidos.'**
  String get funErrorDatosTurnos;

  /// No description provided for @funHorarioInvalido.
  ///
  /// In es, this message translates to:
  /// **'El horario debe tener horas en punto o y media, y la hora de fin debe ser posterior a la de inicio.'**
  String get funHorarioInvalido;

  /// No description provided for @funTurnoHabilitado.
  ///
  /// In es, this message translates to:
  /// **'El turno #{turnoId} quedó habilitado.'**
  String funTurnoHabilitado(Object turnoId);

  /// No description provided for @funErrorRespuestaTurno.
  ///
  /// In es, this message translates to:
  /// **'El servidor devolvió una respuesta de turno inválida.'**
  String get funErrorRespuestaTurno;

  /// No description provided for @funInicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Inicio de funcionario'**
  String get funInicioTitulo;

  /// No description provided for @funConsultorios.
  ///
  /// In es, this message translates to:
  /// **'Consultorios'**
  String get funConsultorios;

  /// No description provided for @funTurnosSuspendidos.
  ///
  /// In es, this message translates to:
  /// **'Turnos suspendidos'**
  String get funTurnosSuspendidos;

  /// No description provided for @funOrdenesPorEmitir.
  ///
  /// In es, this message translates to:
  /// **'Órdenes por emitir'**
  String get funOrdenesPorEmitir;

  /// No description provided for @funNovedadPublicada.
  ///
  /// In es, this message translates to:
  /// **'La novedad se publicó correctamente.'**
  String get funNovedadPublicada;

  /// No description provided for @funNovedadActualizada.
  ///
  /// In es, this message translates to:
  /// **'La novedad se actualizó correctamente.'**
  String get funNovedadActualizada;

  /// No description provided for @funEliminarNovedad.
  ///
  /// In es, this message translates to:
  /// **'Eliminar novedad'**
  String get funEliminarNovedad;

  /// No description provided for @funConfirmarEliminarNovedad.
  ///
  /// In es, this message translates to:
  /// **'¿Quieres eliminar «{titulo}»? Se borrarán también sus imágenes y videos. Esta acción no se puede deshacer.'**
  String funConfirmarEliminarNovedad(String titulo);

  /// No description provided for @funNovedadEliminada.
  ///
  /// In es, this message translates to:
  /// **'La novedad se eliminó correctamente.'**
  String get funNovedadEliminada;

  /// No description provided for @funEditarNovedad.
  ///
  /// In es, this message translates to:
  /// **'Editar novedad'**
  String get funEditarNovedad;

  /// No description provided for @funPublicando.
  ///
  /// In es, this message translates to:
  /// **'Publicando…'**
  String get funPublicando;

  /// No description provided for @funCrearNovedad.
  ///
  /// In es, this message translates to:
  /// **'Crear novedad'**
  String get funCrearNovedad;

  /// No description provided for @funGestionNovedades.
  ///
  /// In es, this message translates to:
  /// **'Gestión de novedades institucionales'**
  String get funGestionNovedades;

  /// No description provided for @funGestionNovedadesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Publica, edita o elimina anuncios de la cartelera institucional.'**
  String get funGestionNovedadesExplicacion;

  /// No description provided for @funCompletaCampo.
  ///
  /// In es, this message translates to:
  /// **'Completa este campo.'**
  String get funCompletaCampo;

  /// No description provided for @funTextoOArchivo.
  ///
  /// In es, this message translates to:
  /// **'Escribe un texto o adjunta al menos una imagen o video.'**
  String get funTextoOArchivo;

  /// No description provided for @funNoSeLeyoArchivo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer «{name}».'**
  String funNoSeLeyoArchivo(String name);

  /// No description provided for @funErrorSeleccionArchivos.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron seleccionar los archivos: {message}'**
  String funErrorSeleccionArchivos(Object message);

  /// No description provided for @funTitulo.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get funTitulo;

  /// No description provided for @funTexto.
  ///
  /// In es, this message translates to:
  /// **'Texto'**
  String get funTexto;

  /// No description provided for @funVideoPublicado.
  ///
  /// In es, this message translates to:
  /// **'Video publicado'**
  String get funVideoPublicado;

  /// No description provided for @funImagenPublicada.
  ///
  /// In es, this message translates to:
  /// **'Imagen publicada'**
  String get funImagenPublicada;

  /// No description provided for @funQuitarVideo.
  ///
  /// In es, this message translates to:
  /// **'Quitar video'**
  String get funQuitarVideo;

  /// No description provided for @funQuitarImagen.
  ///
  /// In es, this message translates to:
  /// **'Quitar imagen'**
  String get funQuitarImagen;

  /// No description provided for @funAgregarArchivos.
  ///
  /// In es, this message translates to:
  /// **'Agregar imágenes o videos'**
  String get funAgregarArchivos;

  /// No description provided for @funPublicar.
  ///
  /// In es, this message translates to:
  /// **'Publicar'**
  String get funPublicar;

  /// No description provided for @funReglasArchivos.
  ///
  /// In es, this message translates to:
  /// **'Hasta {cantidadMaxima} archivos en total: imágenes JPG, PNG o WEBP (máximo 5 MB cada una) y videos MP4 o WEBM (máximo 50 MB cada uno).'**
  String funReglasArchivos(int cantidadMaxima);

  /// No description provided for @funFormatosArchivos.
  ///
  /// In es, this message translates to:
  /// **'Selecciona imágenes JPG, PNG o WEBP, o videos MP4 o WEBM.'**
  String get funFormatosArchivos;

  /// No description provided for @funVideoMaximo.
  ///
  /// In es, this message translates to:
  /// **'Cada video puede pesar hasta 50 MB.'**
  String get funVideoMaximo;

  /// No description provided for @funImagenMaximo.
  ///
  /// In es, this message translates to:
  /// **'Cada imagen puede pesar hasta 5 MB.'**
  String get funImagenMaximo;

  /// No description provided for @funMaximoArchivos.
  ///
  /// In es, this message translates to:
  /// **'La novedad admite hasta {cantidadMaxima} archivos.'**
  String funMaximoArchivos(int cantidadMaxima);

  /// No description provided for @funMaximoTotal.
  ///
  /// In es, this message translates to:
  /// **'Los archivos nuevos no pueden superar los 100 MB en total. Publica los videos de a uno o en otra edición.'**
  String get funMaximoTotal;

  /// No description provided for @comunConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get comunConfirmar;

  /// No description provided for @funTipoSuspension.
  ///
  /// In es, this message translates to:
  /// **'Tipo de suspensión'**
  String get funTipoSuspension;

  /// No description provided for @funTemporal.
  ///
  /// In es, this message translates to:
  /// **'Temporal'**
  String get funTemporal;

  /// No description provided for @funPermanente.
  ///
  /// In es, this message translates to:
  /// **'Permanente'**
  String get funPermanente;

  /// No description provided for @funRevisarSuspension.
  ///
  /// In es, this message translates to:
  /// **'Revisar suspensión'**
  String get funRevisarSuspension;

  /// No description provided for @funEntraEnVigor.
  ///
  /// In es, this message translates to:
  /// **'Entrará en vigor el {fecha}.'**
  String funEntraEnVigor(String fecha);

  /// No description provided for @funSinReservasPendientes2.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas confirmadas pendientes. La suspensión se aplica de forma inmediata.'**
  String get funSinReservasPendientes2;

  /// No description provided for @funConfirmarSuspension.
  ///
  /// In es, this message translates to:
  /// **'Confirmar suspensión'**
  String get funConfirmarSuspension;

  /// No description provided for @funHabilitar.
  ///
  /// In es, this message translates to:
  /// **'Habilitar'**
  String get funHabilitar;

  /// No description provided for @funSuspenderExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Consulta los turnos semanales y programa una suspensión temporal o permanente.'**
  String get funSuspenderExplicacion;

  /// No description provided for @funTurnosAtencion.
  ///
  /// In es, this message translates to:
  /// **'Turnos de atención'**
  String get funTurnosAtencion;

  /// No description provided for @funBuscarMedicoEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Buscar médico o especialidad'**
  String get funBuscarMedicoEspecialidad;

  /// No description provided for @funEscribeNombre.
  ///
  /// In es, this message translates to:
  /// **'Escribe un nombre o especialidad…'**
  String get funEscribeNombre;

  /// No description provided for @funTodosLosDias.
  ///
  /// In es, this message translates to:
  /// **'Todos los días'**
  String get funTodosLosDias;

  /// No description provided for @funEstadoTurno.
  ///
  /// In es, this message translates to:
  /// **'Estado del turno'**
  String get funEstadoTurno;

  /// No description provided for @funTodosLosEstados.
  ///
  /// In es, this message translates to:
  /// **'Todos los estados'**
  String get funTodosLosEstados;

  /// No description provided for @funSinTurnosBusqueda.
  ///
  /// In es, this message translates to:
  /// **'No hay turnos que coincidan con tu búsqueda.'**
  String get funSinTurnosBusqueda;

  /// No description provided for @funSuspensionConfirmada.
  ///
  /// In es, this message translates to:
  /// **'Suspensión confirmada desde el {fecha}. Las reservas confirmadas se mantienen.'**
  String funSuspensionConfirmada(String fecha);

  /// No description provided for @funTurnoHabilitadoOk.
  ///
  /// In es, this message translates to:
  /// **'Turno habilitado correctamente.'**
  String get funTurnoHabilitadoOk;

  /// No description provided for @funTurnosConsultorioExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Filtra consultorios por nombre o piso y sus turnos por día de la semana.'**
  String get funTurnosConsultorioExplicacion;

  /// No description provided for @funSinConsultorios.
  ///
  /// In es, this message translates to:
  /// **'No hay consultorios disponibles.'**
  String get funSinConsultorios;

  /// No description provided for @funBuscarConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Buscar consultorio'**
  String get funBuscarConsultorio;

  /// No description provided for @funNombreUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Nombre o ubicación'**
  String get funNombreUbicacion;

  /// No description provided for @funPisoEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Piso'**
  String get funPisoEtiqueta;

  /// No description provided for @funTodosLosPisos.
  ///
  /// In es, this message translates to:
  /// **'Todos los pisos'**
  String get funTodosLosPisos;

  /// No description provided for @funSinConsultoriosFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay consultorios que coincidan con los filtros.'**
  String get funSinConsultoriosFiltros;

  /// No description provided for @funSeleccionaUnConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un consultorio'**
  String get funSeleccionaUnConsultorio;

  /// No description provided for @funBuscando.
  ///
  /// In es, this message translates to:
  /// **'Buscando…'**
  String get funBuscando;

  /// No description provided for @funBuscarTurnos.
  ///
  /// In es, this message translates to:
  /// **'Buscar turnos'**
  String get funBuscarTurnos;

  /// No description provided for @funSinTurnosFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay turnos para los filtros seleccionados.'**
  String get funSinTurnosFiltros;

  /// No description provided for @funConsultorioYMedico.
  ///
  /// In es, this message translates to:
  /// **'{nombreConsultorio} · Médico: {nombreMedico}'**
  String funConsultorioYMedico(String nombreConsultorio, String nombreMedico);

  /// No description provided for @funEstadoDato.
  ///
  /// In es, this message translates to:
  /// **'Estado: {estado}'**
  String funEstadoDato(String estado);

  /// No description provided for @funCuposDato.
  ///
  /// In es, this message translates to:
  /// **'Cupos: {cupos}'**
  String funCuposDato(Object cupos);

  /// No description provided for @funConsultorioMinuscula.
  ///
  /// In es, this message translates to:
  /// **'consultorio {numero}'**
  String funConsultorioMinuscula(Object numero);

  /// No description provided for @funConsultorioConUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Consultorio {numero}{ubicacion}'**
  String funConsultorioConUbicacion(Object numero, String ubicacion);

  /// No description provided for @funConsultorioNumeral.
  ///
  /// In es, this message translates to:
  /// **'Consultorio #{id}'**
  String funConsultorioNumeral(Object id);

  /// No description provided for @funSinEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Sin especialidad'**
  String get funSinEspecialidad;

  /// No description provided for @funErrorListadoConsultorios.
  ///
  /// In es, this message translates to:
  /// **'El servidor devolvió un listado de consultorios inválido.'**
  String get funErrorListadoConsultorios;

  /// No description provided for @funErrorDatosConsultorios.
  ///
  /// In es, this message translates to:
  /// **'El servidor devolvió datos de consultorios inválidos.'**
  String get funErrorDatosConsultorios;

  /// No description provided for @admAccionesCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 acción registrada} other{{cantidad} acciones registradas}}'**
  String admAccionesCantidad(int cantidad);

  /// No description provided for @admAccionesCorto.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 acción} other{{cantidad} acciones}}'**
  String admAccionesCorto(int cantidad);

  /// No description provided for @admConsultoriosEncontrados.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 consultorio encontrado} other{{cantidad} consultorios encontrados}}'**
  String admConsultoriosEncontrados(int cantidad);

  /// No description provided for @admEspecialidadesEncontradas.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 especialidad encontrada} other{{cantidad} especialidades encontradas}}'**
  String admEspecialidadesEncontradas(int cantidad);

  /// No description provided for @admUsuariosEncontrados.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 usuario encontrado} other{{cantidad} usuarios encontrados}}'**
  String admUsuariosEncontrados(int cantidad);

  /// No description provided for @admPlantaBaja.
  ///
  /// In es, this message translates to:
  /// **'Planta Baja'**
  String get admPlantaBaja;

  /// No description provided for @admConfirmarCambioPase.
  ///
  /// In es, this message translates to:
  /// **'{activar, select, true{¿Quieres activar el pase previo para {especialidad}? Este cambio solo se aplica a nuevas reservas.} other{¿Quieres desactivar el pase previo para {especialidad}? Este cambio solo se aplica a nuevas reservas.}}'**
  String admConfirmarCambioPase(String especialidad, String activar);

  /// No description provided for @admCambioPaseGuardado.
  ///
  /// In es, this message translates to:
  /// **'{requiere, select, true{{especialidad}: requiere pase previo. Cambio guardado; aplica a nuevas reservas.} other{{especialidad}: no requiere pase previo. Cambio guardado; aplica a nuevas reservas.}}'**
  String admCambioPaseGuardado(String especialidad, String requiere);

  /// No description provided for @admConsultorioRegistrado.
  ///
  /// In es, this message translates to:
  /// **'Consultorio {numero} (piso {piso}) registrado con éxito.'**
  String admConsultorioRegistrado(Object numero, Object piso);

  /// No description provided for @admErrorRegistrarConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un error inesperado al registrar el consultorio: {error}'**
  String admErrorRegistrarConsultorio(Object error);

  /// No description provided for @admAltaIndividual.
  ///
  /// In es, this message translates to:
  /// **'Alta individual'**
  String get admAltaIndividual;

  /// No description provided for @admCargaMasiva.
  ///
  /// In es, this message translates to:
  /// **'Carga masiva'**
  String get admCargaMasiva;

  /// No description provided for @admNumeroConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Número de consultorio'**
  String get admNumeroConsultorio;

  /// No description provided for @admEjemplo101.
  ///
  /// In es, this message translates to:
  /// **'Ej. 101'**
  String get admEjemplo101;

  /// No description provided for @admNumeroObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El número de consultorio es obligatorio'**
  String get admNumeroObligatorio;

  /// No description provided for @admEnteroPositivo.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un número entero positivo'**
  String get admEnteroPositivo;

  /// No description provided for @admEjemplo1.
  ///
  /// In es, this message translates to:
  /// **'Ej. 1'**
  String get admEjemplo1;

  /// No description provided for @admPisoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El piso es obligatorio'**
  String get admPisoObligatorio;

  /// No description provided for @admMayorIgualCero.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un número mayor o igual a 0'**
  String get admMayorIgualCero;

  /// No description provided for @admPlantaBajaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Usa 0 para planta baja.'**
  String get admPlantaBajaAyuda;

  /// No description provided for @admUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Ubicación o referencia'**
  String get admUbicacion;

  /// No description provided for @admUbicacionEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej.: ala norte, sector B…'**
  String get admUbicacionEjemplo;

  /// No description provided for @admGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando...'**
  String get admGuardando;

  /// No description provided for @admConfirmarAlta.
  ///
  /// In es, this message translates to:
  /// **'Confirmar alta'**
  String get admConfirmarAlta;

  /// No description provided for @admImportarCsv.
  ///
  /// In es, this message translates to:
  /// **'Importar CSV'**
  String get admImportarCsv;

  /// No description provided for @admAltaConsultorios.
  ///
  /// In es, this message translates to:
  /// **'Alta de consultorios'**
  String get admAltaConsultorios;

  /// No description provided for @admAltaConsultoriosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Registra nuevos consultorios indicando número y piso.'**
  String get admAltaConsultoriosExplicacion;

  /// No description provided for @admVerListadoConsultorios.
  ///
  /// In es, this message translates to:
  /// **'Ver listado de consultorios'**
  String get admVerListadoConsultorios;

  /// No description provided for @admUltimosConsultorios.
  ///
  /// In es, this message translates to:
  /// **'Últimos consultorios registrados'**
  String get admUltimosConsultorios;

  /// No description provided for @admSinConsultorios.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay consultorios registrados.'**
  String get admSinConsultorios;

  /// No description provided for @admEspecialidadRegistrada.
  ///
  /// In es, this message translates to:
  /// **'Especialidad \"{nombre}\" registrada con éxito.'**
  String admEspecialidadRegistrada(String nombre);

  /// No description provided for @admErrorRegistrarEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un error inesperado al registrar la especialidad: {error}'**
  String admErrorRegistrarEspecialidad(Object error);

  /// No description provided for @admNombreEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la especialidad'**
  String get admNombreEspecialidad;

  /// No description provided for @admEspecialidadEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej. Neurología, Traumatología...'**
  String get admEspecialidadEjemplo;

  /// No description provided for @admNombreEspecialidadObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El nombre de la especialidad es obligatorio'**
  String get admNombreEspecialidadObligatorio;

  /// No description provided for @admDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Descripción'**
  String get admDescripcion;

  /// No description provided for @admDescripcionAyuda.
  ///
  /// In es, this message translates to:
  /// **'Breve detalle sobre el alcance de la especialidad médica…'**
  String get admDescripcionAyuda;

  /// No description provided for @admRequierePasePregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Requiere pase previo?'**
  String get admRequierePasePregunta;

  /// No description provided for @admRequierePaseAyuda.
  ///
  /// In es, this message translates to:
  /// **'Indica si el paciente necesita una orden o derivación previa para solicitar turno.'**
  String get admRequierePaseAyuda;

  /// No description provided for @admAltaEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Alta de especialidades médicas'**
  String get admAltaEspecialidades;

  /// No description provided for @admAltaEspecialidadesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Selecciona el método de registro para incorporar nuevas especialidades'**
  String get admAltaEspecialidadesExplicacion;

  /// No description provided for @admVerListadoEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Ver listado de especialidades'**
  String get admVerListadoEspecialidades;

  /// No description provided for @admUltimasEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Últimas especialidades registradas'**
  String get admUltimasEspecialidades;

  /// No description provided for @admSinEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay especialidades registradas.'**
  String get admSinEspecialidades;

  /// No description provided for @admRequierePasePrevio.
  ///
  /// In es, this message translates to:
  /// **'Requiere pase previo'**
  String get admRequierePasePrevio;

  /// No description provided for @admPacienteIncorporado.
  ///
  /// In es, this message translates to:
  /// **'Paciente \"{nombre} {apellido}\" incorporado al padrón.'**
  String admPacienteIncorporado(String nombre, String apellido);

  /// No description provided for @admPacienteIncorporadoExito.
  ///
  /// In es, this message translates to:
  /// **'Paciente \"{nombre} {apellido}\" incorporado al padrón con éxito.'**
  String admPacienteIncorporadoExito(String nombre, String apellido);

  /// No description provided for @admErrorRegistrarPaciente.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un error inesperado al registrar el paciente: {error}'**
  String admErrorRegistrarPaciente(Object error);

  /// No description provided for @admCamposObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Los campos marcados con * son obligatorios.'**
  String get admCamposObligatorios;

  /// No description provided for @admObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Obligatorio'**
  String get admObligatorio;

  /// No description provided for @admCedulaObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La cédula es obligatoria'**
  String get admCedulaObligatoria;

  /// No description provided for @admCedulaDigitos.
  ///
  /// In es, this message translates to:
  /// **'La cédula debe contener 7 u 8 dígitos'**
  String get admCedulaDigitos;

  /// No description provided for @admCorreoEjemplo.
  ///
  /// In es, this message translates to:
  /// **'nombre@dominio.com'**
  String get admCorreoEjemplo;

  /// No description provided for @admCorreoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El correo es obligatorio'**
  String get admCorreoObligatorio;

  /// No description provided for @admCorreoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un correo válido'**
  String get admCorreoInvalido;

  /// No description provided for @admAltaPacientes.
  ///
  /// In es, this message translates to:
  /// **'Alta de pacientes'**
  String get admAltaPacientes;

  /// No description provided for @admAltaPacientesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Incorpora pacientes al padrón de la institución'**
  String get admAltaPacientesExplicacion;

  /// No description provided for @admUltimosPacientes.
  ///
  /// In es, this message translates to:
  /// **'Últimos pacientes registrados'**
  String get admUltimosPacientes;

  /// No description provided for @admSinPacientes.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay pacientes registrados.'**
  String get admSinPacientes;

  /// No description provided for @admUsuarioRegistrado.
  ///
  /// In es, this message translates to:
  /// **'Usuario \"{nombre} {apellido}\" ({texto}) registrado con éxito.'**
  String admUsuarioRegistrado(String nombre, String apellido, String texto);

  /// No description provided for @admErrorRegistrarUsuario.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un error inesperado al registrar el usuario: {error}'**
  String admErrorRegistrarUsuario(Object error);

  /// No description provided for @admDominioInstitucional.
  ///
  /// In es, this message translates to:
  /// **'Debe pertenecer al dominio institucional (@matute.uk).'**
  String get admDominioInstitucional;

  /// No description provided for @admPerfilUsuario.
  ///
  /// In es, this message translates to:
  /// **'Perfil del usuario'**
  String get admPerfilUsuario;

  /// No description provided for @admPerfilUsuarioAyuda.
  ///
  /// In es, this message translates to:
  /// **'Define el rol y los permisos del nuevo usuario dentro del sistema.'**
  String get admPerfilUsuarioAyuda;

  /// No description provided for @admEspecialidadMedica.
  ///
  /// In es, this message translates to:
  /// **'Especialidad médica'**
  String get admEspecialidadMedica;

  /// No description provided for @admEspecialidadObligatoriaMedico.
  ///
  /// In es, this message translates to:
  /// **'La especialidad es obligatoria para el perfil médico'**
  String get admEspecialidadObligatoriaMedico;

  /// No description provided for @admAltaUsuarios.
  ///
  /// In es, this message translates to:
  /// **'Alta de usuarios'**
  String get admAltaUsuarios;

  /// No description provided for @admAltaUsuariosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Registra médicos, funcionarios y administradores en el sistema'**
  String get admAltaUsuariosExplicacion;

  /// No description provided for @admVerListadoUsuarios.
  ///
  /// In es, this message translates to:
  /// **'Ver listado de usuarios'**
  String get admVerListadoUsuarios;

  /// No description provided for @admUltimosUsuarios.
  ///
  /// In es, this message translates to:
  /// **'Últimos usuarios registrados'**
  String get admUltimosUsuarios;

  /// No description provided for @admSinUsuarios.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay usuarios registrados.'**
  String get admSinUsuarios;

  /// No description provided for @admDesdeElDia.
  ///
  /// In es, this message translates to:
  /// **'Desde el día'**
  String get admDesdeElDia;

  /// No description provided for @admHastaElDia.
  ///
  /// In es, this message translates to:
  /// **'Hasta el día'**
  String get admHastaElDia;

  /// No description provided for @admAuditoriaExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Acciones de los usuarios sobre el sistema: altas, modificaciones y bajas, de la más reciente a la más antigua.'**
  String get admAuditoriaExplicacion;

  /// No description provided for @admUsuario.
  ///
  /// In es, this message translates to:
  /// **'Usuario'**
  String get admUsuario;

  /// No description provided for @admUsuarioAyuda.
  ///
  /// In es, this message translates to:
  /// **'Nombre, apellido o cédula'**
  String get admUsuarioAyuda;

  /// No description provided for @admTodos.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get admTodos;

  /// No description provided for @admSinAcciones.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay acciones registradas.'**
  String get admSinAcciones;

  /// No description provided for @admSinAccionesFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay acciones que coincidan con los filtros.'**
  String get admSinAccionesFiltros;

  /// No description provided for @admCargarMas.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get admCargarMas;

  /// No description provided for @admQuitarFecha.
  ///
  /// In es, this message translates to:
  /// **'Quitar fecha «{etiqueta}»'**
  String admQuitarFecha(String etiqueta);

  /// No description provided for @admCualquierDia.
  ///
  /// In es, this message translates to:
  /// **'Cualquier día'**
  String get admCualquierDia;

  /// No description provided for @admSistema.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get admSistema;

  /// No description provided for @admRequierePaseMedico.
  ///
  /// In es, this message translates to:
  /// **'Requiere pase médico previo'**
  String get admRequierePaseMedico;

  /// No description provided for @admSinEspecialidadesDisponibles.
  ///
  /// In es, this message translates to:
  /// **'No hay especialidades disponibles'**
  String get admSinEspecialidadesDisponibles;

  /// No description provided for @admSeleccionaEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una especialidad'**
  String get admSeleccionaEspecialidad;

  /// No description provided for @admGuardadoPendiente.
  ///
  /// In es, this message translates to:
  /// **'El guardado está pendiente de integración. Los datos de este formulario no se enviarán.'**
  String get admGuardadoPendiente;

  /// No description provided for @admCargaIndividual.
  ///
  /// In es, this message translates to:
  /// **'Carga individual'**
  String get admCargaIndividual;

  /// No description provided for @admSeleccionarCsv.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar archivo CSV'**
  String get admSeleccionarCsv;

  /// No description provided for @admNingunArchivo.
  ///
  /// In es, this message translates to:
  /// **'Ningún archivo seleccionado'**
  String get admNingunArchivo;

  /// No description provided for @admImportacionPendiente.
  ///
  /// In es, this message translates to:
  /// **'Solo se selecciona el archivo. La importación está pendiente de implementación.'**
  String get admImportacionPendiente;

  /// No description provided for @admSeleccionSoloWeb.
  ///
  /// In es, this message translates to:
  /// **'La selección de archivos está disponible en la versión web.'**
  String get admSeleccionSoloWeb;

  /// No description provided for @admErrorLeerCsv.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el archivo CSV seleccionado.'**
  String get admErrorLeerCsv;

  /// No description provided for @admErrorSeleccionarCsv.
  ///
  /// In es, this message translates to:
  /// **'No se pudo seleccionar el archivo CSV: {message}'**
  String admErrorSeleccionarCsv(Object message);

  /// No description provided for @admSeleccionaCsvAntes.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un archivo CSV antes de importar.'**
  String get admSeleccionaCsvAntes;

  /// No description provided for @admCargaMasivaCsv.
  ///
  /// In es, this message translates to:
  /// **'Carga masiva mediante archivo CSV'**
  String get admCargaMasivaCsv;

  /// No description provided for @admColumnasCsv.
  ///
  /// In es, this message translates to:
  /// **'El archivo debe incluir las columnas: {columnasEsperadas}'**
  String admColumnasCsv(String columnasEsperadas);

  /// No description provided for @admReporteCsv.
  ///
  /// In es, this message translates to:
  /// **'Procesadas: {totalFilas} · Altas: {filasDadasDeAlta} · Rechazadas: {filasRechazadas}'**
  String admReporteCsv(
    int totalFilas,
    int filasDadasDeAlta,
    int filasRechazadas,
  );

  /// No description provided for @admFilaRechazada.
  ///
  /// In es, this message translates to:
  /// **'Fila {numeroFila}: {motivo}'**
  String admFilaRechazada(int numeroFila, String motivo);

  /// No description provided for @admTituloPestana.
  ///
  /// In es, this message translates to:
  /// **'Administrador - MediSync'**
  String get admTituloPestana;

  /// No description provided for @admPacientes.
  ///
  /// In es, this message translates to:
  /// **'Pacientes'**
  String get admPacientes;

  /// No description provided for @admUsuarios.
  ///
  /// In es, this message translates to:
  /// **'Usuarios'**
  String get admUsuarios;

  /// No description provided for @admAltas.
  ///
  /// In es, this message translates to:
  /// **'Altas'**
  String get admAltas;

  /// No description provided for @admEstadisticas.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get admEstadisticas;

  /// No description provided for @admAuditoria.
  ///
  /// In es, this message translates to:
  /// **'Auditoría'**
  String get admAuditoria;

  /// No description provided for @admVerListadoCompleto.
  ///
  /// In es, this message translates to:
  /// **'Ver listado completo'**
  String get admVerListadoCompleto;

  /// No description provided for @admCargandoPuntos.
  ///
  /// In es, this message translates to:
  /// **'Cargando…'**
  String get admCargandoPuntos;

  /// No description provided for @admErrorUltimos.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los últimos registros.'**
  String get admErrorUltimos;

  /// No description provided for @admMesInicialInvalido.
  ///
  /// In es, this message translates to:
  /// **'El mes inicial debe ser anterior o igual al mes final.'**
  String get admMesInicialInvalido;

  /// No description provided for @admEstadisticasExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Cantidad de reservas por mes. Las reservas canceladas no se incluyen en el conteo.'**
  String get admEstadisticasExplicacion;

  /// No description provided for @admReservasPeriodo.
  ///
  /// In es, this message translates to:
  /// **'Reservas en el período'**
  String get admReservasPeriodo;

  /// No description provided for @admReservasPorMes.
  ///
  /// In es, this message translates to:
  /// **'Reservas por mes'**
  String get admReservasPorMes;

  /// No description provided for @admSinMeses.
  ///
  /// In es, this message translates to:
  /// **'No hay meses en el período seleccionado.'**
  String get admSinMeses;

  /// No description provided for @admPorcentajes.
  ///
  /// In es, this message translates to:
  /// **'Porcentajes'**
  String get admPorcentajes;

  /// No description provided for @admSinReservasPeriodo.
  ///
  /// In es, this message translates to:
  /// **'No hay reservas en el período.'**
  String get admSinReservasPeriodo;

  /// No description provided for @admCanceladas.
  ///
  /// In es, this message translates to:
  /// **'Canceladas'**
  String get admCanceladas;

  /// No description provided for @admNoCanceladas.
  ///
  /// In es, this message translates to:
  /// **'No canceladas'**
  String get admNoCanceladas;

  /// No description provided for @admCupos.
  ///
  /// In es, this message translates to:
  /// **'Cupos'**
  String get admCupos;

  /// No description provided for @admSinCupos.
  ///
  /// In es, this message translates to:
  /// **'Los turnos no ofrecieron cupos en el período.'**
  String get admSinCupos;

  /// No description provided for @admReservados.
  ///
  /// In es, this message translates to:
  /// **'Reservados'**
  String get admReservados;

  /// No description provided for @admLibres.
  ///
  /// In es, this message translates to:
  /// **'Libres'**
  String get admLibres;

  /// No description provided for @admPlataformas.
  ///
  /// In es, this message translates to:
  /// **'Plataformas usadas por pacientes'**
  String get admPlataformas;

  /// No description provided for @admSinPacientesPlataforma.
  ///
  /// In es, this message translates to:
  /// **'No hay pacientes.'**
  String get admSinPacientesPlataforma;

  /// No description provided for @admSoloWeb.
  ///
  /// In es, this message translates to:
  /// **'Solo web'**
  String get admSoloWeb;

  /// No description provided for @admSoloApp.
  ///
  /// In es, this message translates to:
  /// **'Solo app móvil'**
  String get admSoloApp;

  /// No description provided for @admWebYApp.
  ///
  /// In es, this message translates to:
  /// **'Web y app móvil'**
  String get admWebYApp;

  /// No description provided for @admNoUsan.
  ///
  /// In es, this message translates to:
  /// **'No usan'**
  String get admNoUsan;

  /// No description provided for @admMes.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get admMes;

  /// No description provided for @admAnio.
  ///
  /// In es, this message translates to:
  /// **'Año'**
  String get admAnio;

  /// No description provided for @admTotalDato.
  ///
  /// In es, this message translates to:
  /// **'Total: {total}'**
  String admTotalDato(Object total);

  /// No description provided for @admInicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Inicio de administrador'**
  String get admInicioTitulo;

  /// No description provided for @admPacientesRegistrados.
  ///
  /// In es, this message translates to:
  /// **'Pacientes registrados'**
  String get admPacientesRegistrados;

  /// No description provided for @admConsultoriosActivos.
  ///
  /// In es, this message translates to:
  /// **'Consultorios activos'**
  String get admConsultoriosActivos;

  /// No description provided for @admUsuariosSistema.
  ///
  /// In es, this message translates to:
  /// **'Usuarios del sistema'**
  String get admUsuariosSistema;

  /// No description provided for @admListadoConsultorios.
  ///
  /// In es, this message translates to:
  /// **'Listado de consultorios'**
  String get admListadoConsultorios;

  /// No description provided for @admListadoConsultoriosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Consulta y organiza los consultorios por piso, ID o número.'**
  String get admListadoConsultoriosExplicacion;

  /// No description provided for @admBuscarPorId.
  ///
  /// In es, this message translates to:
  /// **'Buscar por ID'**
  String get admBuscarPorId;

  /// No description provided for @admIdConsultorio.
  ///
  /// In es, this message translates to:
  /// **'ID del consultorio'**
  String get admIdConsultorio;

  /// No description provided for @admBuscarPorNumero.
  ///
  /// In es, this message translates to:
  /// **'Buscar por número'**
  String get admBuscarPorNumero;

  /// No description provided for @admOrdenarPor.
  ///
  /// In es, this message translates to:
  /// **'Ordenar por'**
  String get admOrdenarPor;

  /// No description provided for @admId.
  ///
  /// In es, this message translates to:
  /// **'ID'**
  String get admId;

  /// No description provided for @admOrden.
  ///
  /// In es, this message translates to:
  /// **'Orden'**
  String get admOrden;

  /// No description provided for @admAscendente.
  ///
  /// In es, this message translates to:
  /// **'Ascendente'**
  String get admAscendente;

  /// No description provided for @admDescendente.
  ///
  /// In es, this message translates to:
  /// **'Descendente'**
  String get admDescendente;

  /// No description provided for @admIdPiso.
  ///
  /// In es, this message translates to:
  /// **'ID {id} · Piso {piso}'**
  String admIdPiso(Object id, Object piso);

  /// No description provided for @admConfirmarCambio.
  ///
  /// In es, this message translates to:
  /// **'Confirmar cambio'**
  String get admConfirmarCambio;

  /// No description provided for @admListadoEspecialidades.
  ///
  /// In es, this message translates to:
  /// **'Listado de especialidades médicas'**
  String get admListadoEspecialidades;

  /// No description provided for @admListadoEspecialidadesExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Consulta todas las especialidades y modifica si requieren pase previo.'**
  String get admListadoEspecialidadesExplicacion;

  /// No description provided for @admAltaEspecialidadesCorto.
  ///
  /// In es, this message translates to:
  /// **'Alta de especialidades'**
  String get admAltaEspecialidadesCorto;

  /// No description provided for @admPasePrevio.
  ///
  /// In es, this message translates to:
  /// **'Pase previo'**
  String get admPasePrevio;

  /// No description provided for @admBuscarPorNombre.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre'**
  String get admBuscarPorNombre;

  /// No description provided for @admEscribeEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Escribe el nombre de una especialidad…'**
  String get admEscribeEspecialidad;

  /// No description provided for @admSinEspecialidadesFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay especialidades que coincidan con los filtros.'**
  String get admSinEspecialidadesFiltros;

  /// No description provided for @admNoRequierePasePrevio.
  ///
  /// In es, this message translates to:
  /// **'No requiere pase previo'**
  String get admNoRequierePasePrevio;

  /// No description provided for @admNoEspecificado.
  ///
  /// In es, this message translates to:
  /// **'No especificado'**
  String get admNoEspecificado;

  /// No description provided for @admConfirmarBaja.
  ///
  /// In es, this message translates to:
  /// **'Confirmar baja'**
  String get admConfirmarBaja;

  /// No description provided for @admConfirmarBajaTexto.
  ///
  /// In es, this message translates to:
  /// **'¿Quieres dar de baja a {nombre}? Si tiene historial, la cuenta se desactiva y se conservan sus datos; si no tiene historial, se elimina el registro y sus datos asociados.'**
  String admConfirmarBajaTexto(String nombre);

  /// No description provided for @admDarDeBaja.
  ///
  /// In es, this message translates to:
  /// **'Dar de baja'**
  String get admDarDeBaja;

  /// No description provided for @admUsuarioDadoDeBaja.
  ///
  /// In es, this message translates to:
  /// **'{nombre} fue dado de baja. Se aplicó la regla RN-09 según su historial.'**
  String admUsuarioDadoDeBaja(String nombre);

  /// No description provided for @admListadoUsuarios.
  ///
  /// In es, this message translates to:
  /// **'Listado de usuarios'**
  String get admListadoUsuarios;

  /// No description provided for @admListadoUsuariosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Consulta y organiza usuarios por género, nombre, cédula, correo y tipo.'**
  String get admListadoUsuariosExplicacion;

  /// No description provided for @admNombreOApellido.
  ///
  /// In es, this message translates to:
  /// **'Nombre o apellido'**
  String get admNombreOApellido;

  /// No description provided for @admBuscarPorCedula.
  ///
  /// In es, this message translates to:
  /// **'Buscar por cédula'**
  String get admBuscarPorCedula;

  /// No description provided for @admBuscarPorCorreo.
  ///
  /// In es, this message translates to:
  /// **'Buscar por correo'**
  String get admBuscarPorCorreo;

  /// No description provided for @admTodosLosTipos.
  ///
  /// In es, this message translates to:
  /// **'Todos los tipos'**
  String get admTodosLosTipos;

  /// No description provided for @admCorreo.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get admCorreo;

  /// No description provided for @admTipo.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get admTipo;

  /// No description provided for @admSinUsuariosDisponibles.
  ///
  /// In es, this message translates to:
  /// **'No hay usuarios disponibles.'**
  String get admSinUsuariosDisponibles;

  /// No description provided for @admSinUsuariosFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay usuarios que coincidan con los filtros.'**
  String get admSinUsuariosFiltros;

  /// No description provided for @admIdCi.
  ///
  /// In es, this message translates to:
  /// **'ID {id} · CI {cedula}'**
  String admIdCi(Object id, String cedula);

  /// No description provided for @admNoPuedesDarteDeBaja.
  ///
  /// In es, this message translates to:
  /// **'No puedes dar de baja tu propia cuenta'**
  String get admNoPuedesDarteDeBaja;

  /// No description provided for @admDarDeBajaA.
  ///
  /// In es, this message translates to:
  /// **'Dar de baja a {nombre}'**
  String admDarDeBajaA(String nombre);

  /// No description provided for @admInicioDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Módulos y funciones disponibles para administración.'**
  String get admInicioDescripcion;

  /// No description provided for @admAltaConsultoriosDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Registra un consultorio indicando su número y el piso en el que se encuentra.'**
  String get admAltaConsultoriosDescripcion;

  /// No description provided for @admAltaEspecialidadesDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Incorpora nuevas especialidades de forma individual o masiva.'**
  String get admAltaEspecialidadesDescripcion;

  /// No description provided for @admAltaPacientesDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Incorpora pacientes al padrón para habilitar su registro.'**
  String get admAltaPacientesDescripcion;

  /// No description provided for @admAltaUsuariosDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Crea cuentas para administradores, funcionarios y médicos.'**
  String get admAltaUsuariosDescripcion;

  /// No description provided for @admListadoEspecialidadesDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta las especialidades y modifica el requisito de pase previo.'**
  String get admListadoEspecialidadesDescripcion;

  /// No description provided for @admListadoUsuariosDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta usuarios, combina filtros de género, nombre, cédula y tipo, y ordena los resultados.'**
  String get admListadoUsuariosDescripcion;

  /// No description provided for @admListadoConsultoriosDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta los consultorios por piso, ID y número, y ordena los resultados.'**
  String get admListadoConsultoriosDescripcion;

  /// No description provided for @admEstadisticasDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta las cantidades de reservas por mes para un mes o período.'**
  String get admEstadisticasDescripcion;

  /// No description provided for @admRegistroAuditoria.
  ///
  /// In es, this message translates to:
  /// **'Registro de auditoría'**
  String get admRegistroAuditoria;

  /// No description provided for @admAuditoriaDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Consulta las acciones de los usuarios y filtra por fecha, usuario y tipo de usuario.'**
  String get admAuditoriaDescripcion;

  /// No description provided for @admVerNovedades.
  ///
  /// In es, this message translates to:
  /// **'Ver novedades'**
  String get admVerNovedades;

  /// No description provided for @admTituloConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Consultorio {numero} - {piso}'**
  String admTituloConsultorio(int numero, String piso);

  /// No description provided for @audImagenes.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 imagen} other{{cantidad} imágenes}}'**
  String audImagenes(int cantidad);

  /// No description provided for @audSeRegistro.
  ///
  /// In es, this message translates to:
  /// **'Se registró en el sistema'**
  String get audSeRegistro;

  /// No description provided for @audCreoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Creó su cuenta de acceso'**
  String get audCreoCuenta;

  /// No description provided for @audActivoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Activó su cuenta'**
  String get audActivoCuenta;

  /// No description provided for @audCanceloReserva.
  ///
  /// In es, this message translates to:
  /// **'Canceló una reserva'**
  String get audCanceloReserva;

  /// No description provided for @audEmitioOrden.
  ///
  /// In es, this message translates to:
  /// **'Emitió una orden'**
  String get audEmitioOrden;

  /// No description provided for @audSuspendioTurno.
  ///
  /// In es, this message translates to:
  /// **'Suspendió un turno'**
  String get audSuspendioTurno;

  /// No description provided for @audRehabilitoTurno.
  ///
  /// In es, this message translates to:
  /// **'Rehabilitó un turno'**
  String get audRehabilitoTurno;

  /// No description provided for @audDioDeBajaUsuario.
  ///
  /// In es, this message translates to:
  /// **'Dio de baja un usuario'**
  String get audDioDeBajaUsuario;

  /// No description provided for @audReactivoUsuario.
  ///
  /// In es, this message translates to:
  /// **'Reactivó un usuario'**
  String get audReactivoUsuario;

  /// No description provided for @audConsumioPase.
  ///
  /// In es, this message translates to:
  /// **'Consumió un pase'**
  String get audConsumioPase;

  /// No description provided for @audUsoPase.
  ///
  /// In es, this message translates to:
  /// **'Usó un pase en una reserva'**
  String get audUsoPase;

  /// No description provided for @audLiberoPase.
  ///
  /// In es, this message translates to:
  /// **'Liberó un pase'**
  String get audLiberoPase;

  /// No description provided for @audAgregoImagenes.
  ///
  /// In es, this message translates to:
  /// **'Agregó {imagenes} a un anuncio'**
  String audAgregoImagenes(String imagenes);

  /// No description provided for @audQuitoImagenes.
  ///
  /// In es, this message translates to:
  /// **'Quitó {imagenes} de un anuncio'**
  String audQuitoImagenes(String imagenes);

  /// No description provided for @audCambioImagenes.
  ///
  /// In es, this message translates to:
  /// **'Cambió las imágenes de un anuncio (agregó {agregadas}, quitó {quitadas})'**
  String audCambioImagenes(int agregadas, int quitadas);

  /// No description provided for @audPublicoConImagenes.
  ///
  /// In es, this message translates to:
  /// **'Publicó un anuncio con {imagenes}'**
  String audPublicoConImagenes(String imagenes);

  /// No description provided for @audModificoAnuncioImagenes.
  ///
  /// In es, this message translates to:
  /// **'Modificó un anuncio (agregó {imagenes}, quitó {quitadas})'**
  String audModificoAnuncioImagenes(String imagenes, int quitadas);

  /// No description provided for @audQuitoSuFoto.
  ///
  /// In es, this message translates to:
  /// **'Quitó su foto de perfil'**
  String get audQuitoSuFoto;

  /// No description provided for @audCambioSuFoto.
  ///
  /// In es, this message translates to:
  /// **'Cambió su foto de perfil'**
  String get audCambioSuFoto;

  /// No description provided for @audQuitoFotoOtro.
  ///
  /// In es, this message translates to:
  /// **'Quitó la foto de perfil de otro usuario'**
  String get audQuitoFotoOtro;

  /// No description provided for @audCambioFotoOtro.
  ///
  /// In es, this message translates to:
  /// **'Cambió la foto de perfil de otro usuario'**
  String get audCambioFotoOtro;

  /// No description provided for @audModificoSusDatos.
  ///
  /// In es, this message translates to:
  /// **'Modificó sus datos'**
  String get audModificoSusDatos;

  /// No description provided for @audModificoDatosOtro.
  ///
  /// In es, this message translates to:
  /// **'Modificó datos de otro usuario'**
  String get audModificoDatosOtro;

  /// No description provided for @audCreo.
  ///
  /// In es, this message translates to:
  /// **'Creó'**
  String get audCreo;

  /// No description provided for @audModifico.
  ///
  /// In es, this message translates to:
  /// **'Modificó'**
  String get audModifico;

  /// No description provided for @audElimino.
  ///
  /// In es, this message translates to:
  /// **'Eliminó'**
  String get audElimino;

  /// No description provided for @audRegistroDe.
  ///
  /// In es, this message translates to:
  /// **'{verbo} un registro de {tabla}'**
  String audRegistroDe(String verbo, String tabla);

  /// No description provided for @audSistemaProceso.
  ///
  /// In es, this message translates to:
  /// **'Sistema · {proceso}'**
  String audSistemaProceso(String proceso);

  /// No description provided for @audUsuarioEliminado.
  ///
  /// In es, this message translates to:
  /// **'Usuario #{id} (cuenta eliminada)'**
  String audUsuarioEliminado(Object id);

  /// No description provided for @audTurno.
  ///
  /// In es, this message translates to:
  /// **'Turno'**
  String get audTurno;

  /// No description provided for @audReserva.
  ///
  /// In es, this message translates to:
  /// **'Reserva'**
  String get audReserva;

  /// No description provided for @audConsulta.
  ///
  /// In es, this message translates to:
  /// **'Consulta'**
  String get audConsulta;

  /// No description provided for @audPase.
  ///
  /// In es, this message translates to:
  /// **'Pase'**
  String get audPase;

  /// No description provided for @audFotoPerfil.
  ///
  /// In es, this message translates to:
  /// **'Foto de perfil'**
  String get audFotoPerfil;

  /// No description provided for @comunSi.
  ///
  /// In es, this message translates to:
  /// **'Sí'**
  String get comunSi;

  /// No description provided for @comunNo.
  ///
  /// In es, this message translates to:
  /// **'No'**
  String get comunNo;

  /// No description provided for @audCreoReserva.
  ///
  /// In es, this message translates to:
  /// **'Creó una reserva'**
  String get audCreoReserva;

  /// No description provided for @audModificoReserva.
  ///
  /// In es, this message translates to:
  /// **'Modificó una reserva'**
  String get audModificoReserva;

  /// No description provided for @audEliminoReserva.
  ///
  /// In es, this message translates to:
  /// **'Eliminó una reserva'**
  String get audEliminoReserva;

  /// No description provided for @audRegistroConsulta.
  ///
  /// In es, this message translates to:
  /// **'Registró una consulta'**
  String get audRegistroConsulta;

  /// No description provided for @audModificoConsulta.
  ///
  /// In es, this message translates to:
  /// **'Modificó una consulta'**
  String get audModificoConsulta;

  /// No description provided for @audEliminoConsulta.
  ///
  /// In es, this message translates to:
  /// **'Eliminó una consulta'**
  String get audEliminoConsulta;

  /// No description provided for @audOtorgoPase.
  ///
  /// In es, this message translates to:
  /// **'Otorgó un pase'**
  String get audOtorgoPase;

  /// No description provided for @audModificoPase.
  ///
  /// In es, this message translates to:
  /// **'Modificó un pase'**
  String get audModificoPase;

  /// No description provided for @audEliminoPase.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un pase'**
  String get audEliminoPase;

  /// No description provided for @audAltaUsuario.
  ///
  /// In es, this message translates to:
  /// **'Dio de alta un usuario'**
  String get audAltaUsuario;

  /// No description provided for @audModificoUsuario.
  ///
  /// In es, this message translates to:
  /// **'Modificó datos de un usuario'**
  String get audModificoUsuario;

  /// No description provided for @audEliminoUsuario.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un usuario'**
  String get audEliminoUsuario;

  /// No description provided for @audRegistroPaciente.
  ///
  /// In es, this message translates to:
  /// **'Registró un paciente'**
  String get audRegistroPaciente;

  /// No description provided for @audModificoPaciente.
  ///
  /// In es, this message translates to:
  /// **'Modificó datos de un paciente'**
  String get audModificoPaciente;

  /// No description provided for @audEliminoPaciente.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un paciente'**
  String get audEliminoPaciente;

  /// No description provided for @audRegistroMedico.
  ///
  /// In es, this message translates to:
  /// **'Registró un médico'**
  String get audRegistroMedico;

  /// No description provided for @audModificoMedico.
  ///
  /// In es, this message translates to:
  /// **'Modificó datos de un médico'**
  String get audModificoMedico;

  /// No description provided for @audEliminoMedico.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un médico'**
  String get audEliminoMedico;

  /// No description provided for @audRegistroFuncionario.
  ///
  /// In es, this message translates to:
  /// **'Registró un funcionario'**
  String get audRegistroFuncionario;

  /// No description provided for @audModificoFuncionario.
  ///
  /// In es, this message translates to:
  /// **'Modificó datos de un funcionario'**
  String get audModificoFuncionario;

  /// No description provided for @audEliminoFuncionario.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un funcionario'**
  String get audEliminoFuncionario;

  /// No description provided for @audRegistroAdministrador.
  ///
  /// In es, this message translates to:
  /// **'Registró un administrador'**
  String get audRegistroAdministrador;

  /// No description provided for @audModificoAdministrador.
  ///
  /// In es, this message translates to:
  /// **'Modificó datos de un administrador'**
  String get audModificoAdministrador;

  /// No description provided for @audEliminoAdministrador.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un administrador'**
  String get audEliminoAdministrador;

  /// No description provided for @audCreoEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Creó una especialidad'**
  String get audCreoEspecialidad;

  /// No description provided for @audModificoEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Modificó una especialidad'**
  String get audModificoEspecialidad;

  /// No description provided for @audEliminoEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Eliminó una especialidad'**
  String get audEliminoEspecialidad;

  /// No description provided for @audAsignoEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Asignó una especialidad a un médico'**
  String get audAsignoEspecialidad;

  /// No description provided for @audModificoEspecialidadMedico.
  ///
  /// In es, this message translates to:
  /// **'Modificó la especialidad de un médico'**
  String get audModificoEspecialidadMedico;

  /// No description provided for @audQuitoEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Quitó una especialidad a un médico'**
  String get audQuitoEspecialidad;

  /// No description provided for @audCreoConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Creó un consultorio'**
  String get audCreoConsultorio;

  /// No description provided for @audModificoConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Modificó un consultorio'**
  String get audModificoConsultorio;

  /// No description provided for @audEliminoConsultorio.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un consultorio'**
  String get audEliminoConsultorio;

  /// No description provided for @audCreoTurno.
  ///
  /// In es, this message translates to:
  /// **'Creó un turno'**
  String get audCreoTurno;

  /// No description provided for @audModificoTurno.
  ///
  /// In es, this message translates to:
  /// **'Modificó un turno'**
  String get audModificoTurno;

  /// No description provided for @audEliminoTurno.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un turno'**
  String get audEliminoTurno;

  /// No description provided for @audPublicoAnuncio.
  ///
  /// In es, this message translates to:
  /// **'Publicó un anuncio'**
  String get audPublicoAnuncio;

  /// No description provided for @audModificoAnuncio.
  ///
  /// In es, this message translates to:
  /// **'Modificó un anuncio'**
  String get audModificoAnuncio;

  /// No description provided for @audEliminoAnuncio.
  ///
  /// In es, this message translates to:
  /// **'Eliminó un anuncio'**
  String get audEliminoAnuncio;

  /// No description provided for @audAgregoImagen.
  ///
  /// In es, this message translates to:
  /// **'Agregó una imagen a un anuncio'**
  String get audAgregoImagen;

  /// No description provided for @audModificoImagen.
  ///
  /// In es, this message translates to:
  /// **'Modificó una imagen de un anuncio'**
  String get audModificoImagen;

  /// No description provided for @audQuitoImagen.
  ///
  /// In es, this message translates to:
  /// **'Quitó una imagen de un anuncio'**
  String get audQuitoImagen;

  /// No description provided for @audAgregoAntecedente.
  ///
  /// In es, this message translates to:
  /// **'Agregó una enfermedad o alergia a un paciente'**
  String get audAgregoAntecedente;

  /// No description provided for @audModificoAntecedente.
  ///
  /// In es, this message translates to:
  /// **'Modificó una enfermedad o alergia de un paciente'**
  String get audModificoAntecedente;

  /// No description provided for @audQuitoAntecedente.
  ///
  /// In es, this message translates to:
  /// **'Quitó una enfermedad o alergia de un paciente'**
  String get audQuitoAntecedente;

  /// No description provided for @audEspecialidadMedico.
  ///
  /// In es, this message translates to:
  /// **'Especialidad de médico'**
  String get audEspecialidadMedico;

  /// No description provided for @audAnuncio.
  ///
  /// In es, this message translates to:
  /// **'Anuncio'**
  String get audAnuncio;

  /// No description provided for @audImagenAnuncio.
  ///
  /// In es, this message translates to:
  /// **'Imagen de anuncio'**
  String get audImagenAnuncio;

  /// No description provided for @audEnfermedadAlergia.
  ///
  /// In es, this message translates to:
  /// **'Enfermedad o alergia'**
  String get audEnfermedadAlergia;

  /// No description provided for @canAntelacion48.
  ///
  /// In es, this message translates to:
  /// **'Solo se puede cancelar con al menos 48 horas de antelación a la consulta.'**
  String get canAntelacion48;

  /// No description provided for @canYaCancelada.
  ///
  /// In es, this message translates to:
  /// **'La reserva ya fue cancelada.'**
  String get canYaCancelada;

  /// No description provided for @canOrdenEmitida.
  ///
  /// In es, this message translates to:
  /// **'La orden ya fue emitida y no puede cancelarse.'**
  String get canOrdenEmitida;

  /// No description provided for @canExpiro.
  ///
  /// In es, this message translates to:
  /// **'La reserva expiró por falta de presentación en término y no puede cancelarse.'**
  String get canExpiro;

  /// No description provided for @canYaRealizada.
  ///
  /// In es, this message translates to:
  /// **'La consulta ya se realizó y no se puede cancelar.'**
  String get canYaRealizada;

  /// No description provided for @domConsultaMedica.
  ///
  /// In es, this message translates to:
  /// **'Consulta médica'**
  String get domConsultaMedica;

  /// No description provided for @domNotificacion.
  ///
  /// In es, this message translates to:
  /// **'Notificación'**
  String get domNotificacion;

  /// No description provided for @domPaseVigente.
  ///
  /// In es, this message translates to:
  /// **'Vigente'**
  String get domPaseVigente;

  /// No description provided for @domPaseVencido.
  ///
  /// In es, this message translates to:
  /// **'Vencido'**
  String get domPaseVencido;

  /// No description provided for @domPaseUtilizado.
  ///
  /// In es, this message translates to:
  /// **'Utilizado'**
  String get domPaseUtilizado;

  /// No description provided for @domReservado.
  ///
  /// In es, this message translates to:
  /// **'Reservado'**
  String get domReservado;

  /// No description provided for @domCancelado.
  ///
  /// In es, this message translates to:
  /// **'Cancelado'**
  String get domCancelado;

  /// No description provided for @domEmitido.
  ///
  /// In es, this message translates to:
  /// **'Emitido'**
  String get domEmitido;

  /// No description provided for @domExpirado.
  ///
  /// In es, this message translates to:
  /// **'Expirado'**
  String get domExpirado;

  /// No description provided for @domCancelada.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get domCancelada;

  /// No description provided for @domEmitida.
  ///
  /// In es, this message translates to:
  /// **'Emitida'**
  String get domEmitida;

  /// No description provided for @domExpirada.
  ///
  /// In es, this message translates to:
  /// **'Expirada'**
  String get domExpirada;

  /// No description provided for @domDisponible.
  ///
  /// In es, this message translates to:
  /// **'Disponible'**
  String get domDisponible;

  /// No description provided for @domSuspendidoTemporal.
  ///
  /// In es, this message translates to:
  /// **'Suspendido temporalmente'**
  String get domSuspendidoTemporal;

  /// No description provided for @domSuspendidoPermanente.
  ///
  /// In es, this message translates to:
  /// **'Suspendido permanentemente'**
  String get domSuspendidoPermanente;

  /// No description provided for @domHorarioRango.
  ///
  /// In es, this message translates to:
  /// **'{horaInicioCorta} a {horaFinCorta}'**
  String domHorarioRango(String horaInicioCorta, String horaFinCorta);

  /// No description provided for @domFotoFormatos.
  ///
  /// In es, this message translates to:
  /// **'JPG, PNG o WEBP · hasta 2 MB'**
  String get domFotoFormatos;

  /// No description provided for @domFotoObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil es obligatoria y no puede estar vacía.'**
  String get domFotoObligatoria;

  /// No description provided for @domFotoPeso.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil puede pesar hasta 2 MB.'**
  String get domFotoPeso;

  /// No description provided for @domFotoTipo.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil debe ser una imagen JPG, PNG o WEBP válida.'**
  String get domFotoTipo;

  /// No description provided for @datSesionNoValidada.
  ///
  /// In es, this message translates to:
  /// **'No se pudo validar la sesión.'**
  String get datSesionNoValidada;

  /// No description provided for @datRecursoNoEncontrado.
  ///
  /// In es, this message translates to:
  /// **'No se encontró el recurso solicitado.'**
  String get datRecursoNoEncontrado;

  /// No description provided for @datConflicto.
  ///
  /// In es, this message translates to:
  /// **'La operación entra en conflicto.'**
  String get datConflicto;

  /// No description provided for @datProblemaServidor.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un problema del servidor.'**
  String get datProblemaServidor;

  /// No description provided for @datDatosInvalidos.
  ///
  /// In es, this message translates to:
  /// **'Los datos enviados no son válidos.'**
  String get datDatosInvalidos;

  /// No description provided for @datRegistroSinConfirmar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos confirmar el registro. Contacta a atención al usuario antes de volver a intentarlo.'**
  String get datRegistroSinConfirmar;

  /// No description provided for @datRegistroCompletado.
  ///
  /// In es, this message translates to:
  /// **'Registro completado para {nombre} {apellido} ({correo}).'**
  String datRegistroCompletado(String nombre, String apellido, String correo);

  /// No description provided for @datCuentaCreadaSinSesion.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta se creó, pero no se pudo iniciar sesión. Inicia sesión con tu correo y contraseña.'**
  String get datCuentaCreadaSinSesion;

  /// No description provided for @datTuCorreo.
  ///
  /// In es, this message translates to:
  /// **'tu correo'**
  String get datTuCorreo;

  /// No description provided for @errErrorInterno.
  ///
  /// In es, this message translates to:
  /// **'Error interno del servidor.'**
  String get errErrorInterno;

  /// No description provided for @errSolicitudCamposInvalidos.
  ///
  /// In es, this message translates to:
  /// **'La solicitud contiene campos inválidos.'**
  String get errSolicitudCamposInvalidos;

  /// No description provided for @errCampoInvalido.
  ///
  /// In es, this message translates to:
  /// **'El campo \'{campo}\': {detalle}'**
  String errCampoInvalido(String campo, String detalle);

  /// No description provided for @errJsonInvalido.
  ///
  /// In es, this message translates to:
  /// **'El cuerpo de la solicitud no es un JSON válido.'**
  String get errJsonInvalido;

  /// No description provided for @errParametroInvalido.
  ///
  /// In es, this message translates to:
  /// **'El valor del parámetro \'{parametro}\' no es válido.'**
  String errParametroInvalido(String parametro);

  /// No description provided for @errParametroFaltante.
  ///
  /// In es, this message translates to:
  /// **'Falta el parámetro obligatorio \'{parametro}\'.'**
  String errParametroFaltante(String parametro);

  /// No description provided for @errMetodoNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'El método {metodo} no está permitido para esta ruta.'**
  String errMetodoNoPermitido(String metodo);

  /// No description provided for @errArchivoDemasiadoGrande.
  ///
  /// In es, this message translates to:
  /// **'Cada archivo puede pesar hasta 50 MB y el envío completo hasta 100 MB.'**
  String get errArchivoDemasiadoGrande;

  /// No description provided for @errTokenVencido.
  ///
  /// In es, this message translates to:
  /// **'El token de sesión está vencido.'**
  String get errTokenVencido;

  /// No description provided for @errTokenInvalido.
  ///
  /// In es, this message translates to:
  /// **'El token de sesión no es válido.'**
  String get errTokenInvalido;

  /// No description provided for @errTokenRequerido.
  ///
  /// In es, this message translates to:
  /// **'Se requiere un token Bearer válido.'**
  String get errTokenRequerido;

  /// No description provided for @errRolNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'El rol del token no permite esta operación.'**
  String get errRolNoPermitido;

  /// No description provided for @errFallaAutenticacion.
  ///
  /// In es, this message translates to:
  /// **'La validación de tokens de Supabase no está configurada (SUPABASE_URL).'**
  String get errFallaAutenticacion;

  /// No description provided for @errFallaAlmacenamiento.
  ///
  /// In es, this message translates to:
  /// **'No fue posible guardar el archivo (HTTP {status}).'**
  String errFallaAlmacenamiento(String status);

  /// No description provided for @errFallaCorreo.
  ///
  /// In es, this message translates to:
  /// **'Resend rechazó el correo (HTTP {status}): {respuesta}'**
  String errFallaCorreo(String status, String respuesta);

  /// No description provided for @errFallaPush.
  ///
  /// In es, this message translates to:
  /// **'El token FCM del dispositivo ya no sirve (código {codigo}): {causa}'**
  String errFallaPush(String codigo, String causa);

  /// No description provided for @errCanalInvalido.
  ///
  /// In es, this message translates to:
  /// **'El canal debe ser WEB o MOVIL.'**
  String get errCanalInvalido;

  /// No description provided for @errPaginaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La página debe ser no negativa y el tamaño debe estar entre 1 y {maximo}.'**
  String errPaginaInvalida(String maximo);

  /// No description provided for @errOrdenInvalido.
  ///
  /// In es, this message translates to:
  /// **'El orden debe ser ASC o DESC.'**
  String get errOrdenInvalido;

  /// No description provided for @errTurnoNoCoincide.
  ///
  /// In es, this message translates to:
  /// **'El turno del cuerpo debe coincidir con el turno de la ruta.'**
  String get errTurnoNoCoincide;

  /// No description provided for @errCampoOrdenNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'El campo de ordenamiento no está permitido.'**
  String get errCampoOrdenNoPermitido;

  /// No description provided for @errCsvSoloAdministrador.
  ///
  /// In es, this message translates to:
  /// **'Solo un administrador puede importar archivos CSV.'**
  String get errCsvSoloAdministrador;

  /// No description provided for @errCuentaNoActivada.
  ///
  /// In es, this message translates to:
  /// **'La cuenta todavía no fue activada. Actívala desde el enlace enviado a tu correo.'**
  String get errCuentaNoActivada;

  /// No description provided for @errCredencialesInvalidas.
  ///
  /// In es, this message translates to:
  /// **'El correo o la contraseña son incorrectos.'**
  String get errCredencialesInvalidas;

  /// No description provided for @errCorreoYaRegistrado.
  ///
  /// In es, this message translates to:
  /// **'El correo ya está asociado a una cuenta.'**
  String get errCorreoYaRegistrado;

  /// No description provided for @errCuentaYaActivada.
  ///
  /// In es, this message translates to:
  /// **'La cuenta ya fue activada: no necesitas un enlace de activación nuevo.'**
  String get errCuentaYaActivada;

  /// No description provided for @errClaveIgualActual.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña debe ser distinta de la actual.'**
  String get errClaveIgualActual;

  /// No description provided for @errClaveInsegura.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña no cumple los requisitos mínimos de seguridad.'**
  String get errClaveInsegura;

  /// No description provided for @errReautenticacionRequerida.
  ///
  /// In es, this message translates to:
  /// **'Por seguridad, cierra sesión y vuelve a ingresar antes de cambiar la contraseña.'**
  String get errReautenticacionRequerida;

  /// No description provided for @errSesionInvalida.
  ///
  /// In es, this message translates to:
  /// **'La sesión ya no es válida. Vuelve a iniciar sesión.'**
  String get errSesionInvalida;

  /// No description provided for @errCredencialesObligatorias.
  ///
  /// In es, this message translates to:
  /// **'El correo y la contraseña son obligatorios.'**
  String get errCredencialesObligatorias;

  /// No description provided for @errCuentaDadaDeBaja.
  ///
  /// In es, this message translates to:
  /// **'La cuenta fue dada de baja. Comunícate con la institución.'**
  String get errCuentaDadaDeBaja;

  /// No description provided for @errCanalNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'La aplicación móvil es exclusiva para pacientes. Ingresa desde la web.'**
  String get errCanalNoPermitido;

  /// No description provided for @errSinSesionParaCerrar.
  ///
  /// In es, this message translates to:
  /// **'No hay una sesión para cerrar.'**
  String get errSinSesionParaCerrar;

  /// No description provided for @errClavesObligatorias.
  ///
  /// In es, this message translates to:
  /// **'La contraseña actual y la nueva son obligatorias.'**
  String get errClavesObligatorias;

  /// No description provided for @errClaveActualIncorrecta.
  ///
  /// In es, this message translates to:
  /// **'La contraseña actual es incorrecta.'**
  String get errClaveActualIncorrecta;

  /// No description provided for @errCorreoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un correo electrónico válido.'**
  String get errCorreoInvalido;

  /// No description provided for @errEnlaceRecuperacionInvalido.
  ///
  /// In es, this message translates to:
  /// **'El enlace de recuperación es inválido.'**
  String get errEnlaceRecuperacionInvalido;

  /// No description provided for @errClaveNuevaObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña es obligatoria.'**
  String get errClaveNuevaObligatoria;

  /// No description provided for @errClaveNuevaCorta.
  ///
  /// In es, this message translates to:
  /// **'La nueva contraseña debe tener al menos {minimo} caracteres.'**
  String errClaveNuevaCorta(String minimo);

  /// No description provided for @errEnlaceActivacionInvalido.
  ///
  /// In es, this message translates to:
  /// **'El enlace de activación es inválido.'**
  String get errEnlaceActivacionInvalido;

  /// No description provided for @errEnlaceSinCuenta.
  ///
  /// In es, this message translates to:
  /// **'El enlace no corresponde a una cuenta del sistema.'**
  String get errEnlaceSinCuenta;

  /// No description provided for @errSesionCerrada.
  ///
  /// In es, this message translates to:
  /// **'La sesión fue cerrada o ya no es válida.'**
  String get errSesionCerrada;

  /// No description provided for @errSesionCuentaInactiva.
  ///
  /// In es, this message translates to:
  /// **'La sesión no corresponde a una cuenta activa.'**
  String get errSesionCuentaInactiva;

  /// No description provided for @errSesionSinDosPasos.
  ///
  /// In es, this message translates to:
  /// **'La sesión no completó la verificación en dos pasos.'**
  String get errSesionSinDosPasos;

  /// No description provided for @errSesionSinUsuario.
  ///
  /// In es, this message translates to:
  /// **'La sesión no identifica un usuario válido.'**
  String get errSesionSinUsuario;

  /// No description provided for @errSesionPerfilNoAutorizado.
  ///
  /// In es, this message translates to:
  /// **'La sesión no tiene un perfil autorizado para esta operación.'**
  String get errSesionPerfilNoAutorizado;

  /// No description provided for @errSesionUsuarioInactivo.
  ///
  /// In es, this message translates to:
  /// **'La sesión no corresponde a un usuario activo.'**
  String get errSesionUsuarioInactivo;

  /// No description provided for @errUsuarioSesionInexistente.
  ///
  /// In es, this message translates to:
  /// **'El usuario de la sesión no existe.'**
  String get errUsuarioSesionInexistente;

  /// No description provided for @errAuditoriaTablaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La tabla debe ser un nombre en minúsculas, como usuario o reserva_orden.'**
  String get errAuditoriaTablaInvalida;

  /// No description provided for @errAuditoriaFilaSinTabla.
  ///
  /// In es, this message translates to:
  /// **'Para filtrar por fila hay que indicar la tabla.'**
  String get errAuditoriaFilaSinTabla;

  /// No description provided for @errAuditoriaUsuarioInvalido.
  ///
  /// In es, this message translates to:
  /// **'El usuario debe ser un id positivo.'**
  String get errAuditoriaUsuarioInvalido;

  /// No description provided for @errAuditoriaFilaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La fila debe ser un id positivo.'**
  String get errAuditoriaFilaInvalida;

  /// No description provided for @errAccesosPacienteInvalido.
  ///
  /// In es, this message translates to:
  /// **'El paciente debe ser un id positivo.'**
  String get errAccesosPacienteInvalido;

  /// No description provided for @errFechasInvertidas.
  ///
  /// In es, this message translates to:
  /// **'La fecha desde no puede ser posterior a la fecha hasta.'**
  String get errFechasInvertidas;

  /// No description provided for @errAuditoriaBusquedaLarga.
  ///
  /// In es, this message translates to:
  /// **'La búsqueda de usuario admite hasta {maximo} caracteres.'**
  String errAuditoriaBusquedaLarga(String maximo);

  /// No description provided for @errAnuncioDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Los datos del anuncio son obligatorios.'**
  String get errAnuncioDatosObligatorios;

  /// No description provided for @errAnuncioInexistente.
  ///
  /// In es, this message translates to:
  /// **'No existe el anuncio {id}.'**
  String errAnuncioInexistente(String id);

  /// No description provided for @errAnuncioArchivoAjeno.
  ///
  /// In es, this message translates to:
  /// **'Alguno de los archivos a eliminar no pertenece al anuncio.'**
  String get errAnuncioArchivoAjeno;

  /// No description provided for @errAnuncioSoloFuncionario.
  ///
  /// In es, this message translates to:
  /// **'Solo un funcionario puede publicar, editar o eliminar anuncios.'**
  String get errAnuncioSoloFuncionario;

  /// No description provided for @errAnuncioTituloObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El título del anuncio es obligatorio.'**
  String get errAnuncioTituloObligatorio;

  /// No description provided for @errAnuncioTituloLargo.
  ///
  /// In es, this message translates to:
  /// **'El título no puede superar los {maximo} caracteres.'**
  String errAnuncioTituloLargo(String maximo);

  /// No description provided for @errAnuncioVacio.
  ///
  /// In es, this message translates to:
  /// **'El anuncio debe tener texto o al menos una imagen o video.'**
  String get errAnuncioVacio;

  /// No description provided for @errAnuncioDemasiadosArchivos.
  ///
  /// In es, this message translates to:
  /// **'El anuncio admite hasta {maximo} archivos entre imágenes y videos.'**
  String errAnuncioDemasiadosArchivos(String maximo);

  /// No description provided for @errAnuncioArchivoIlegible.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer uno de los archivos.'**
  String get errAnuncioArchivoIlegible;

  /// No description provided for @errAnuncioImagenPesada.
  ///
  /// In es, this message translates to:
  /// **'Cada imagen puede pesar hasta 5 MB.'**
  String get errAnuncioImagenPesada;

  /// No description provided for @errAnuncioVideoPesado.
  ///
  /// In es, this message translates to:
  /// **'Cada video puede pesar hasta 50 MB.'**
  String get errAnuncioVideoPesado;

  /// No description provided for @errAnuncioFormatoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Las imágenes deben ser JPG, PNG o WEBP, y los videos MP4 o WEBM.'**
  String get errAnuncioFormatoInvalido;

  /// No description provided for @errEspecialidadDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'El request de alta de especialidad no puede ser nulo'**
  String get errEspecialidadDatosObligatorios;

  /// No description provided for @errEspecialidadNombreObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El nombre de la especialidad es obligatorio'**
  String get errEspecialidadNombreObligatorio;

  /// No description provided for @errEspecialidadNombreLargo.
  ///
  /// In es, this message translates to:
  /// **'El nombre de la especialidad no puede superar los 100 caracteres'**
  String get errEspecialidadNombreLargo;

  /// No description provided for @errEspecialidadDuplicada.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una especialidad con el nombre: {nombre}'**
  String errEspecialidadDuplicada(String nombre);

  /// No description provided for @errEspecialidadPaseObligatorio.
  ///
  /// In es, this message translates to:
  /// **'La especialidad y el nuevo valor de pase previo son obligatorios.'**
  String get errEspecialidadPaseObligatorio;

  /// No description provided for @errEspecialidadInexistente.
  ///
  /// In es, this message translates to:
  /// **'La especialidad solicitada no existe.'**
  String get errEspecialidadInexistente;

  /// No description provided for @errEspecialidadPaseSoloAdmin.
  ///
  /// In es, this message translates to:
  /// **'Solo un administrador puede configurar el pase previo de una especialidad.'**
  String get errEspecialidadPaseSoloAdmin;

  /// No description provided for @errPacienteDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'El request de alta de paciente no puede ser nulo'**
  String get errPacienteDatosObligatorios;

  /// No description provided for @errPacienteDuplicado.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un paciente con la cédula: {cedula}'**
  String errPacienteDuplicado(String cedula);

  /// No description provided for @errCorreoDeOtroUsuario.
  ///
  /// In es, this message translates to:
  /// **'El correo ya está asociado a otro usuario'**
  String get errCorreoDeOtroUsuario;

  /// No description provided for @errPacienteOCorreoDuplicado.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un paciente con esa cédula o un usuario con ese correo'**
  String get errPacienteOCorreoDuplicado;

  /// No description provided for @errConsultorioDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'El request de alta de consultorio no puede ser nulo'**
  String get errConsultorioDatosObligatorios;

  /// No description provided for @errConsultorioNumeroInvalido.
  ///
  /// In es, this message translates to:
  /// **'El número de consultorio debe ser un entero positivo'**
  String get errConsultorioNumeroInvalido;

  /// No description provided for @errConsultorioPisoNegativo.
  ///
  /// In es, this message translates to:
  /// **'El piso del consultorio no puede ser negativo'**
  String get errConsultorioPisoNegativo;

  /// No description provided for @errConsultorioUbicacionLarga.
  ///
  /// In es, this message translates to:
  /// **'La ubicación no puede superar los 100 caracteres'**
  String get errConsultorioUbicacionLarga;

  /// No description provided for @errConsultorioDuplicado.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un consultorio con el número {numero} en el piso {piso}'**
  String errConsultorioDuplicado(String numero, String piso);

  /// No description provided for @errContactoNombreLargo.
  ///
  /// In es, this message translates to:
  /// **'El nombre puede tener hasta {maximo} caracteres.'**
  String errContactoNombreLargo(String maximo);

  /// No description provided for @errContactoMensajeLargo.
  ///
  /// In es, this message translates to:
  /// **'El mensaje puede tener hasta {maximo} caracteres.'**
  String errContactoMensajeLargo(String maximo);

  /// No description provided for @errDemasiadosMensajes.
  ///
  /// In es, this message translates to:
  /// **'Se enviaron demasiados mensajes. Inténtalo de nuevo más tarde.'**
  String get errDemasiadosMensajes;

  /// No description provided for @errCsvObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El archivo CSV es obligatorio y no puede estar vacío.'**
  String get errCsvObligatorio;

  /// No description provided for @errCsvExtension.
  ///
  /// In es, this message translates to:
  /// **'El archivo seleccionado debe tener extensión .csv.'**
  String get errCsvExtension;

  /// No description provided for @errCsvSinEncabezado.
  ///
  /// In es, this message translates to:
  /// **'El archivo CSV no contiene encabezado.'**
  String get errCsvSinEncabezado;

  /// No description provided for @errCsvCodificacion.
  ///
  /// In es, this message translates to:
  /// **'El archivo CSV debe estar codificado en UTF-8.'**
  String get errCsvCodificacion;

  /// No description provided for @errCsvIlegible.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el archivo CSV.'**
  String get errCsvIlegible;

  /// No description provided for @errCsvEncabezadoInvalido.
  ///
  /// In es, this message translates to:
  /// **'El encabezado no coincide con el formato esperado: {columnas}.'**
  String errCsvEncabezadoInvalido(String columnas);

  /// No description provided for @errCsvComillas.
  ///
  /// In es, this message translates to:
  /// **'El CSV contiene caracteres después de un campo entre comillas.'**
  String get errCsvComillas;

  /// No description provided for @errDosPasosYaActiva.
  ///
  /// In es, this message translates to:
  /// **'La verificación en dos pasos ya está activa.'**
  String get errDosPasosYaActiva;

  /// No description provided for @errDosPasosNoActiva.
  ///
  /// In es, this message translates to:
  /// **'La verificación en dos pasos no está activa.'**
  String get errDosPasosNoActiva;

  /// No description provided for @errDemasiadosCodigos.
  ///
  /// In es, this message translates to:
  /// **'Se enviaron demasiados códigos en la última hora. Espera un rato e inténtalo de nuevo.'**
  String get errDemasiadosCodigos;

  /// No description provided for @errCodigoDosPasosFaltante.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el código de 6 dígitos que te enviamos por correo.'**
  String get errCodigoDosPasosFaltante;

  /// No description provided for @errCodigoDosPasosVencido.
  ///
  /// In es, this message translates to:
  /// **'El código venció o ya no es válido. Pide uno nuevo.'**
  String get errCodigoDosPasosVencido;

  /// No description provided for @errClaveFaltante.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu contraseña.'**
  String get errClaveFaltante;

  /// No description provided for @errClaveIncorrecta.
  ///
  /// In es, this message translates to:
  /// **'La contraseña es incorrecta.'**
  String get errClaveIncorrecta;

  /// No description provided for @errAnioFueraDeRango.
  ///
  /// In es, this message translates to:
  /// **'El año debe estar entre {minimo} y {maximo}.'**
  String errAnioFueraDeRango(String minimo, String maximo);

  /// No description provided for @errFechasObligatorias.
  ///
  /// In es, this message translates to:
  /// **'Las fechas desde y hasta son obligatorias.'**
  String get errFechasObligatorias;

  /// No description provided for @errPeriodoFueraDeRango.
  ///
  /// In es, this message translates to:
  /// **'El período debe estar entre los años {minimo} y {maximo}.'**
  String errPeriodoFueraDeRango(String minimo, String maximo);

  /// No description provided for @errCedulaNoValidada.
  ///
  /// In es, this message translates to:
  /// **'No se pudo validar la cédula de identidad del paciente.'**
  String get errCedulaNoValidada;

  /// No description provided for @errReservaInexistente.
  ///
  /// In es, this message translates to:
  /// **'La reserva indicada no existe.'**
  String get errReservaInexistente;

  /// No description provided for @errReservaDeOtroMedico.
  ///
  /// In es, this message translates to:
  /// **'La reserva no corresponde a un turno del médico autenticado.'**
  String get errReservaDeOtroMedico;

  /// No description provided for @errReservaDeOtroPaciente.
  ///
  /// In es, this message translates to:
  /// **'La reserva no corresponde al paciente indicado.'**
  String get errReservaDeOtroPaciente;

  /// No description provided for @errConsultaSinOrden.
  ///
  /// In es, this message translates to:
  /// **'Solo se registra la consulta de una reserva con la orden emitida en ventanilla.'**
  String get errConsultaSinOrden;

  /// No description provided for @errConsultaNoRealizada.
  ///
  /// In es, this message translates to:
  /// **'La consulta de esa reserva todavía no se realizó.'**
  String get errConsultaNoRealizada;

  /// No description provided for @errConsultaOtroDia.
  ///
  /// In es, this message translates to:
  /// **'La consulta solo se puede registrar el mismo día de la reserva.'**
  String get errConsultaOtroDia;

  /// No description provided for @errConsultaYaRegistrada.
  ///
  /// In es, this message translates to:
  /// **'La reserva ya tiene una consulta registrada.'**
  String get errConsultaYaRegistrada;

  /// No description provided for @errPasesVacios.
  ///
  /// In es, this message translates to:
  /// **'Agrega al menos un pase.'**
  String get errPasesVacios;

  /// No description provided for @errPacienteConsultaInactivo.
  ///
  /// In es, this message translates to:
  /// **'El paciente de la consulta no está activo.'**
  String get errPacienteConsultaInactivo;

  /// No description provided for @errConsultaIdObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El identificador de la consulta es obligatorio.'**
  String get errConsultaIdObligatorio;

  /// No description provided for @errConsultaInexistente.
  ///
  /// In es, this message translates to:
  /// **'La consulta no existe.'**
  String get errConsultaInexistente;

  /// No description provided for @errSoloMedico.
  ///
  /// In es, this message translates to:
  /// **'Solo un médico autenticado puede realizar esta operación.'**
  String get errSoloMedico;

  /// No description provided for @errSesionSinMedico.
  ///
  /// In es, this message translates to:
  /// **'La sesión no identifica un médico válido.'**
  String get errSesionSinMedico;

  /// No description provided for @errSesionMedicoInactivo.
  ///
  /// In es, this message translates to:
  /// **'La sesión no corresponde a un médico activo.'**
  String get errSesionMedicoInactivo;

  /// No description provided for @errConsultaDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'La cédula, la reserva, el motivo, el diagnóstico, el tratamiento y las instrucciones de seguimiento son obligatorios.'**
  String get errConsultaDatosObligatorios;

  /// No description provided for @errConsultaCampoLargo.
  ///
  /// In es, this message translates to:
  /// **'Cada campo de la consulta admite como máximo {maximo} caracteres.'**
  String errConsultaCampoLargo(String maximo);

  /// No description provided for @errAntecedentesDemasiados.
  ///
  /// In es, this message translates to:
  /// **'Demasiados cambios en las enfermedades o alergias del paciente.'**
  String get errAntecedentesDemasiados;

  /// No description provided for @errAntecedenteVacio.
  ///
  /// In es, this message translates to:
  /// **'El nombre de una enfermedad o alergia no puede estar vacío.'**
  String get errAntecedenteVacio;

  /// No description provided for @errAntecedenteLargo.
  ///
  /// In es, this message translates to:
  /// **'El nombre de una enfermedad o alergia admite como máximo {maximo} caracteres.'**
  String errAntecedenteLargo(String maximo);

  /// No description provided for @errPacienteIdObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El identificador del paciente es obligatorio.'**
  String get errPacienteIdObligatorio;

  /// No description provided for @errHistoriaDeOtroMedico.
  ///
  /// In es, this message translates to:
  /// **'Solo puedes consultar la historia clínica de tus pacientes.'**
  String get errHistoriaDeOtroMedico;

  /// No description provided for @errNotificacionInexistente.
  ///
  /// In es, this message translates to:
  /// **'La notificación no existe.'**
  String get errNotificacionInexistente;

  /// No description provided for @errPacienteANotificarInexistente.
  ///
  /// In es, this message translates to:
  /// **'El paciente a notificar no existe.'**
  String get errPacienteANotificarInexistente;

  /// No description provided for @errPaseFueraDePlazo.
  ///
  /// In es, this message translates to:
  /// **'Solo se pueden otorgar pases hasta {dias} días después de la consulta.'**
  String errPaseFueraDePlazo(String dias);

  /// No description provided for @errPaseSinEspecialidad.
  ///
  /// In es, this message translates to:
  /// **'Indica la especialidad de cada pase.'**
  String get errPaseSinEspecialidad;

  /// No description provided for @errPaseNoRequerido.
  ///
  /// In es, this message translates to:
  /// **'La especialidad {especialidad} no requiere pase.'**
  String errPaseNoRequerido(String especialidad);

  /// No description provided for @errPaseDuplicado.
  ///
  /// In es, this message translates to:
  /// **'Hay más de un pase para la especialidad {especialidad}.'**
  String errPaseDuplicado(String especialidad);

  /// No description provided for @errPaseVigenciaObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La vigencia del pase es obligatoria.'**
  String get errPaseVigenciaObligatoria;

  /// No description provided for @errPaseVigenciaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La vigencia del pase debe ser de {minimo} a {maximo} meses.'**
  String errPaseVigenciaInvalida(String minimo, String maximo);

  /// No description provided for @errPaseSinConsulta.
  ///
  /// In es, this message translates to:
  /// **'Para otorgar un pase, el paciente debe tener una consulta registrada contigo.'**
  String get errPaseSinConsulta;

  /// No description provided for @errPaseSoloMedico.
  ///
  /// In es, this message translates to:
  /// **'Solo un médico autenticado puede otorgar pases.'**
  String get errPaseSoloMedico;

  /// No description provided for @errPaseCedulaEspecialidadObligatorias.
  ///
  /// In es, this message translates to:
  /// **'La cédula del paciente y la especialidad son obligatorias.'**
  String get errPaseCedulaEspecialidadObligatorias;

  /// No description provided for @errSoloPaciente.
  ///
  /// In es, this message translates to:
  /// **'Solo un paciente autenticado puede {accion}.'**
  String errSoloPaciente(String accion);

  /// No description provided for @errSesionSinPaciente.
  ///
  /// In es, this message translates to:
  /// **'La sesión no identifica un paciente válido.'**
  String get errSesionSinPaciente;

  /// No description provided for @errSoloPacienteActivo.
  ///
  /// In es, this message translates to:
  /// **'Solo un paciente con cuenta activa puede {accion}.'**
  String errSoloPacienteActivo(String accion);

  /// No description provided for @errReservaDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'El turno, la fecha y la hora son obligatorios.'**
  String get errReservaDatosObligatorios;

  /// No description provided for @errTurnoInexistente.
  ///
  /// In es, this message translates to:
  /// **'El turno solicitado no existe.'**
  String get errTurnoInexistente;

  /// No description provided for @errTurnoIncompleto.
  ///
  /// In es, this message translates to:
  /// **'El turno no tiene médico y especialidad configurados.'**
  String get errTurnoIncompleto;

  /// No description provided for @errEspecialidadTurnoInexistente.
  ///
  /// In es, this message translates to:
  /// **'La especialidad del turno ya no existe.'**
  String get errEspecialidadTurnoInexistente;

  /// No description provided for @errReservaDuplicada.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes una reserva para ese turno en esa fecha.'**
  String get errReservaDuplicada;

  /// No description provided for @errTurnoSinCupos.
  ///
  /// In es, this message translates to:
  /// **'El turno no tiene cupos disponibles para esa fecha.'**
  String get errTurnoSinCupos;

  /// No description provided for @errHoraFueraDeGrilla.
  ///
  /// In es, this message translates to:
  /// **'La hora indicada no corresponde a la grilla del turno.'**
  String get errHoraFueraDeGrilla;

  /// No description provided for @errHoraNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'La hora seleccionada ya no está disponible para esa fecha.'**
  String get errHoraNoDisponible;

  /// No description provided for @errPaseRequerido.
  ///
  /// In es, this message translates to:
  /// **'La especialidad requiere un pase habilitado y vigente.'**
  String get errPaseRequerido;

  /// No description provided for @errTurnoHoyCerrado.
  ///
  /// In es, this message translates to:
  /// **'El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla.'**
  String get errTurnoHoyCerrado;

  /// No description provided for @errTurnoNoDisponibleFecha.
  ///
  /// In es, this message translates to:
  /// **'El turno no está disponible para la fecha indicada.'**
  String get errTurnoNoDisponibleFecha;

  /// No description provided for @errReservaIdObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El identificador de la reserva es obligatorio.'**
  String get errReservaIdObligatorio;

  /// No description provided for @errReservaExpiradaNoCancelable.
  ///
  /// In es, this message translates to:
  /// **'La reserva expiró por falta de presentación en término y no puede cancelarse.'**
  String get errReservaExpiradaNoCancelable;

  /// No description provided for @errCancelacionFueraDePlazo.
  ///
  /// In es, this message translates to:
  /// **'Solo se puede cancelar con al menos 48 horas de antelación a la consulta.'**
  String get errCancelacionFueraDePlazo;

  /// No description provided for @errOrdenIdObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El identificador de orden es obligatorio.'**
  String get errOrdenIdObligatorio;

  /// No description provided for @errOrdenInexistente.
  ///
  /// In es, this message translates to:
  /// **'El identificador no corresponde a una orden válida.'**
  String get errOrdenInexistente;

  /// No description provided for @errOrdenOtroDia.
  ///
  /// In es, this message translates to:
  /// **'La orden no corresponde al día de hoy y no puede emitirse.'**
  String get errOrdenOtroDia;

  /// No description provided for @errReservaExpirada.
  ///
  /// In es, this message translates to:
  /// **'La reserva expiró: no se presentó al menos 15 minutos antes de la consulta.'**
  String get errReservaExpirada;

  /// No description provided for @errOrdenYaEmitida.
  ///
  /// In es, this message translates to:
  /// **'La orden ya fue emitida o la reserva fue cancelada.'**
  String get errOrdenYaEmitida;

  /// No description provided for @errOrdenTurnoInvalido.
  ///
  /// In es, this message translates to:
  /// **'La reserva no tiene un turno válido para emitir la orden.'**
  String get errOrdenTurnoInvalido;

  /// No description provided for @errOrdenFueraDePlazo.
  ///
  /// In es, this message translates to:
  /// **'La orden no puede emitirse: debe presentarse al menos 15 minutos antes de la consulta.'**
  String get errOrdenFueraDePlazo;

  /// No description provided for @errOrdenPaseInexistente.
  ///
  /// In es, this message translates to:
  /// **'El pase asociado a la reserva ya no existe.'**
  String get errOrdenPaseInexistente;

  /// No description provided for @errOrdenPaseNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'El pase asociado ya no está disponible para esta orden.'**
  String get errOrdenPaseNoDisponible;

  /// No description provided for @errSoloFuncionario.
  ///
  /// In es, this message translates to:
  /// **'Solo un funcionario autenticado puede emitir órdenes.'**
  String get errSoloFuncionario;

  /// No description provided for @errSesionSinFuncionario.
  ///
  /// In es, this message translates to:
  /// **'La sesión no identifica un funcionario válido.'**
  String get errSesionSinFuncionario;

  /// No description provided for @errSoloFuncionarioActivo.
  ///
  /// In es, this message translates to:
  /// **'Solo un funcionario activo puede emitir órdenes.'**
  String get errSoloFuncionarioActivo;

  /// No description provided for @errConsultorioInexistente.
  ///
  /// In es, this message translates to:
  /// **'El consultorio seleccionado no existe.'**
  String get errConsultorioInexistente;

  /// No description provided for @errEspecialidadNoAsignada.
  ///
  /// In es, this message translates to:
  /// **'La especialidad no está asignada al médico seleccionado.'**
  String get errEspecialidadNoAsignada;

  /// No description provided for @errConsultorioOcupado.
  ///
  /// In es, this message translates to:
  /// **'El consultorio ya está ocupado en ese día y horario.'**
  String get errConsultorioOcupado;

  /// No description provided for @errMedicoOcupado.
  ///
  /// In es, this message translates to:
  /// **'El médico ya tiene un turno asignado en ese día y horario.'**
  String get errMedicoOcupado;

  /// No description provided for @errSuspensionTipoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El tipo de suspensión es obligatorio.'**
  String get errSuspensionTipoObligatorio;

  /// No description provided for @errSuspensionDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Turno, tipo, fecha confirmada y huella de reservas de la previsualización son obligatorios.'**
  String get errSuspensionDatosObligatorios;

  /// No description provided for @errSuspensionReservasCambiaron.
  ///
  /// In es, this message translates to:
  /// **'Las reservas cambiaron desde la previsualización. Vuelve a previsualizar la suspensión.'**
  String get errSuspensionReservasCambiaron;

  /// No description provided for @errSuspensionFechaNoCoincide.
  ///
  /// In es, this message translates to:
  /// **'La fecha confirmada no coincide con la fecha de vigencia calculada para las reservas actuales.'**
  String get errSuspensionFechaNoCoincide;

  /// No description provided for @errTurnoYaHabilitado.
  ///
  /// In es, this message translates to:
  /// **'El turno ya está habilitado: solo se pueden habilitar turnos suspendidos.'**
  String get errTurnoYaHabilitado;

  /// No description provided for @errHorarioInvertido.
  ///
  /// In es, this message translates to:
  /// **'La hora de inicio debe ser anterior a la hora de fin.'**
  String get errHorarioInvertido;

  /// No description provided for @errConsultorioIdObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El identificador del consultorio es obligatorio.'**
  String get errConsultorioIdObligatorio;

  /// No description provided for @errTurnosVacios.
  ///
  /// In es, this message translates to:
  /// **'Indica al menos un turno.'**
  String get errTurnosVacios;

  /// No description provided for @errDemasiadosTurnos.
  ///
  /// In es, this message translates to:
  /// **'Se pueden consultar hasta {maximo} turnos por vez.'**
  String errDemasiadosTurnos(String maximo);

  /// No description provided for @errAgendaDemasiadosDias.
  ///
  /// In es, this message translates to:
  /// **'La agenda abarca como máximo {maximo} días.'**
  String errAgendaDemasiadosDias(String maximo);

  /// No description provided for @errPacientesTurnoNoAutorizado.
  ///
  /// In es, this message translates to:
  /// **'Solo médicos y funcionarios pueden consultar pacientes del turno.'**
  String get errPacientesTurnoNoAutorizado;

  /// No description provided for @errFechaObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La fecha es obligatoria.'**
  String get errFechaObligatoria;

  /// No description provided for @errPacientesTurnoOtroMedico.
  ///
  /// In es, this message translates to:
  /// **'Solo el médico asignado al turno puede consultar sus pacientes.'**
  String get errPacientesTurnoOtroMedico;

  /// No description provided for @errTurnoDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Todos los datos del turno son obligatorios.'**
  String get errTurnoDatosObligatorios;

  /// No description provided for @errTurnoHorasInvalidas.
  ///
  /// In es, this message translates to:
  /// **'Las horas del turno deben caer en punto o y media (00 o 30 minutos).'**
  String get errTurnoHorasInvalidas;

  /// No description provided for @errRangoReservasInvalido.
  ///
  /// In es, this message translates to:
  /// **'El rango de cantidad de reservas no es válido.'**
  String get errRangoReservasInvalido;

  /// No description provided for @errMedicoInexistente.
  ///
  /// In es, this message translates to:
  /// **'El médico seleccionado no existe.'**
  String get errMedicoInexistente;

  /// No description provided for @errMedicoInactivo.
  ///
  /// In es, this message translates to:
  /// **'El usuario seleccionado no es un médico activo.'**
  String get errMedicoInactivo;

  /// No description provided for @errPerfilDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Los datos de perfil no pueden ser nulos.'**
  String get errPerfilDatosObligatorios;

  /// No description provided for @errPerfilAjeno.
  ///
  /// In es, this message translates to:
  /// **'Solo puedes editar tu propio perfil.'**
  String get errPerfilAjeno;

  /// No description provided for @errTelefonoLargo.
  ///
  /// In es, this message translates to:
  /// **'El teléfono no puede superar los {maximo} caracteres.'**
  String errTelefonoLargo(String maximo);

  /// No description provided for @errDomicilioLargo.
  ///
  /// In es, this message translates to:
  /// **'El domicilio no puede superar los {maximo} caracteres.'**
  String errDomicilioLargo(String maximo);

  /// No description provided for @errPreferenciaSoloPacientes.
  ///
  /// In es, this message translates to:
  /// **'La preferencia de notificaciones solo corresponde a pacientes.'**
  String get errPreferenciaSoloPacientes;

  /// No description provided for @errRegistroDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Los datos de registro son obligatorios.'**
  String get errRegistroDatosObligatorios;

  /// No description provided for @errCedulaNoEnPadron.
  ///
  /// In es, this message translates to:
  /// **'La cédula no corresponde a un paciente del padrón.'**
  String get errCedulaNoEnPadron;

  /// No description provided for @errPacienteYaRegistrado.
  ///
  /// In es, this message translates to:
  /// **'El paciente ya tiene una cuenta registrada.'**
  String get errPacienteYaRegistrado;

  /// No description provided for @errCedulaOCorreoRegistrado.
  ///
  /// In es, this message translates to:
  /// **'La cédula o el correo ya tienen una cuenta registrada.'**
  String get errCedulaOCorreoRegistrado;

  /// No description provided for @errCedulaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La cédula debe contener 7 u 8 dígitos.'**
  String get errCedulaInvalida;

  /// No description provided for @errClaveObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La contraseña es obligatoria.'**
  String get errClaveObligatoria;

  /// No description provided for @errClaveCorta.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe contener al menos 8 caracteres.'**
  String get errClaveCorta;

  /// No description provided for @errAltaDatosObligatorios.
  ///
  /// In es, this message translates to:
  /// **'Los datos de alta son obligatorios.'**
  String get errAltaDatosObligatorios;

  /// No description provided for @errPerfilObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El perfil es obligatorio.'**
  String get errPerfilObligatorio;

  /// No description provided for @errAltaPacientePorPadron.
  ///
  /// In es, this message translates to:
  /// **'El alta de pacientes se realiza por el padrón de pacientes.'**
  String get errAltaPacientePorPadron;

  /// No description provided for @errNombreObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El nombre es obligatorio.'**
  String get errNombreObligatorio;

  /// No description provided for @errApellidoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El apellido es obligatorio.'**
  String get errApellidoObligatorio;

  /// No description provided for @errCorreoFueraDeDominio.
  ///
  /// In es, this message translates to:
  /// **'El correo debe pertenecer al dominio institucional {dominio}'**
  String errCorreoFueraDeDominio(String dominio);

  /// No description provided for @errEspecialidadObligatoriaMedico.
  ///
  /// In es, this message translates to:
  /// **'La especialidad es obligatoria para el perfil médico.'**
  String get errEspecialidadObligatoriaMedico;

  /// No description provided for @errUsuarioCedulaDuplicada.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un usuario con la cédula indicada para ese perfil.'**
  String get errUsuarioCedulaDuplicada;

  /// No description provided for @errUsuarioCorreoDuplicado.
  ///
  /// In es, this message translates to:
  /// **'Ya existe un usuario con el correo indicado.'**
  String get errUsuarioCorreoDuplicado;

  /// No description provided for @errUsuarioIdObligatorio.
  ///
  /// In es, this message translates to:
  /// **'El ID de usuario es obligatorio.'**
  String get errUsuarioIdObligatorio;

  /// No description provided for @errUsuarioInexistente.
  ///
  /// In es, this message translates to:
  /// **'El usuario no existe.'**
  String get errUsuarioInexistente;

  /// No description provided for @errPacienteActivacionPorSitio.
  ///
  /// In es, this message translates to:
  /// **'Los pacientes no se activan por enlace: completan su registro desde el sitio.'**
  String get errPacienteActivacionPorSitio;

  /// No description provided for @errCuentaYaActiva.
  ///
  /// In es, this message translates to:
  /// **'La cuenta ya está activa.'**
  String get errCuentaYaActiva;

  /// No description provided for @errCuentaSinAutenticacion.
  ///
  /// In es, this message translates to:
  /// **'La cuenta no tiene usuario en el servicio de autenticación: debe darse de baja y volver a darse de alta.'**
  String get errCuentaSinAutenticacion;

  /// No description provided for @errBajaPropia.
  ///
  /// In es, this message translates to:
  /// **'No puedes darte de baja a ti mismo.'**
  String get errBajaPropia;

  /// No description provided for @errFotoObligatoria.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil es obligatoria y no puede estar vacía.'**
  String get errFotoObligatoria;

  /// No description provided for @errFotoPesada.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil puede pesar hasta 2 MB.'**
  String get errFotoPesada;

  /// No description provided for @errFotoIlegible.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer la foto de perfil.'**
  String get errFotoIlegible;

  /// No description provided for @errFotoFormato.
  ///
  /// In es, this message translates to:
  /// **'La foto de perfil debe ser una imagen JPG, PNG o WEBP válida.'**
  String get errFotoFormato;

  /// No description provided for @errFotoTipoNoCoincide.
  ///
  /// In es, this message translates to:
  /// **'El tipo declarado de la foto no coincide con su contenido real.'**
  String get errFotoTipoNoCoincide;

  /// No description provided for @datSinConexion.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con el servidor.'**
  String get datSinConexion;

  /// No description provided for @errPrivacidadNoAceptada.
  ///
  /// In es, this message translates to:
  /// **'Para registrarte debes aceptar la política de privacidad.'**
  String get errPrivacidadNoAceptada;

  /// No description provided for @privTitulo.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get privTitulo;

  /// No description provided for @privVigenteDesde.
  ///
  /// In es, this message translates to:
  /// **'Vigente desde el {fecha}'**
  String privVigenteDesde(String fecha);

  /// No description provided for @privAceptoLa.
  ///
  /// In es, this message translates to:
  /// **'Leí y acepto la'**
  String get privAceptoLa;

  /// No description provided for @privEnlace.
  ///
  /// In es, this message translates to:
  /// **'política de privacidad'**
  String get privEnlace;

  /// No description provided for @privDebesAceptar.
  ///
  /// In es, this message translates to:
  /// **'Para crear tu cuenta debes aceptar la política de privacidad.'**
  String get privDebesAceptar;

  /// No description provided for @privAvisoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get privAvisoTitulo;

  /// No description provided for @privAvisoTexto.
  ///
  /// In es, this message translates to:
  /// **'Para seguir usando MediSync necesitamos que leas y aceptes nuestra política de privacidad. Explica qué datos tuyos guardamos, quién puede verlos y cuáles son tus derechos.'**
  String get privAvisoTexto;

  /// No description provided for @privLeer.
  ///
  /// In es, this message translates to:
  /// **'Leer la política'**
  String get privLeer;

  /// No description provided for @privAcepto.
  ///
  /// In es, this message translates to:
  /// **'Acepto'**
  String get privAcepto;

  /// No description provided for @privErrorAceptar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar tu aceptación. Intenta de nuevo.'**
  String get privErrorAceptar;

  /// No description provided for @privIntro.
  ///
  /// In es, this message translates to:
  /// **'Esta política explica cómo se tratan tus datos personales en MediSync, según la Ley 18.331 de Protección de Datos Personales y la Ley 18.335 de Derechos de los Pacientes de Uruguay.'**
  String get privIntro;

  /// No description provided for @privSecResponsableTitulo.
  ///
  /// In es, this message translates to:
  /// **'1. Quién es responsable de tus datos'**
  String get privSecResponsableTitulo;

  /// No description provided for @privSecResponsableTexto.
  ///
  /// In es, this message translates to:
  /// **'La institución de salud que te atiende es la responsable de tus datos. MediSync es el sistema con el que gestiona tus reservas, turnos e historia clínica. Puedes comunicarte con la institución desde el formulario de Contacto.'**
  String get privSecResponsableTexto;

  /// No description provided for @privSecDatosTitulo.
  ///
  /// In es, this message translates to:
  /// **'2. Qué datos guardamos'**
  String get privSecDatosTitulo;

  /// No description provided for @privSecDatosTexto.
  ///
  /// In es, this message translates to:
  /// **'• Identificación y contacto: cédula, nombre, correo, teléfono, domicilio, género, fecha de nacimiento y foto de perfil.\n• Tu agenda: reservas, turnos, órdenes y pases.\n• Tu historia clínica: motivo de cada consulta, diagnóstico, tratamiento, indicaciones, enfermedades y alergias. Son datos de salud, que la ley considera sensibles.\n• Datos de seguridad: sesiones, códigos de verificación y el identificador de tu dispositivo para las notificaciones.'**
  String get privSecDatosTexto;

  /// No description provided for @privSecFinesTitulo.
  ///
  /// In es, this message translates to:
  /// **'3. Para qué los usamos'**
  String get privSecFinesTitulo;

  /// No description provided for @privSecFinesTexto.
  ///
  /// In es, this message translates to:
  /// **'Para atenderte: agendar tus consultas, emitir tus órdenes y llevar tu historia clínica. También para avisarte de tus consultas y pases, proteger tu cuenta y elaborar estadísticas internas que no te identifican. No usamos tus datos para publicidad ni los vendemos.'**
  String get privSecFinesTexto;

  /// No description provided for @privSecAccesoTitulo.
  ///
  /// In es, this message translates to:
  /// **'4. Quién puede verlos'**
  String get privSecAccesoTitulo;

  /// No description provided for @privSecAccesoTexto.
  ///
  /// In es, this message translates to:
  /// **'• Tú ves todos tus datos y tu historia clínica.\n• Un médico solo ve tu historia clínica si tienes o tuviste una reserva con él.\n• Los funcionarios gestionan turnos y órdenes y no ven tu historia clínica.\n• Los administradores gestionan el sistema y no ven tu historia clínica.\nQueda registrado cada vez que alguien que no eres tú consulta tu historia clínica.'**
  String get privSecAccesoTexto;

  /// No description provided for @privSecExteriorTitulo.
  ///
  /// In es, this message translates to:
  /// **'5. Servicios que usamos y datos fuera de Uruguay'**
  String get privSecExteriorTitulo;

  /// No description provided for @privSecExteriorTexto.
  ///
  /// In es, this message translates to:
  /// **'Para funcionar, MediSync usa estos servicios, todos en Estados Unidos: Supabase (base de datos y cuentas), Render (servidor), Resend (correos), Firebase de Google (notificaciones en el celular) y GitHub (copias de seguridad cifradas). Al aceptar esta política autorizas que tus datos se guarden y procesen en esos servicios, con las garantías que exige la ley uruguaya.'**
  String get privSecExteriorTexto;

  /// No description provided for @privSecConservacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'6. Cuánto tiempo los conservamos'**
  String get privSecConservacionTitulo;

  /// No description provided for @privSecConservacionTexto.
  ///
  /// In es, this message translates to:
  /// **'La historia clínica se conserva aunque des de baja tu cuenta, porque la normativa de salud obliga a conservarla. El resto de tus datos se mantiene mientras tengas cuenta en la institución.'**
  String get privSecConservacionTexto;

  /// No description provided for @privSecDerechosTitulo.
  ///
  /// In es, this message translates to:
  /// **'7. Tus derechos'**
  String get privSecDerechosTitulo;

  /// No description provided for @privSecDerechosTexto.
  ///
  /// In es, this message translates to:
  /// **'Puedes pedir acceso, rectificación, actualización o supresión de tus datos. Tu historia clínica la ves siempre desde la app, y tu teléfono, domicilio y género los editas en tu perfil. Para todo lo demás escribe por el formulario de Contacto: la institución tiene cinco días hábiles para responder. La historia clínica no se puede suprimir, por la obligación de conservarla. Si no quedas conforme, puedes reclamar ante la Unidad Reguladora y de Control de Datos Personales (URCDP).'**
  String get privSecDerechosTexto;

  /// No description provided for @privSecSeguridadTitulo.
  ///
  /// In es, this message translates to:
  /// **'8. Cómo protegemos tus datos'**
  String get privSecSeguridadTitulo;

  /// No description provided for @privSecSeguridadTexto.
  ///
  /// In es, this message translates to:
  /// **'Tu contraseña se guarda cifrada y nadie puede verla. Puedes activar la verificación en dos pasos. Toda la comunicación viaja cifrada, la base de datos no es accesible desde Internet y las copias de seguridad se guardan cifradas.'**
  String get privSecSeguridadTexto;

  /// No description provided for @privSecCambiosTitulo.
  ///
  /// In es, this message translates to:
  /// **'9. Cambios en esta política'**
  String get privSecCambiosTitulo;

  /// No description provided for @privSecCambiosTexto.
  ///
  /// In es, this message translates to:
  /// **'Si la política cambia, te pediremos que vuelvas a leerla y aceptarla la próxima vez que ingreses.'**
  String get privSecCambiosTexto;

  /// No description provided for @privSecConsentimientoTitulo.
  ///
  /// In es, this message translates to:
  /// **'10. Tu consentimiento'**
  String get privSecConsentimientoTitulo;

  /// No description provided for @privSecConsentimientoTexto.
  ///
  /// In es, this message translates to:
  /// **'Al aceptar das tu consentimiento expreso para que la institución trate tus datos, incluidos los de salud, con los fines descritos en esta política.'**
  String get privSecConsentimientoTexto;

  /// No description provided for @admAuditoriaCambios.
  ///
  /// In es, this message translates to:
  /// **'Cambios'**
  String get admAuditoriaCambios;

  /// No description provided for @admAuditoriaAccesos.
  ///
  /// In es, this message translates to:
  /// **'Accesos a historias clínicas'**
  String get admAuditoriaAccesos;

  /// No description provided for @admAccesosExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Cada vez que un médico o funcionario abre una historia clínica, sus enfermedades y alergias o el detalle de una consulta, queda registrado, incluso si el sistema se lo negó. Las lecturas del propio paciente no se registran.'**
  String get admAccesosExplicacion;

  /// No description provided for @admAccesosCedula.
  ///
  /// In es, this message translates to:
  /// **'Cédula del paciente'**
  String get admAccesosCedula;

  /// No description provided for @admAccesosCedulaAyuda.
  ///
  /// In es, this message translates to:
  /// **'7 u 8 dígitos, sin puntos ni guion'**
  String get admAccesosCedulaAyuda;

  /// No description provided for @admAccesosResultado.
  ///
  /// In es, this message translates to:
  /// **'Resultado'**
  String get admAccesosResultado;

  /// No description provided for @admAccesosPermitidos.
  ///
  /// In es, this message translates to:
  /// **'Permitidos'**
  String get admAccesosPermitidos;

  /// No description provided for @admAccesosDenegados.
  ///
  /// In es, this message translates to:
  /// **'Denegados'**
  String get admAccesosDenegados;

  /// No description provided for @admAccesosCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 acceso registrado} other{{cantidad} accesos registrados}}'**
  String admAccesosCantidad(int cantidad);

  /// No description provided for @admSinAccesos.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay accesos registrados.'**
  String get admSinAccesos;

  /// No description provided for @admSinAccesosFiltros.
  ///
  /// In es, this message translates to:
  /// **'No hay accesos con estos filtros.'**
  String get admSinAccesosFiltros;

  /// No description provided for @accesoPermitido.
  ///
  /// In es, this message translates to:
  /// **'Permitido'**
  String get accesoPermitido;

  /// No description provided for @accesoDenegado.
  ///
  /// In es, this message translates to:
  /// **'Denegado'**
  String get accesoDenegado;

  /// No description provided for @accesoRecursoHistoria.
  ///
  /// In es, this message translates to:
  /// **'Historia clínica'**
  String get accesoRecursoHistoria;

  /// No description provided for @accesoRecursoAntecedentes.
  ///
  /// In es, this message translates to:
  /// **'Enfermedades y alergias'**
  String get accesoRecursoAntecedentes;

  /// No description provided for @accesoRecursoConsulta.
  ///
  /// In es, this message translates to:
  /// **'Consulta n.º {id}'**
  String accesoRecursoConsulta(int id);

  /// No description provided for @accesoUsuarioEliminado.
  ///
  /// In es, this message translates to:
  /// **'Usuario eliminado (id {id})'**
  String accesoUsuarioEliminado(int id);

  /// No description provided for @accesoPacienteDesconocido.
  ///
  /// In es, this message translates to:
  /// **'Paciente desconocido'**
  String get accesoPacienteDesconocido;

  /// No description provided for @pacQuienVioMiHistoria.
  ///
  /// In es, this message translates to:
  /// **'Quién vio mi historia clínica'**
  String get pacQuienVioMiHistoria;

  /// No description provided for @pacQuienVioExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Médicos y funcionarios que abrieron tu historia clínica, tus enfermedades y alergias o el detalle de una consulta.'**
  String get pacQuienVioExplicacion;

  /// No description provided for @pacSinAccesos.
  ///
  /// In es, this message translates to:
  /// **'Nadie más consultó tu historia clínica todavía.'**
  String get pacSinAccesos;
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
