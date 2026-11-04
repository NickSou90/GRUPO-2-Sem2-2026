import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/repositories/reserva_repo.dart';
import '../data/repositories/consultas_repo.dart';
import '../data/services/sesion_actual.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/paciente/movil/iniciar_sesion/iniciar_sesion_movil_view.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import '../ui/paciente/movil/registrarse/registrarse_movil_view.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';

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

/// Construye el router del app.
///
/// [sesion] (§7.5 del plan CU 1.1) es la sesión del app entregada a
/// `InicioView` (la web abre el login como pop-up vía `mostrarIniciarSesion`,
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
GoRouter crearAppRouter({
  String? ubicacionInicial,
  NovedadesViewModel? novedades,
  SesionActual? sesion,
  ReservaRepo? repositorioReservas,
  // Seam de consultas del shell del paciente (plan Móvil 7 wire): mismo
  // patrón de [repositorioReservas] — el app real NO lo pasa; los tests
  // de routing inyectan su repo explícito (demo nunca implícito).
  ConsultasRepo? repositorioConsultas,
}) {
  final modeloNovedades = novedades ?? NovedadesViewModel();
  return GoRouter(
    initialLocation:
        ubicacionInicial ??
        ubicacionInicialPorPlataforma(clienteMovil: esClienteMovil),
    routes: [
      GoRoute(
        path: RutaApp.inicio.path,
        name: RutaApp.inicio.name,
        builder: (context, state) =>
            InicioView(novedades: modeloNovedades, sesion: sesion),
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
      ],
      crearRutasPaciente(
        modeloNovedades,
        repositorioReservas: repositorioReservas,
        repositorioConsultas: repositorioConsultas,
        sesion: sesion,
      ),
      crearRutasMedico(modeloNovedades, sesion),
      crearRutasFuncionario(modeloNovedades, sesion),
      crearRutasAdmin(modeloNovedades, sesion: sesion),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Página no encontrada'),
              TextButton(
                onPressed: () => context.goNamed(RutaApp.inicio.name),
                child: const Text('Volver al inicio público'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
