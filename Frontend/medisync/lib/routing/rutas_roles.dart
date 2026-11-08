import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// Fase HTTP / repos y fábrica del shell del paciente (flujos web + móvil).
import '../data/repositories/consultas_repo.dart';
import '../data/repositories/crear_consultas_repo.dart';
import '../data/repositories/crear_reserva_repo.dart';
import '../data/repositories/datos_demo_paciente.dart';
import '../data/repositories/reserva_repo.dart';
import '../data/repositories/turno_repo.dart';
import '../data/repositories/sesion_repo.dart';
import '../data/repositories/sesion_repo_http.dart';
import '../data/services/api_client.dart';
import '../data/services/api_error.dart';
import '../data/services/sesion_actual.dart';
import '../ui/administrador/alta_consultorios/alta_consultorios_view.dart';
import '../ui/administrador/alta_especialidades/alta_especialidades_view.dart';
import '../ui/administrador/alta_pacientes/alta_pacientes_view.dart';
import '../ui/administrador/alta_usuarios/alta_usuarios_view.dart';
import '../ui/administrador/estadisticas/estadisticas_admin_view.dart';
import '../ui/administrador/inicio/inicio_admin_view.dart';
import '../ui/administrador/listado_consultorios/listado_consultorios_view.dart';
import '../ui/administrador/listado_especialidades/listado_especialidades_view.dart';
import '../ui/administrador/listado_usuarios/listado_usuarios_view.dart';
import '../ui/administrador/navegacion/admin_shell.dart';
import '../ui/administrador/navegacion/seccion_admin.dart';
import '../ui/administrador/novedades/novedades_admin_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/compartidas/perfil/perfil_view.dart';
import '../ui/componentes/pagina_contenido.dart';
import '../ui/funcionario/alta_turno/alta_turno_view.dart';
import '../ui/funcionario/emitir_orden/emitir_orden_view.dart';
import '../ui/funcionario/componentes/navbar_funcionario.dart';
import '../ui/funcionario/habilitar_turno/habilitar_turno_view.dart';
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/funcionario/novedades/novedades_funcionario_view.dart';
import '../ui/funcionario/suspender_turno/suspender_turno_view.dart';
import '../ui/funcionario/turnos_consultorio/turnos_consultorio_view.dart';
import '../ui/medico/componentes/navbar_medico.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/medico/novedades/novedades_medico_view.dart';
import '../ui/medico/otorgar_pase/otorgar_pase_view.dart';
import '../ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import '../ui/medico/turnos/listado_turnos_view.dart';
import '../ui/paciente/componentes/navbar_paciente.dart';
import '../ui/paciente/confirmacion_reserva/confirmacion_reserva_view.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import '../ui/paciente/movil/componentes/barra_navegacion_inferior.dart';
import '../ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import '../ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';
import '../ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import '../ui/paciente/movil/perfil/perfil_movil_view.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import '../ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import '../ui/paciente/movil/shell_paciente_movil.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view_model.dart';
import '../domain/models/sesion.dart';
import 'navegacion_movil.dart';
import 'ruta_app.dart';

/// [sesion] es la sesión iniciada del app (CU 1.1): las pantallas que llaman
/// al backend la usan como fuente del JWT. Puede ser `null` en tests.
ShellRoute crearRutasAdmin(
  NovedadesViewModel novedades, {
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
}) => ShellRoute(
  pageBuilder: (context, state, child) => NoTransitionPage<void>(
    key: state.pageKey,
    child: AdminShell(
      seccionActual: SeccionAdmin.values.firstWhere(
        (seccion) => seccion.ruta.name == state.topRoute?.name,
      ),
      child: child,
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
    ),
  ),
  routes: [
    for (final seccion in SeccionAdmin.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: _vistaAdmin(seccion, novedades, sesion),
        ),
      ),
  ],
);

Widget _vistaAdmin(
  SeccionAdmin seccion,
  NovedadesViewModel novedades,
  SesionActual? sesion,
) => switch (seccion) {
  SeccionAdmin.inicio => const InicioAdminView(),
  SeccionAdmin.altaConsultorios => AltaConsultoriosView(sesion: sesion),
  SeccionAdmin.altaEspecialidades => AltaEspecialidadesView(sesion: sesion),
  SeccionAdmin.altaPacientes => AltaPacientesView(sesion: sesion),
  SeccionAdmin.altaUsuarios => AltaUsuariosView(sesion: sesion),
  SeccionAdmin.listadoEspecialidades => ListadoEspecialidadesView(
    sesion: sesion,
  ),
  SeccionAdmin.listadoUsuarios => ListadoUsuariosView(sesion: sesion),
  SeccionAdmin.listadoConsultorios => ListadoConsultoriosView(sesion: sesion),
  SeccionAdmin.estadisticas => EstadisticasAdminView(sesion: sesion),
  SeccionAdmin.perfil => PerfilView(sesion: sesion),
  SeccionAdmin.novedades => NovedadesAdminView(modelo: novedades),
};

