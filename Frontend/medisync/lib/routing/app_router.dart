import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/repositories/reserva_repo.dart';
import '../data/repositories/consultas_repo.dart';
import '../data/repositories/contacto_repo.dart';
import '../data/repositories/cuenta_repo.dart';
import '../data/repositories/cuenta_repo_http.dart';
import '../data/repositories/pase_repo.dart';
import '../data/repositories/sesion_repo.dart';
import '../data/repositories/sesion_repo_http.dart';
import '../data/repositories/turno_repo.dart';
import '../data/services/api_client.dart';
import '../data/services/sesion_actual.dart';
import '../data/services/token_provider.dart';
import '../ui/compartidas/componentes/navbar_publica.dart';
import '../ui/compartidas/contacto/contacto_view.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_publicas_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/compartidas/recuperar_password/restablecer_password_view.dart';
import '../ui/compartidas/activar_cuenta/activar_cuenta_view.dart';
import '../ui/paciente/movil/iniciar_sesion/iniciar_sesion_movil_view.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import '../ui/paciente/movil/recuperar_password/recuperar_password_movil_view.dart';
import '../ui/paciente/movil/registrarse/registrarse_movil_view.dart';
import 'navegacion_movil.dart';
import '../ui/medico/turnos/agenda_medica.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';
import '../l10n/idioma_app.dart';

/// Ubicación inicial cuando el app no recibe una explícita.
///
/// - MÓVIL (plan móvil 1, M3): arranca en el login propio
///   `RutaApp.iniciarSesion.path`.
/// - WEB: el upstream (CU 1.1 M3) convirtió el inicio de sesión web en
///   pop-up de `InicioView`, así la web sigue abriendo el portal público
///   (`/`) sin registro de rutas de login (0 cambios web).
///
/// Helper testeable: el runtime lo llama con la constante [esClienteMovil];
/// los tests pasan el booleano para cubrir ambos caminos, igual que
/// `seleccionarShellPaciente` (plan Móvil 0, M3).
String ubicacionInicialPorPlataforma({required bool clienteMovil}) =>
    clienteMovil ? RutaApp.iniciarSesion.path : RutaApp.inicio.path;

/// Rutas que el backend manda por correo como enlace (`EnlacesFront`).
const _rutasDeEnlace = [RutaApp.restablecerPassword, RutaApp.activarCuenta];

/// RF-04 y RF-27 — los correos abren `FRONT_URL/restablecer-password?token=…`
/// y `FRONT_URL/activar-cuenta?token=…` (rutas reales, sin `#`). Con la
/// estrategia de URL por hash (default de Flutter web) ese path no le llega a
/// GoRouter, así que se traduce acá a la ubicación inicial. Para cualquier
/// otra URL devuelve `null`.
String? ubicacionDesdeEnlace(Uri url) {
  for (final ruta in _rutasDeEnlace) {
    if (url.path.endsWith(ruta.path)) {
      return Uri(
        path: ruta.path,
        queryParameters: url.queryParameters.isEmpty
            ? null
            : url.queryParameters,
      ).toString();
    }
  }
  return null;
}

/// Página de cada enlace de la barra pública («Inicio» → `/`, «Novedades»
/// → `/novedades`).
void irASeccionPublica(BuildContext context, SeccionPublica seccion) =>
    context.goNamed(switch (seccion) {
      SeccionPublica.inicio => RutaApp.inicio.name,
      SeccionPublica.novedades => RutaApp.novedades.name,
    });

