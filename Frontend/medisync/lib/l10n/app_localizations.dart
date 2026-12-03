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