/// Pestañas del tab bar inferior del shell móvil del paciente (F2):
/// Inicio / Reservar / Historia / Novedades. La ruta de novedades no existe
/// en `SeccionPaciente` (barra de escritorio) y apunta a la pantalla de
/// novedades; mientras no hay una pantalla propia del paciente queda en
/// `PaginaProvisional` (los planes 1–3 la completan).
const _destinosTabPaciente = [
  DestinoTabMovil(
    etiqueta: 'Inicio',
    icono: Icons.home,
    ruta: RutaApp.paciente,
  ),
  DestinoTabMovil(
    etiqueta: 'Reservar',
    icono: Icons.edit_calendar,
    ruta: RutaApp.pacienteReservarOrden,
  ),
  DestinoTabMovil(
    etiqueta: 'Historia',
    icono: Icons.assignment,
    ruta: RutaApp.pacienteHistoriaClinica,
  ),
  DestinoTabMovil(
    etiqueta: 'Novedades',
    icono: Icons.campaign,
    ruta: RutaApp.pacienteNovedades,
  ),
  // RF-05/RF-03 móvil: «Mi perfil» (datos personales y cambio de contraseña).
  DestinoTabMovil(
    etiqueta: 'Perfil',
    icono: Icons.person,
    ruta: RutaApp.pacientePerfil,
  ),
];

/// Ruta activa de la navegación del paciente según el estado del router.
RutaApp? _destinoPaciente(GoRouterState state) {
  final nombre = state.topRoute?.name;
  for (final ruta in RutaApp.values) {
    if (ruta.name == nombre) return ruta;
  }
  return null;
}

/// Sección de escritorio correspondiente, o null si la ruta no mapea a una
/// (p. ej. la nueva pantalla de novedades del paciente).
SeccionPaciente? _seccionPacienteDe(RutaApp? destino) => switch (destino) {
  RutaApp.paciente => SeccionPaciente.inicio,
  RutaApp.pacienteReservarOrden => SeccionPaciente.reservarOrden,
  // La confirmación comparte la sección/pestaña «Reservar» (plan §4.2):
  // el mockup nav-inferior la marca como reservar en AMBAS pantallas.
  RutaApp.pacienteReservaConfirmada => SeccionPaciente.reservarOrden,
  RutaApp.pacienteHistoriaClinica => SeccionPaciente.historiaClinica,
  RutaApp.pacienteReservasVigentes => SeccionPaciente.reservasVigentes,
  RutaApp.pacientePerfil => SeccionPaciente.perfil,
  _ => null,
};