/// Construye el router del app.
///
/// [sesion] (§7.5 del plan CU 1.1) es la sesión del app entregada a
/// `InicioView` (la web muestra el login embebido en la pantalla pública,
/// no es una ruta), a las pantallas de login/registro propias del MÓVIL con
/// el MISMO wiring (repo HTTP + guardado en `SesionActual`, M3), al wizard
/// de reserva de escritorio y al guard del portal (`crearRutasPaciente`,
/// §2.5 del plan móvil).
///
/// [repositorioReservas] es el seam de inyección del shell del paciente
/// (mismo patrón que [sesion]/[novedades]): el app real NO lo pasa (el
/// shell compone su ÚNICA instancia con `crearReservaRepo`); los tests de
/// routing inyectan `ReservaRepoMock()` para el recorrido demo — con el
/// swap de la fase de conexión (plan §2.1) el default es HTTP y sin
/// inyección los tests tocarían red.
///
/// Los repos opcionales restantes son seams de fase HTTP (flujo web):
/// [repositorioSesion] alimenta el pop-up de login y el cierre de sesión de
/// los shells; [repositorioCuenta] sirve a `RestablecerPasswordView` (RF-04)
/// y a `ActivarCuentaView` (RF-27);
/// [repositorioTurnos] sirve a los flujos del funcionario.
GoRouter crearAppRouter({
  String? ubicacionInicial,
  NovedadesViewModel? novedades,
  AgendaMedica? agendaMedica,
  SesionActual? sesion,
  ReservaRepo? repositorioReservas,
  SesionRepo? repositorioSesion,
  CuentaRepo? repositorioCuenta,
  TurnoRepo? repositorioTurnos,
  // Seam de consultas del shell del paciente (plan Móvil 7 wire): mismo
  // patrón de [repositorioReservas] — el app real NO lo pasa; los tests
  // de routing inyectan su repo explícito (demo nunca implícito).
  ConsultasRepo? repositorioConsultas,
  // Formulario público «Contacto»; los tests lo inyectan.
  ContactoRepo? repositorioContacto,
  // Pases del paciente («Mis pases» y aviso del wizard); los tests lo
  // inyectan, el app real usa el HTTP con la sesión.
  PasesPacienteRepo? repositorioPases,
}) {
  final modeloNovedades = novedades ?? NovedadesViewModel();
  // RF-04: repo de credenciales de las rutas públicas (restablecer en web y
  // recuperar en móvil); los tests lo inyectan.
  CuentaRepo repoCuenta() =>
      repositorioCuenta ??
      CuentaRepoHttp(
        api: ApiClient(
          tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
        ),
      );
  final repoSesion =
      repositorioSesion ??
      SesionRepoHttp(
        api: ApiClient(
          tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
        ),
      );
  return GoRouter(
    initialLocation:
        ubicacionInicial ??
        ubicacionInicialPorPlataforma(clienteMovil: esClienteMovil),
    // El observador global de `RouteAware` (decisión (a) del gap §2.7: el
    // portal recarga al recobrar visibilidad): el GoRouter lo propaga a los
    // Navigators top-level y al de cada shell (builder.dart del paquete), así
    // las vistas suscritas reciben `didPopNext` también dentro del shell.
    observers: [observadorRutasApp],
    routes: [
      GoRoute(
        path: RutaApp.inicio.path,
        name: RutaApp.inicio.name,
        builder: (context, state) => InicioView(
          novedades: modeloNovedades,
          sesion: sesion,
          repositorioSesion: repositorioSesion,
          onNovedades: () => context.goNamed(RutaApp.novedades.name),
          onContacto: () => context.goNamed(RutaApp.contacto.name),
        ),
      ),
      // Pública: página «Novedades» de la barra pública (misma barra que el
      // inicio; «Inicio» vuelve a la landing).
      GoRoute(
        path: RutaApp.novedades.path,
        name: RutaApp.novedades.name,
        builder: (context, state) => NovedadesPublicasView(
          modelo: modeloNovedades,
          onSeleccionar: (seccion) => irASeccionPublica(context, seccion),
          onContacto: () => context.goNamed(RutaApp.contacto.name),
        ),
      ),
      // Pública: «Contacto» de la barra pública. «Inicio» / «Novedades»
      // abren sus páginas.
      GoRoute(
        path: RutaApp.contacto.path,
        name: RutaApp.contacto.name,
        builder: (context, state) {
          final repo =
              repositorioContacto ??
              ContactoRepoHttp(
                api: ApiClient(tokenProvider: const TokenProviderAnonimo()),
              );
          return ContactoView(
            onSeleccionar: (seccion) => irASeccionPublica(context, seccion),
            onEnviar: (mensaje) => repo.enviar(
              nombre: mensaje.nombre,
              correo: mensaje.correo,
              mensaje: mensaje.mensaje,
            ),
          );
        },
      ),
      // RF-04 paso 2 (pública): destino del enlace del correo de
      // recuperación (`EnlacesFront.recuperacion` del backend). En el móvil
      // llega como App Link (AndroidManifest) y al terminar vuelve al login
      // móvil: la landing `inicio` es solo de la web.
      GoRoute(
        path: RutaApp.restablecerPassword.path,
        name: RutaApp.restablecerPassword.name,
        builder: (context, state) => RestablecerPasswordView(
          token: state.uri.queryParameters['token'],
          repositorio: repoCuenta(),
          onIrAlInicio: () => context.goNamed(
            esClienteMovil ? RutaApp.iniciarSesion.name : RutaApp.inicio.name,
          ),
        ),
      ),
      // RF-27: enlace del correo de activación (`EnlacesFront.activacion`).
      GoRoute(
        path: RutaApp.activarCuenta.path,
        name: RutaApp.activarCuenta.name,
        builder: (context, state) => ActivarCuentaView(
          token: state.uri.queryParameters['token'],
          repositorio: repoCuenta(),
          onIrAlInicio: () => context.goNamed(RutaApp.inicio.name),
        ),
      ),
      // Rutas de auth SOLO del cliente móvil (plan móvil 1, M3): la web hace
      // login/registro como pop-up de InicioView y NO registra GoRoute.
      if (esClienteMovil) ...[
        GoRoute(
          path: RutaApp.iniciarSesion.path,
          name: RutaApp.iniciarSesion.name,
          builder: (context, state) => IniciarSesionMovilView(sesion: sesion),
        ),
        GoRoute(
          path: RutaApp.registrarse.path,
          name: RutaApp.registrarse.name,
          builder: (context, state) => RegistrarseMovilView(
            // Link "Iniciá sesión" de la tarjeta de registro móvil: aterriza
            // en el login móvil (que en modo app real alterna demo/HTTP §7.5).
            alPedirIniciarSesion: () =>
                context.goNamed(RutaApp.iniciarSesion.name),
            sesionActual: sesion,
          ),
        ),
        // RF-04 paso 1 móvil: «¿Olvidó su contraseña?» del login móvil.
        // `extra` trae el correo ya escrito en el login (opcional).
        GoRoute(
          path: RutaApp.recuperarPassword.path,
          name: RutaApp.recuperarPassword.name,
          builder: (context, state) => RecuperarPasswordMovilView(
            repositorio: repoCuenta(),
            correoInicial: state.extra is String ? state.extra! as String : '',
            alVolver: () => context.goNamed(RutaApp.iniciarSesion.name),
          ),
        ),
      ],
      crearRutasPaciente(
        modeloNovedades,
        repositorioReservas: repositorioReservas,
        repositorioConsultas: repositorioConsultas,
        sesion: sesion,
        repositorioSesion: repoSesion,
        repositorioPases: repositorioPases,
      ),
      crearRutasMedico(
        modeloNovedades,
        sesion,
        repoSesion,
        agendaMedica: agendaMedica,
      ),
      crearRutasFuncionario(
        modeloNovedades,
        sesion,
        repoSesion,
        repositorioTurnos,
      ),
      crearRutasAdmin(
        modeloNovedades,
        sesion: sesion,
        repositorioSesion: repoSesion,
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.textos.rutaNoEncontrada),
              TextButton(
                onPressed: () => context.goNamed(RutaApp.inicio.name),
                child: Text(context.textos.rutaVolverInicioPublico),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