/// Selector de shell del paciente (plan móvil 0 §5.2): EN RUNTIME se llama
/// con la constante `esClienteMovil` (único punto de decisión de
/// plataforma); los tests pueden pasar `movil` fijo para cubrir ambos
/// caminos (en el host de pruebas la constante da móvil).
///
/// - móvil → `ShellPacienteMovil` con la tab bar inferior; en la ruta del
///   portal (`/paciente`) repite el encabezado del mockup (eyebrow + saludo).
///   El saludo usa el `nombreCompleto` de la sesión (CU 1.1, misma semántica
///   que pedirá la CU: primera palabra del nombre) cuando hay sesión; sin
///   sesión (demo/tests) cae al paciente demo — [sesion] es opcional como
///   el `sesion` de las vistas que piden sesión (patrón web hermana).
/// - escritorio → el Scaffold con `NavbarPaciente`; el cierre de sesión
///   (fase HTTP) usa [repositorioSesion] como seam (igual que `_cerrarSesion`
///   de los demás shells).
Widget seleccionarShellPaciente(
  BuildContext context, {
  required bool movil,
  required Widget child,
  SeccionPaciente? seccionActual,
  RutaApp? destinoActual,
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
}) {
  if (movil) {
    final seccion = seccionActual;
    final destinoFinal = destinoActual ?? seccion?.ruta ?? RutaApp.paciente;
    final esPortal = destinoFinal == RutaApp.paciente;
    // Encabezado de la Historia Clínica (mockup de la pantalla, plan
    // móvil 3): título + subtítulo propios, sin eyebrow ni saludo.
    final esHistoria = destinoFinal == RutaApp.pacienteHistoriaClinica;
    // Encabezado de «Mi perfil» (RF-05 móvil): mismo título y subtítulo
    // que la página web; la vista no repite encabezado.
    final esPerfil = destinoFinal == RutaApp.pacientePerfil;
    return ShellPacienteMovil(
      destinosTab: _destinosTabPaciente,
      seccionActual: seccion ?? SeccionPaciente.inicio,
      // destinoFinal prevalece sobre la sección (rutas sin sección,
      // como novedades, también marcan su pestaña).
      destinoActual: destinoFinal,
      // Encabezado del portal: solo en la ruta de inicio (M5.4).
      eyebrow: esPortal ? 'Portal del paciente' : null,
      saludo: esPortal ? saludoPacienteDe(sesion) : null,
      titulo: esHistoria
          ? 'Historia Clínica'
          : esPerfil
          ? 'Mi perfil'
          : null,
      subtitulo: esHistoria
          ? 'Consultá la información de tus consultas realizadas.'
          : esPerfil
          ? 'Consultá y actualizá tus datos personales.'
          : null,
      child: child,
    );
  }
  return Scaffold(
    appBar: NavbarPaciente(
      seccionActual: seccionActual ?? SeccionPaciente.inicio,
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.pacientePerfil.name),
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
    ),
    body: SafeArea(child: child),
  );
}

/// Vista de INICIO del paciente por plataforma (plan móvil 0 §5.2). Se
/// extrae a helper para poder probar ambos caminos en host (`esClienteMovil`
/// es constante); el runtime la llama con la constante. [repositorioReservas]
/// es el repo de reservas COMPARTIDO con el wizard (fase de conexión: el
/// shell lo crea con `crearReservaRepo`, §2.1), para que lo reservado
/// aparezca en el portal. [pacienteId] (RN-08) es el usuario de la sesión
/// real; null → identidad demo (`pacienteDemoId`) como siempre.
Widget vistaInicioPaciente({
  required bool movil,
  required NovedadesViewModel novedades,
  ReservaRepo? repositorioReservas,
  String? pacienteId,
}) => movil
    ? InicioPacienteMovilView(
        novedades: novedades,
        repositorio: repositorioReservas,
        pacienteId: pacienteId,
      )
    : InicioPacienteView(novedades: novedades); // TODO(RF-10 web): listado de historial de reservas del paciente — ver planes/plan-movil-5-rf10-historial-reservas-filtros.md §8

/// §2.5 del plan móvil 1 (M3): guard del portal del paciente.
///
/// Función PURA y testeable (los tests pueden fijar `clienteMovil` contra
/// la constante `esClienteMovil`, igual que `seleccionarShellPaciente`).
/// Cómo queda el behavior:
///   * sin [sesion] (modo/demo, tests y las rutas sin sesión real) →
///     SIN guard: el shell queda abierto (fijado por
///     `rutas_paciente_movil_test`; el guard exige sesión REAL).
///   * cliente MÓVIL con `SesionActual` vacía → redirige a `/iniciar-sesion`
///     (permite iniciar sesión-demo de nuevo después de un logout; el login
///     está FUERA del shell y el guard no lo alcanza).
///   * cliente MÓVIL con sesión de otro perfil → `/` (portal público del
///     upstream; el guard móvil no bota shells que no son del paciente y la
///     WEB guarda 0 cambios: no llega sesión al shell y entonces nunca activa).
String? guardPortalPaciente({
  required SesionActual? sesion,
  bool clienteMovil = esClienteMovil,
}) {
  if (!clienteMovil || sesion == null) return null; // modo demo/test
  final sesionIniciada = sesion.sesion;
  if (sesionIniciada == null) return RutaApp.iniciarSesion.path;
  if (sesionIniciada.perfil != Perfil.PACIENTE) return RutaApp.inicio.path;
  return null;
}

ShellRoute crearRutasPaciente(
  NovedadesViewModel novedades, {
  ReservaRepo? repositorioReservas,
  // Seam de inyección de la UNICA instancia de consultas del shell (mismo
  // patrón de [repositorioReservas]): el app real NO lo pasa (la fábrica
  // de abajo compone); los tests de routing inyectan su repo explícito
  // (el demo nunca es implícito — plan Móvil 7 §4.2/§6 M3).
  ConsultasRepo? repositorioConsultas,
  // §2.5 (M3): sesión del app; si viene (app real móvil) activa el guard
  // del portal: sin sesión → login móvil, otro perfil → portal público.
  // `null` (tests/demo) → nunca redirige, modo demo como siempre. La WEB
  // (CU 1.1 merged) la recibe igual para el wizard de escritorio (D-FE2).
  SesionActual? sesion,
  // Fase HTTP: seam del pop-up de login/cierre de sesión del shell
  // escritorio (el router compone el ÚNICO `SesionRepoHttp` del app).
  SesionRepo? repositorioSesion,
}) {
  // ÚNICA instancia del repo de reservas del paciente en el shell (plan
  // móvil 2 §2.7): el wizard confirma en ella y el portal lee de la MISMA
  // instancia — la reserva nueva aparece en «Mis reservas»/«próxima
  // consulta» sin repos de por medio (persistencia en memoria del mock).
  // FASE DE CONEXIÓN — SWAP EJECUTADO (plan §2.1, 04/11): el default es la
  // fábrica `crearReservaRepo` («HTTP por defecto, MEDISYNC_DEMO=true
  // mantiene el mock» — patrón web `reservar_orden_view.dart:67`, commit
  // 071a83b); `reservas` sigue siendo la ÚNICA instancia compartida
  // portal+wizard. Los `?? …()` de los VMs/vistas móviles también caen a la
  // MISMA fábrica (única composición del `ReservaRepo` en todo el app: el
  // mock solo se instancia con `MEDISYNC_DEMO=true` o en tests, que inyectan
  // su repo por constructor).
  final ReservaRepo reservas =
      repositorioReservas ?? crearReservaRepo(sesion: sesion);
  // ÚNICA instancia del repo de CONSULTAS (Historia Clínica) del shell
  // (plan Móvil 7 §2.4/B1): la fábrica `crearConsultasRepo` con la MISMA
  // semántica de reservas — HTTP por default, `MEDISYNC_DEMO=true` el
  // mock demo — y la sesión alimenta al `TokenProviderSesion` del
  // `ApiClient`. La tab «Historia» la recibe por builder (la vista jamás
  // compone su fuente); comparto instancia aunque hoy solo consuma una
  // pantalla, por simetría de la casa con `reservas`. El seam
  // [repositorioConsultas] (tests) gana a la fábrica, como `reservas`.
  final ConsultasRepo consultasHistoria = repositorioConsultas ??
      crearConsultasRepo(sesion: sesion);
  // RN-08 (plan §4, tarea 9): el paciente de la sesión real alimenta los
  // VMs móviles; sin sesión (demo/tests) cae al `pacienteDemoId` de cada
  // VM. En modo HTTP el backend IGNORA `pacienteId` (el GET /api/reservas
  // resuelve al paciente autenticado por token): el parámetro solo alimenta
  // al demo/mock (alias del `ReservaRepoMock`) — en HTTP solo sobrevive por
  // consistencia de inyección.
  // LECTURA LAZY: el router se construye UNA vez pre-login (app.dart), así
  // que el `usuarioId` NO se captura acá (quedaría congelado en `null` tras
  // el login); cada builder lo lee al MONTAR su vista (portal y wizard).
  String? pacienteIdDelShell() => sesion?.sesion?.usuarioId;
  // M1.4 (plan Móvil 4 §2.1): la agenda del wizard es la CASCADA del repo
  // — `listarTurnosHabilitados`/`horariosDeTurno` del mock recalculan la
  // ocupación VIVA en cada selección (revisión F1), así que el adapter
  // `DisponibilidadDemo(ocupadasViva: …)` quedó absorbido y retirado.
  return ShellRoute(
    redirect: (context, state) => guardPortalPaciente(sesion: sesion),
    builder: (context, state, nav) {
      final destino = _destinoPaciente(state);
      // La tab «Reservar» queda activa también en la confirmación (§4.2):
      // la ruta nueva no está en la tab bar, así que mapea a la del wizard.
      final destinoTab = destino == RutaApp.pacienteReservaConfirmada
          ? RutaApp.pacienteReservarOrden
          : destino;
      return seleccionarShellPaciente(
        context,
        movil: esClienteMovil,
        seccionActual: _seccionPacienteDe(destinoTab),
        destinoActual: destinoTab,
        sesion: sesion,
        repositorioSesion: repositorioSesion,
        child: nav,
      );
    },
    routes: [
      for (final seccion in SeccionPaciente.values)
        GoRoute(
          path: seccion.ruta.path,
          name: seccion.ruta.name,
          builder: (context, state) => switch (seccion) {
            // El portal móvil toma /paciente (M5); la web queda intacta.
            SeccionPaciente.inicio => vistaInicioPaciente(
              movil: esClienteMovil,
              novedades: novedades,
              repositorioReservas: reservas,
              pacienteId: pacienteIdDelShell(),
            ),
            // Wizard «Reservar orden» (plan móvil 2 M4 + CU 2.2 web fase
            // HTTP): el switch por `esClienteMovil` es el ÚNICO selector
            // por ruta — móvil usa el repo compartido del shell (fase de
            // conexión: fábrica `crearReservaRepo`); la web queda la
            // pantalla en fase HTTP con SU fábrica ([sesion] alimenta el
            // `TokenProviderSesion` de la suya; `null` en tests →
            // `ErrorSesion` con banner).
            SeccionPaciente.reservarOrden when esClienteMovil =>
              ReservarOrdenMovilView(
                repositorio: reservas,
                pacienteId: pacienteIdDelShell(),
                // wizard→confirmación apila FUERA de la cota a propósito
                // (apilar:true): el back de la confirmación devuelve al
                // wizard CON SU ESTADO; los dos botones de la confirmación
                // son resets (goNamed) que normalizan el stack.
                alConfirmar: (datos) => abrirPantallaMovil(
                  context,
                  RutaApp.pacienteReservaConfirmada,
                  extra: datos,
                  apilar: true,
                ),
              ),
            SeccionPaciente.reservarOrden => ReservarOrdenView(sesion: sesion),
            // La Historia Clínica solo existe en móvil (plan móvil 3):
            // /paciente/historia-clinica monta la pantalla de la tab
            // "Historia"; en web no hay vista → sigue provisional.
            // Plan Móvil 6 §2.4: el builder pasa la ÚNICA instancia del
            // shell (`reservas`, L266) + el paciente de la sesión (RN-08) —
            // la sección RF-10 hidrata con ese repo SIN crear otro. La web
            // sigue `PaginaProvisional` (sin cambios).
            // TODO(plan móvil 7 §8.1): historia clínica en WEB — cuando la
            // cara web la pida, reusar la interface HTTP congelada acá
            // (vista/VM de escritorio propios; deuda declarada).
            SeccionPaciente.historiaClinica
                when esClienteMovil =>
              HistoriaClinicaMovilView(
                // Consultas RF-12/13/35: la ÚNICA instancia del shell
                // (consultasHistoria, plan Móvil 7 §2.4/B1 — la vista no
                // compone nada; sin sesión el guard de `ApiClient` corta
                // con `ErrorSesion` ANTES de la red, como en reservas).
                repositorio: consultasHistoria,
                repositorioReservas: reservas,
                pacienteId: pacienteIdDelShell(),
              ),
            // RF-05/RF-03: móvil usa su vista de una columna (misma lógica
            // que la web: `PerfilViewModel` + `CambiarPasswordView`).
            SeccionPaciente.perfil when esClienteMovil =>
              PerfilMovilView(sesion: sesion),
            SeccionPaciente.perfil => PerfilView(sesion: sesion),
            _ => PaginaProvisional(titulo: seccion.texto),
          },
        ),
      // Pantalla de novedades del paciente (tab móvil); no existía en
      // `SeccionPaciente` así que no había ruta en web. Mientras no haya
      // pantalla propia sigue `PaginaProvisional` (plan 3 la completa).
      GoRoute(
        path: RutaApp.pacienteNovedades.path,
        name: RutaApp.pacienteNovedades.name,
        builder: (context, state) =>
            const PaginaProvisional(titulo: 'Novedades'),
      ),
      // ¡Reserva Confirmada! (plan móvil 2 §2.5/M4 + CU 2.2 web): navega
      // CON datos (`state.extra`). El switch por `esClienteMovil` decide
      // la pantalla: móvil espera el paquete `DatosConfirmacionReserva`
      // del wizard (y redirige a la agenda si llega SIN datos, deep link
      // pegado como el mockup `location.replace`); la web recibe el MISMO
      // paquete y, sin datos, la vista misma muestra el aviso y el botón
      // de volver. La tab activa es «Reservar» vía el mapeo del shell de
      // arriba.
      GoRoute(
        path: RutaApp.pacienteReservaConfirmada.path,
        name: RutaApp.pacienteReservaConfirmada.name,
        redirect: (context, state) {
          if (!esClienteMovil) return null; // web: la vista maneja el deep-link
          final extra = state.extra;
          if (extra is! DatosConfirmacionReserva) {
            return RutaApp.pacienteReservarOrden.path;
          }
          return null; // Con datos, sigue a la confirmación.
        },
        builder: (context, state) => esClienteMovil
            ? ConfirmacionReservaMovilView(
                datos: state.extra! as DatosConfirmacionReserva,
              )
            : ConfirmacionReservaView(
                datos: state.extra is DatosConfirmacionReserva
                    ? state.extra! as DatosConfirmacionReserva
                    : null,
              ),
      ),
    ],
  );
}

/// [sesion] es la sesión iniciada del app (CU 1.1, single instancia en
/// memoria): alta de turno y emitir orden la usan como fuente del JWT. Puede
/// ser `null` en tests.
ShellRoute crearRutasFuncionario(
  NovedadesViewModel novedades,
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
  TurnoRepo? repositorioTurnos,
) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarFuncionario(
      seccionActual: SeccionFuncionario.values.firstWhere(
        (item) => item.ruta.name == state.topRoute?.name,
      ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.funcionarioPerfil.name),
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
    ),
    body: SafeArea(child: child),
  ),
  routes: [
    for (final seccion in SeccionFuncionario.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        builder: (context, state) => switch (seccion) {
          SeccionFuncionario.inicio => const InicioFuncionarioView(),
          SeccionFuncionario.suspenderTurno => SuspenderTurnoView(
            repo: repositorioTurnos,
            sesion: sesion,
          ),

          SeccionFuncionario.altaTurno => AltaTurnoView(
            repositorio: repositorioTurnos,
            sesion: sesion,
          ),

          SeccionFuncionario.habilitarTurno => HabilitarTurnoView(
            sesion: sesion,
          ),

          SeccionFuncionario.turnosConsultorio => TurnosConsultorioView(
            sesion: sesion,
          ),

          SeccionFuncionario.emitirOrden => EmitirOrdenView(sesion: sesion),

          SeccionFuncionario.novedades => NovedadesFuncionarioView(
            modelo: novedades,
            sesion: sesion,
          ),
          SeccionFuncionario.perfil => PerfilView(sesion: sesion),
        },
      ),
  ],
);

ShellRoute crearRutasMedico(
  NovedadesViewModel novedades,
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarMedico(
      seccionActual: SeccionMedico.values.firstWhere(
        (item) => item.ruta.name == state.topRoute?.name,
      ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.medicoPerfil.name),
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
    ),
    body: SafeArea(child: child),
  ),
  routes: [
    for (final seccion in SeccionMedico.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        builder: (context, state) => switch (seccion) {
          SeccionMedico.inicio => const InicioMedicoView(),
          SeccionMedico.registrarConsulta =>
            // La sesión del shell alimenta al `TokenProviderSesion` de la
            // fábrica (mismo patrón que `ListadoTurnosView` acá al lado).
            RegistrarConsultaMedicaView(sesion: sesion),
          SeccionMedico.otorgarPase => const OtorgarPaseView(),
          SeccionMedico.turnos => ListadoTurnosView(sesion: sesion),
          SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
          SeccionMedico.perfil => PerfilView(sesion: sesion),
        },
      ),
  ],
);

Future<void> _cerrarSesion(
  BuildContext context,
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
) async {
  ApiError? error;
  if (sesion?.sesion != null) {
    try {
      final repo =
          repositorioSesion ??
          SesionRepoHttp(
            api: ApiClient(tokenProvider: TokenProviderSesion(sesion!)),
          );
      await repo.cerrarSesion();
    } on ApiError catch (e) {
      error = e;
    }
  }

  sesion?.limpiar();
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.maybeOf(context);
  context.goNamed(RutaApp.inicio.name);
  if (error != null) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'Se cerró la sesión en este dispositivo, pero el servidor informó: '
          '${error.mensajeDeBackend}',
        ),
      ),
    );
  }
}
