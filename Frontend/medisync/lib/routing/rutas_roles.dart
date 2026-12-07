import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../domain/models/agenda.dart' show ReservaOrden;
// Fase HTTP / repos y fábrica del shell del paciente (flujos web + móvil).
import '../l10n/idioma_app.dart';
import '../data/repositories/consultas_repo.dart';
import '../data/repositories/crear_consultas_repo.dart';
import '../data/repositories/crear_reserva_repo.dart';
import '../data/repositories/datos_demo_paciente.dart';
import '../data/repositories/pase_repo.dart';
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
import '../ui/administrador/auditoria/auditoria_view.dart';
import '../ui/administrador/estadisticas/estadisticas_admin_view.dart';
import '../ui/administrador/inicio/inicio_admin_view.dart';
import '../ui/administrador/listado_consultorios/listado_consultorios_view.dart';
import '../ui/administrador/listado_especialidades/listado_especialidades_view.dart';
import '../ui/administrador/listado_usuarios/listado_usuarios_view.dart';
import '../ui/administrador/navegacion/admin_shell.dart';
import '../ui/administrador/navegacion/seccion_admin.dart';
import '../ui/administrador/novedades/novedades_admin_view.dart';
import '../ui/compartidas/cuenta/marco_cuenta.dart';
import '../ui/compartidas/cuenta/preferencias_view.dart';
import '../ui/compartidas/cuenta/seccion_cuenta.dart';
import '../ui/compartidas/cuenta/seguridad_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/compartidas/perfil/perfil_view.dart';
import '../ui/componentes/acciones_usuario.dart';
import '../ui/componentes/pagina_contenido.dart';
import '../ui/estilos/app_theme.dart';
import '../ui/componentes/panel/fondo_panel.dart';
import '../ui/funcionario/alta_turno/alta_turno_view.dart';
import '../ui/funcionario/emitir_orden/emitir_orden_view.dart';
import '../ui/funcionario/componentes/funcionario_shell.dart';
import '../ui/funcionario/componentes/navbar_funcionario.dart';
import '../ui/funcionario/habilitar_turno/habilitar_turno_view.dart';
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/funcionario/novedades/novedades_funcionario_view.dart';
import '../ui/funcionario/suspender_turno/suspender_turno_view.dart';
import '../ui/funcionario/turnos_consultorio/turnos_consultorio_view.dart';
import '../ui/medico/componentes/navbar_medico.dart';
import '../ui/medico/crear_consulta/crear_consulta_view.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/medico/novedades/novedades_medico_view.dart';
import '../ui/medico/otorgar_pase/otorgar_pase_view.dart';
import '../ui/medico/otorgar_pase/pases_consulta_view.dart';
import '../ui/medico/historia_clinica/historia_clinica_paciente_view.dart';
import '../data/repositories/historia_clinica_medico_repo.dart';
import '../ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import '../ui/medico/turnos/listado_turnos_view.dart';
import '../ui/medico/turnos/agenda_medica.dart';
import '../data/repositories/agenda_medica_repo.dart';
import '../ui/paciente/componentes/navbar_paciente.dart';
import '../ui/paciente/confirmacion_reserva/confirmacion_reserva_view.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import '../ui/paciente/movil/componentes/barra_navegacion_inferior.dart';
import '../ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import '../ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';
import '../ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import '../ui/paciente/movil/inicio/inicio_paciente_movil_view_model.dart';
import '../ui/paciente/movil/novedades/novedades_movil_view.dart';
import '../ui/paciente/movil/perfil/perfil_movil_view.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import '../ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import '../ui/paciente/movil/reservas/reservas_movil_view.dart';
import '../ui/paciente/movil/shell_paciente_movil.dart';
import '../ui/paciente/novedades/novedades_paciente_view.dart';
import '../ui/paciente/pases/mis_pases_view.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view_model.dart';
import '../ui/paciente/reservas/reservas_view.dart';
import '../ui/paciente/reservas/reservas_view_model.dart';
import '../domain/models/sesion.dart';
import '../data/repositories/accesos_historia_clinica_repo.dart';
import '../data/repositories/privacidad_repo.dart';
import '../ui/compartidas/privacidad/politica_privacidad.dart';
import 'navegacion_movil.dart';
import 'ruta_app.dart';

/// [sesion] es la sesión iniciada del app (CU 1.1): las pantallas que llaman
/// al backend la usan como fuente del JWT. Puede ser `null` en tests.
ShellRoute crearRutasAdmin(
  NovedadesViewModel novedades, {
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
}) => ShellRoute(
  redirect: (context, state) =>
      guardPortalPersonal(sesion: sesion, perfil: Perfil.ADMINISTRADOR),
  pageBuilder: (context, state, child) => NoTransitionPage<void>(
    key: state.pageKey,
    child: AdminShell(
      seccionActual: SeccionAdmin.values.firstWhere(
        (seccion) => seccion.ruta.name == state.topRoute?.name,
      ),
      sesion: sesion,
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
      child: child,
    ),
  ),
  routes: [
    for (final seccion in SeccionAdmin.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: _vistaAdmin(context, seccion, novedades, sesion),
        ),
      ),
  ],
);

Widget _vistaAdmin(
  BuildContext context,
  SeccionAdmin seccion,
  NovedadesViewModel novedades,
  SesionActual? sesion,
) => switch (seccion) {
  SeccionAdmin.inicio => InicioAdminView(sesion: sesion),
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
  SeccionAdmin.auditoria => AuditoriaView(sesion: sesion),
  SeccionAdmin.perfil ||
  SeccionAdmin.preferencias ||
  SeccionAdmin.seguridad => _vistaCuenta(
    context,
    seccion.cuenta!,
    ruta: (cuenta) => SeccionAdmin.deCuenta(cuenta).ruta,
    sesion: sesion,
  ),
  SeccionAdmin.novedades => NovedadesAdminView(modelo: novedades),
};

/// Pestañas del tab bar inferior del shell móvil del paciente (F2):
/// Inicio / Reservas / Historia / Novedades. La ruta de novedades no existe
/// en `SeccionPaciente` (barra de escritorio) y apunta a la pantalla de
/// novedades; mientras no hay una pantalla propia del paciente queda en
/// `PaginaProvisional` (los planes 1–3 la completan).
///
/// Plan móvil 10 (ETA 2): la 2ª pestaña pasa de «Reservar»
/// (`pacienteReservarOrden`) a «Reservas» (`pacienteReservas`, el listado
/// RF-10/11 a página completa) — crear reserva deja de ser la regla y pasa
/// a ser la excepción. El icono `Icons.calendar_month` conserva el
/// lenguaje visual de la pestaña que reemplaza. El wizard NO muere: la
/// ruta `/paciente/reservar-orden` sigue existiendo como pantalla apilada
/// del shell (la FAB de la ETA 3 y el atajo del portal la abren; aquí
/// simplemente ya nadie la muestra como tab).
List<DestinoTabMovil> get _destinosTabPaciente => [
  DestinoTabMovil(
    etiqueta: textosActuales.publicaInicio,
    icono: Icons.home,
    ruta: RutaApp.paciente,
  ),
  DestinoTabMovil(
    etiqueta: textosActuales.pacReservas,
    icono: Icons.calendar_month,
    ruta: RutaApp.pacienteReservas,
  ),
  DestinoTabMovil(
    etiqueta: textosActuales.pacTabHistoria,
    icono: Icons.assignment,
    ruta: RutaApp.pacienteHistoriaClinica,
  ),
  DestinoTabMovil(
    etiqueta: textosActuales.novedadesTitulo,
    icono: Icons.campaign,
    ruta: RutaApp.pacienteNovedades,
  ),
  // «Mi perfil» ya no es pestaña: se abre desde el menú del avatar de la
  // cabecera (como en la web).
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
  // Pestaña «Reservas» (plan móvil 10, ETA 2): en móvil es la tab nueva;
  // en escritorio resalta «Reservas» del navbar (la ruta nueva es SOLO
  // móvil — la web redirige a `pacienteReservasVigentes`).
  RutaApp.pacienteReservas => SeccionPaciente.reservasVigentes,
  // En WEB el wizard y su confirmación son la sección «Reservar orden» de la
  // barra. En MÓVIL no llegan acá con su ruta: el builder los mapea antes a
  // la pestaña «Reservas» (`destinoTab`), porque ahí el wizard ya no es
  // pestaña (ETA 2).
  RutaApp.pacienteReservarOrden => SeccionPaciente.reservarOrden,
  RutaApp.pacienteReservaConfirmada => SeccionPaciente.reservarOrden,
  RutaApp.pacienteHistoriaClinica => SeccionPaciente.historiaClinica,
  RutaApp.pacienteReservasVigentes => SeccionPaciente.reservasVigentes,
  RutaApp.pacientePerfil => SeccionPaciente.perfil,
  RutaApp.pacientePreferencias => SeccionPaciente.preferencias,
  RutaApp.pacienteSeguridad => SeccionPaciente.seguridad,
  RutaApp.pacientePases => SeccionPaciente.pases,
  RutaApp.pacienteNovedades => SeccionPaciente.novedades,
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
///   En la pestaña «Reservas» arma además el FAB extendido «Crear nueva
///   reserva» (plan móvil 10, ETA 3, slot
///   [ShellPacienteMovil.floatingActionButton]); en el resto de las
///   pestañas y en web no hay FAB.
/// - escritorio → el Scaffold con `NavbarPaciente`; el cierre de sesión
///   (fase HTTP) usa [repositorioSesion] como seam (igual que `_cerrarSesion`
///   de los demás shells).
///
/// ## [destinoActual] (mapeado) vs. [destinoReal] (sin mapear)
/// [destinoActual] es el destino ya MAPEADO por el builder del shell: el
/// wizard y la confirmación llegan como `pacienteReservas` (ambas rutas
/// resaltan la pestaña, plan móvil 10 ETA 2) — con él se decide la
/// CABECERA («Mis reservas» sobre wizard/confirmación es intencional: el
/// wizard es pantalla apilada y no reemplaza la cabecera de la tab
/// debajo) y la pestaña activa de la barra. [destinoReal] es el destino
/// SIN mapear — la ruta que está REALMENTE encima del stack — y es el que
/// gobierna el FAB: si el wizard (o la confirmación) están encima, la
/// pantalla visible NO es la pestaña y el FAB no se arma (fix del defecto
/// de la ETA 3: el FAB seguía visible sobre el wizard apilado). `null`
/// (default) cae a [destinoActual] — solo hay pantalla real ≠ tab cuando
/// el builder mapea.
Widget seleccionarShellPaciente(
  BuildContext context, {
  required bool movil,
  required Widget child,
  SeccionPaciente? seccionActual,
  RutaApp? destinoActual,
  RutaApp? destinoReal,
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
    // Preferencias y Seguridad (área de la cuenta): mismo patrón que el
    // perfil, el título va en la cabecera y la vista no lo repite.
    final esPreferencias = destinoFinal == RutaApp.pacientePreferencias;
    final esSeguridad = destinoFinal == RutaApp.pacienteSeguridad;
    // Encabezado de la pestaña «Reservas» (plan móvil 10, ETA 2): mismo
    // patrón que Historia/perfil — el shell repite el título y la vista
    // NO trae cabecera propia. También es el encabezado que se ve en el
    // wizard y la confirmación (mapeo `destinoTab` del builder: ambas
    // rutas resaltan «Reservas»; el wizard es pantalla apilada y no
    // reemplaza la cabecera de la tab debajo).
    final esReservas = destinoFinal == RutaApp.pacienteReservas;
    final esNovedades = destinoFinal == RutaApp.pacienteNovedades;
    final esPases = destinoFinal == RutaApp.pacientePases;
    // FAB extendido «Crear nueva reserva» (plan móvil 10, ETA 3, §5
    // decisión 2): SOLO en la pestaña Reservas y SOLO en cliente móvil —
    // en cualquier otra pestaña y en web NO hay FAB. La condición usa la
    // RUTA REAL de encima del stack ([destinoReal], fix del defecto en
    // dispositivo: con el mapeo del builder el wizard y la confirmación
    // también caen en `pacienteReservas` y el FAB seguía visible sobre
    // ellos; la ruta real apilada no es la pestaña ⇒ sin FAB). El
    // `onPressed` apila el wizard con
    // `abrirPantallaMovil(..., apilar: true)` (F1): desde una tab la pila
    // visible ya es `[Inicio, Reservas]` = cota 2, un abrir normal haría
    // pushReplacement MATANDO la pestaña; con `apilar: true` la pila queda
    // `[Inicio, Reservas, Wizard]` y el back devuelve a la pestaña con su
    // estado de filtros/solapa (riesgo nº1 del plan, congelado por test en
    // `navegacion_movil_test.dart`).
    // Estilo 100% con tokens de `AppTheme` (regla 2 de AGENTS.md).
    final pantallaRealEncima = destinoReal ?? destinoFinal;
    Widget? accionFlotante;
    if (esReservas && pantallaRealEncima == RutaApp.pacienteReservas) {
      accionFlotante = FloatingActionButton.extended(
        key: const Key('reservas-fab-crear'),
        tooltip: textosActuales.pacCrearNuevaReserva,
        backgroundColor: AppTheme.paleta(context).primario,
        foregroundColor: AppTheme.paleta(context).superficie,
        elevation: AppTheme.elevacionAccionFlotante,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioAccionFlotante),
        ),
        extendedPadding: AppTheme.paddingAccionFlotante,
        icon: const Icon(Icons.add),
        label: Text(
          textosActuales.pacCrearNuevaReserva,
          style: AppTheme.textoAccionFlotante,
        ),
        onPressed: () => abrirPantallaMovil(
          context,
          RutaApp.pacienteReservarOrden,
          apilar: true,
        ),
      );
    }
    final shell = ShellPacienteMovil(
      destinosTab: _destinosTabPaciente,
      seccionActual: seccion ?? SeccionPaciente.inicio,
      // destinoFinal prevalece sobre la sección (rutas sin sección,
      // como novedades, también marcan su pestaña).
      destinoActual: destinoFinal,
      // FAB extendido de la pestaña Reservas (ETA 3); null en el resto.
      floatingActionButton: accionFlotante,
      // Encabezado del portal: solo en la ruta de inicio (M5.4).
      eyebrow: esPortal ? textosActuales.pacPortal : null,
      saludo: esPortal ? saludoPacienteDe(sesion) : null,
      titulo: esHistoria
          ? textosActuales.pacHistoriaClinica
          : esPerfil
          ? textosActuales.perfilTitulo
          : esPreferencias
          ? context.textos.preferenciasTitulo
          : esSeguridad
          ? SeguridadView.titulo
          : esReservas
          ? textosActuales.pacMisReservas
          : esNovedades
          ? textosActuales.novedadesTitulo
          : esPases
          ? MisPasesView.titulo
          : null,
      subtitulo: esHistoria
          ? textosActuales.pacHistoriaClinicaDescripcion
          : esPerfil
          ? textosActuales.pacPerfilDescripcion
          : esPreferencias
          ? context.textos.preferenciasDescripcion
          : esSeguridad
          ? SeguridadView.descripcion
          : esReservas
          ? textosActuales.pacMisReservasDescripcion
          : esNovedades
          ? textosActuales.pacNovedadesDescripcion
          : esPases
          ? textosActuales.pacPasesDescripcionCorta
          : null,
      sesion: sesion,
      // Se apilan sobre Inicio (como las pestañas): el back vuelve a Inicio.
      onAbrirCuenta: (cuenta) =>
          irATabMovil(context, SeccionPaciente.deCuenta(cuenta).ruta),
      // Mismo cierre real que la web (backend + `SesionActual.limpiar`); en
      // móvil se vuelve al login propio.
      onCerrarSesion: () => _cerrarSesion(
        context,
        sesion,
        repositorioSesion,
        destino: RutaApp.iniciarSesion,
      ),
      child: child,
    );
    return shell;
  }
  // Escritorio: mismo marco que los paneles de administrador y funcionario.
  final marco = MarcoPanel(
    appBar: NavbarPaciente(
      seccionActual: seccionActual ?? SeccionPaciente.inicio,
      nombreUsuario: nombreParaBarra(sesion, NavbarPaciente.nombrePorDefecto),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onAbrirCuenta: (cuenta) =>
          context.goNamed(SeccionPaciente.deCuenta(cuenta).ruta.name),
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
      sesion: sesion,
    ),
    child: child,
  );
  return marco;
}

/// Vista de INICIO del paciente por plataforma (plan móvil 0 §5.2). Se
/// extrae a helper para poder probar ambos caminos en host (`esClienteMovil`
/// es constante); el runtime la llama con la constante. [repositorioReservas]
/// es el repo de reservas COMPARTIDO con el wizard (fase de conexión: el
/// shell lo crea con `crearReservaRepo`, §2.1), para que lo reservado
/// aparezca en el portal. [pacienteId] (RN-08) es el usuario de la sesión
/// real; null → identidad demo (`pacienteDemoId`) como siempre.
/// [modeloPortal] es el VM COMPARTIDO del shell y ambas plataformas lo
/// reciben para mantener el resumen sincronizado tras crear una reserva.
Widget vistaInicioPaciente({
  required bool movil,
  required NovedadesViewModel novedades,
  ReservaRepo? repositorioReservas,
  String? pacienteId,
  InicioPacienteMovilViewModel? modeloPortal,
  ConsultasRepo? repositorioConsultas,
  PasesPacienteRepo? repositorioPases,
}) => movil
    ? InicioPacienteMovilView(
        novedades: novedades,
        repositorio: repositorioReservas,
        modelo: modeloPortal,
        // Indicador «Pases vigentes».
        repositorioPases: repositorioPases,
        pacienteId: pacienteId,
        // Total de consultas realizadas del resumen (como la web).
        repositorioConsultas: repositorioConsultas,
      )
    // RF-10 web (M5): el portal de escritorio se hidrata con el MISMO VM
    // del portal (semántica D8 del plan web: resumen con la segmentación
    // del móvil, ApiError degrada a estado vacío). D10-portal: el VM llega
    // COMPARTIDO del shell (vida del router) — el regreso a /paciente NO
    // reconsulta la tarjeta. Sin TODO: el listado completo vive en la
    // pestaña «Reservas» (CTA de la tarjeta).
    : InicioPacienteView(
        modelo: modeloPortal!,
        novedades: novedades,
        repositorioConsultas: repositorioConsultas,
        pacienteId: pacienteId,
        repositorioPases: repositorioPases,
      );

/// Vista del paciente por sección y plataforma (RF-10 web, plan M4):
/// switch de las pestañas del shell EXTRAÍDO del builder de
/// `crearRutasPaciente` a helper público por la MISMA razón que
/// [vistaInicioPaciente] — `esClienteMovil` es `const` (en el host de
/// pruebas da móvil), así que los tests de escritorio llaman esta función
/// con `movil: false` fijo para cubrir el camino web.
///
/// Recibe los repos COMPARTIDOS del shell (`reservas` como única instancia
/// del shell, `consultasHistoria` igual), los VMs COMPARTIDOS del shell
/// (`modeloReservas` para la pestaña «Reservas» y `modeloPortal` para la
/// tarjeta «Próxima consulta» del inicio de escritorio — ambos D10/D10-por-
/// tal: única instancia con vida del router) y el paciente de la sesión
/// (RN-08). [context] lo necesitan las ramas que navegan (el wizard móvil
/// al confirmar).
Widget vistaDeSeccionPaciente(
  BuildContext context, {
  required SeccionPaciente seccion,
  required bool movil,
  required NovedadesViewModel novedades,
  required ReservaRepo reservas,
  required ReservasViewModel modeloReservas,
  required InicioPacienteMovilViewModel modeloPortal,
  required ConsultasRepo consultasHistoria,
  SesionActual? sesion,
  required String? pacienteId,
  PasesPacienteRepo? pases,
}) => switch (seccion) {
  // El portal móvil toma /paciente (M5); la web se hidrata con el mismo
  // VM del portal (M5, plan web). D10-portal: el VM de la tarjeta llega
  // COMPARTIDO del shell (en móvil el portal monta el SUYO, este queda
  // sin montar — construcción gratuita, 0 consultas).
  SeccionPaciente.inicio => vistaInicioPaciente(
    movil: movil,
    novedades: novedades,
    repositorioReservas: reservas,
    pacienteId: pacienteId,
    modeloPortal: modeloPortal,
    repositorioConsultas: consultasHistoria,
    repositorioPases: pases,
  ),
  // Wizard «Reservar orden» (plan móvil 2 M4 + CU 2.2 web fase HTTP): el
  // switch por [movil] es el ÚNICO selector por ruta — móvil usa el repo
  // compartido del shell (fase de conexión: fábrica `crearReservaRepo`);
  // la web queda la pantalla en fase HTTP con SU fábrica ([sesion]
  // alimenta el `TokenProviderSesion` de la suya; `null` en tests →
  // `ErrorSesion` con banner).
  SeccionPaciente.reservarOrden when movil => ReservarOrdenMovilView(
    repositorio: reservas,
    pacienteId: pacienteId,
    alCrearReserva: modeloPortal.refrescar,
    // Aviso de pase de la especialidad elegida (RN-02).
    repositorioPases: pases,
    // wizard→confirmación apila FUERA de la cota a propósito (apilar:true):
    // el back de la confirmación devuelve al wizard CON SU ESTADO; los dos
    // botones de la confirmación son resets (goNamed) que normalizan el
    // stack. (traído de Frontend: fachada del botón atrás móvil)
    alConfirmar: (datos) => abrirPantallaMovil(
      context,
      RutaApp.pacienteReservaConfirmada,
      extra: datos,
      apilar: true,
    ),
  ),
  SeccionPaciente.reservarOrden => ReservarOrdenView(
    sesion: sesion,
    repositorioPases: pases,
    alCrearReserva: () async {
      await Future.wait([modeloReservas.refrescar(), modeloPortal.refrescar()]);
    },
  ),
  // Novedades (RF-06): en móvil la pestaña con la cartelera completa; en
  // web la sección de la barra superior con la grilla de tarjetas (ya no
  // van en el inicio). Ambas con el modelo COMPARTIDO de la app.
  SeccionPaciente.novedades when movil => NovedadesMovilView(modelo: novedades),
  SeccionPaciente.novedades => NovedadesPacienteView(modelo: novedades),
  // «Mis pases» (web y móvil): pases otorgados y su vencimiento (RN-02).
  SeccionPaciente.pases => MisPasesView(
    repositorio: pases ?? crearPasesPacienteRepo(sesion),
    movil: movil,
  ),
  // Historia Clínica en web y móvil comparte el repo HTTP del shell y la
  // misma funcionalidad; web agrega encabezado propio (unificación traída
  // de Frontend: `vistaHistoriaClinicaPaciente` — resuelve la deuda
  // TODO(plan móvil 7 §8.1) de la historia clínica en WEB). El builder pasa
  // la ÚNICA instancia del shell (`consultasHistoria` — Consultas
  // RF-12/13/35 — y `reservas`) + el paciente de la sesión (RN-08).
  SeccionPaciente.historiaClinica => vistaHistoriaClinicaPaciente(
    movil: movil,
    repositorio: consultasHistoria,
    pacienteId: pacienteId,
    sesion: sesion,
  ),
  // Área de la cuenta (menú del avatar): Mi perfil (RF-05), Preferencias y
  // Seguridad (RF-03 + verificación en dos pasos). Móvil usa sus vistas de
  // una columna y la navegación entre ellas va arriba.
  SeccionPaciente.perfil ||
  SeccionPaciente.preferencias ||
  SeccionPaciente.seguridad => _vistaCuenta(
    context,
    seccion.cuenta!,
    ruta: (cuenta) => SeccionPaciente.deCuenta(cuenta).ruta,
    sesion: sesion,
    movil: movil,
  ),
  // RF-10 web (M4, plan web): `/paciente/reservas-vigentes` deja de caer
  // en `PaginaProvisional` en ESCRITORIO y monta la vista real con la
  // única instancia compartida del repo del shell y el paciente de la
  // sesión (RN-08). En MÓVIL cae al default (la cara móvil vive en la
  // hoja «Mis reservas» del portal; esta pestaña es del navbar web).
  // D10: el VM de la pestaña llega COMPARTIDO del shell (vida del
  // router): el regreso a «Reservas» remonta la vista con el MISMO VM y
  // NO reconsultan el historial (0 llamadas — `montar()` ya servido).
  SeccionPaciente.reservasVigentes when !movil => ReservasView(
    modelo: modeloReservas,
  ),
  // Igual que todos los routers: áreas sin pantalla quedan provisionales
  // (novedades-web, reservas-vigentes en móvil).
  _ => PaginaProvisional(titulo: seccion.texto),
};

/// Pantalla [cuenta] del área de la cuenta (Mi perfil, Preferencias o
/// Seguridad) dentro de su marco, con la navegación entre las tres. [ruta]
/// da la ruta de cada pantalla en el rol. En móvil (paciente) cada pantalla
/// se apila sobre Inicio, como las pestañas.
Widget _vistaCuenta(
  BuildContext context,
  SeccionCuenta cuenta, {
  required RutaApp Function(SeccionCuenta cuenta) ruta,
  SesionActual? sesion,
  bool movil = false,
}) => MarcoCuenta(
  actual: cuenta,
  onSeleccionar: (destino) => movil
      ? irATabMovil(context, ruta(destino))
      : context.goNamed(ruta(destino).name),
  child: switch (cuenta) {
    SeccionCuenta.perfil when movil => PerfilMovilView(sesion: sesion),
    SeccionCuenta.perfil => PerfilView(sesion: sesion),
    SeccionCuenta.preferencias => PreferenciasView(
      sesion: sesion,
      movil: movil,
    ),
    SeccionCuenta.seguridad => SeguridadView(sesion: sesion, movil: movil),
  },
);

/// Repo HTTP de los pases del paciente con el JWT de [sesion].
PasesPacienteRepo crearPasesPacienteRepo(SesionActual? sesion) =>
    PasesPacienteRepoHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );

Widget vistaHistoriaClinicaPaciente({
  required bool movil,
  ConsultasRepo? repositorio,
  String? pacienteId,
  SesionActual? sesion,
}) => HistoriaClinicaMovilView(
  repositorio: repositorio,
  pacienteId: pacienteId,
  mostrarEncabezadoPagina: !movil,
  // Quién vio la historia (V19); sin sesión real (demo/tests) no se muestra.
  repositorioAccesos: crearAccesosHistoriaClinicaRepository(sesion),
);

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
///   * WEB con `SesionActual` vacía → `/` (portal público, donde está el
///     pop-up de inicio de sesión). Pasa sobre todo al recargar la página:
///     la sesión vive en memoria y se pierde, y sin este guard el portal del
///     paciente quedaba abierto con todas sus consultas fallando.
///   * sesión de otro perfil (móvil o web) → `/` (portal público).
String? guardPortalPaciente({
  required SesionActual? sesion,
  bool clienteMovil = esClienteMovil,
}) {
  if (sesion == null) return null; // modo demo/test
  final sesionIniciada = sesion.sesion;
  if (sesionIniciada == null) {
    return clienteMovil ? RutaApp.iniciarSesion.path : RutaApp.inicio.path;
  }
  if (sesionIniciada.perfil != Perfil.PACIENTE) return RutaApp.inicio.path;
  return null;
}

/// Guard de los portales del personal (administrador, funcionario y médico)
/// en la WEB: sin sesión iniciada o con otro perfil → `/` (portal público,
/// donde está el pop-up de inicio de sesión). Pasa sobre todo al recargar
/// la página: la sesión vive en memoria y se pierde, y el panel quedaba
/// abierto con todas sus consultas fallando.
///
/// Sin [sesion] (modo demo y tests) no redirige. En el cliente MÓVIL
/// tampoco: la app móvil es del paciente y no navega a estos portales.
String? guardPortalPersonal({
  required SesionActual? sesion,
  required Perfil perfil,
  bool clienteMovil = esClienteMovil,
}) {
  if (clienteMovil || sesion == null) return null;
  if (sesion.sesion?.perfil != perfil) return RutaApp.inicio.path;
  return null;
}

/// Redirect de la ruta de la pestaña «Reservas» (plan móvil 10, ETA 2):
/// la pestaña nueva es EXCLUSIVA del cliente móvil. En ESCRITORIO
/// `/paciente/reservas` aterriza en la pestaña web de siempre
/// (`pacienteReservasVigentes` — `ReservasView` con el VM D10 del shell y
/// su navbar «Reservas»): sin pantalla nueva para la web, cero cambios
/// upstream. Función PURA y testeable (los tests pueden fijar
/// `clienteMovil` contra la constante `esClienteMovil`, igual que
/// `guardPortalPaciente`): `null` ⇒ móvil, la ruta sigue a su builder.
String? redirectReservasPaciente({required bool clienteMovil}) =>
    clienteMovil ? null : RutaApp.pacienteReservasVigentes.path;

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
  // Pases del paciente («Mis pases» y aviso de pase del wizard); los tests
  // inyectan su fake, el app real usa el HTTP con la sesión.
  PasesPacienteRepo? repositorioPases,
  // Política de privacidad (Ley 18.331): los tests inyectan su fake; el app
  // real lo arma con la sesión al entrar al portal.
  PrivacidadRepo? repositorioPrivacidad,
}) {
  final PasesPacienteRepo pases =
      repositorioPases ?? crearPasesPacienteRepo(sesion);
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
  final ConsultasRepo consultasHistoria =
      repositorioConsultas ?? crearConsultasRepo(sesion: sesion);
  // RN-08 (plan §4, tarea 9): el paciente de la sesión real alimenta los
  // VMs móviles; sin sesión (demo/tests) cae al `pacienteDemoId` de cada
  // VM. En modo HTTP el backend IGNORA `pacienteId` (el GET /api/reservas
  // resuelve al paciente autenticado por token): el parámetro solo alimenta
  // al demo/mock (alias del `ReservaRepoMock`) — en HTTP solo sobrevive por
  // consistencia de inyección.
  // El wizard lee el usuario al montar. El modelo del inicio vive con el
  // router y conserva el id capturado al construir; en HTTP el backend
  // resuelve al paciente por token e ignora ese parámetro.
  String? pacienteIdDelShell() => sesion?.sesion?.usuarioId;
  // D10 — VM de la pestaña «Reservas» COMPARTIDO del shell: única
  // instancia con vida del router (exactamente como el repo `reservas` y
  // el `NovedadesViewModel` que este shell ya comparte), armado con el
  // MISMO repo y el paciente del shell (RN-08). La CONSTRUCCIÓN es
  // gratuita (el VM no consulta en el constructor): solo la vista web
  // `ReservasView` lo monta (`montar()` en su `initState`) — en MÓVIL la
  // pestaña cae en `PaginaProvisional` y NADIE lo monta, cero consultas
  // extra del portal. Con el VM compartido, regresar a «Reservas»
  // remonta la vista SIN reconsultar el historial (0 llamadas; el
  // refresco queda en manos de solapa/filtros/limpiar/reintentar).
  // Matiz RN-08 (LECTURA ÚNICA): el router se construye UNA vez
  // pre-login, así que el `usuarioId` queda capturado AL CONSTRUIR — en
  // demo/tests es `null` → identidad demo; en HTTP el backend IGNORA
  // `pacienteId` (resuelve al paciente por token) y el congelamiento no
  // cambia la semántica de la consulta.
  final ReservasViewModel modeloReservas = ReservasViewModel(
    repositorio: reservas,
    pacienteId: pacienteIdDelShell() ?? pacienteDemoId,
  );
  // D10-portal — VM del inicio compartido del shell: única instancia de
  // `InicioPacienteMovilViewModel` con vida del router, armado con el
  // MISMO repo `reservas`, el modelo de novedades y el paciente del shell.
  // La CONSTRUCCIÓN es gratuita (el VM no consulta en el constructor).
  // Ambas plataformas lo reciben y la reserva exitosa lo refresca. Los datos
  // del inicio y de la pestaña «Reservas» NO comparten almacenamiento: el
  // inicio usa ESTE VM
  // (`obtenerReservasPaciente`, corte D8) y la pestaña usa
  // `modeloReservas` (`historialReservasPaciente`, composición D2/D3) —
  // comparten SOLO la instancia del repo (una única puerta HTTP). La
  // extracción del VM fuera de `movil/` sigue siendo la deuda §9.3.
  final InicioPacienteMovilViewModel modeloPortal =
      InicioPacienteMovilViewModel(
        repositorio: reservas,
        novedades: novedades,
        pacienteId: pacienteIdDelShell() ?? pacienteDemoId,
      );
  // Los dos VM viven con el router, no con la sesión: cuando se cierra o se
  // inicia sesión vuelven a su estado inicial, para que el siguiente usuario
  // no vea los datos (ni el error) de la sesión anterior.
  sesion?.alCambiarDeSesion(() {
    modeloReservas.reiniciar();
    modeloPortal.reiniciar();
  });
  // M1.4 (plan Móvil 4 §2.1): la agenda del wizard es la CASCADA del repo
  // — `listarTurnosHabilitados`/`horariosDeTurno` del mock recalculan la
  // ocupación VIVA en cada selección (revisión F1), así que el adapter
  // `DisponibilidadDemo(ocupadasViva: …)` quedó absorbido y retirado.
  return ShellRoute(
    redirect: (context, state) => guardPortalPaciente(sesion: sesion),
    builder: (context, state, nav) {
      final destino = _destinoPaciente(state);
      // Plan móvil 10 (ETA 2): la pestaña activa del wizard y la
      // confirmación pasa de «Reservar» a «Reservas» — el wizard ya no es
      // tab (su ruta sigue viva como pantalla apilada) y ambas rutas
      // resaltan la nueva pestaña del listado. La ruta nueva no está en
      // `SeccionPaciente`, así que mapea a la de «Reservas» vía
      // `_seccionPacienteDe`.
      // SOLO móvil: en web el wizard es su propia sección de la barra
      // («Reservar orden»), así que no se mapea.
      final destinoTab =
          esClienteMovil &&
              (destino == RutaApp.pacienteReservaConfirmada ||
                  destino == RutaApp.pacienteReservarOrden)
          ? RutaApp.pacienteReservas
          : destino;
      // Un paciente con cuenta anterior a la política vigente la acepta antes
      // de usar el portal; la clave reinicia la consulta si cambia de cuenta.
      return AvisoPoliticaPrivacidad(
        key: ValueKey('privacidad-${sesion?.sesion?.usuarioId}'),
        sesion: sesion,
        repositorio: repositorioPrivacidad,
        alCerrarSesion: () => _cerrarSesion(
          context,
          sesion,
          repositorioSesion,
          destino: esClienteMovil ? RutaApp.iniciarSesion : RutaApp.inicio,
        ),
        child: seleccionarShellPaciente(
          context,
          movil: esClienteMovil,
          seccionActual: _seccionPacienteDe(destinoTab),
          // destinoTab (mapeado) decide cabecera/pestaña activa; el destino
          // SIN mapear gobierna el FAB (con el wizard o la confirmación
          // encima del stack la pantalla real NO es la pestaña).
          destinoActual: destinoTab,
          destinoReal: destino,
          sesion: sesion,
          repositorioSesion: repositorioSesion,
          child: nav,
        ),
      );
    },
    routes: [
      for (final seccion in SeccionPaciente.values)
        GoRoute(
          path: seccion.ruta.path,
          name: seccion.ruta.name,
          // El switch de vistas vive en el helper público
          // `vistaDeSeccionPaciente` (RF-10 web M4): los tests de escritorio
          // lo llaman con `movil: false` porque en el host `esClienteMovil`
          // es const móvil.
          builder: (context, state) => vistaDeSeccionPaciente(
            context,
            seccion: seccion,
            movil: esClienteMovil,
            novedades: novedades,
            reservas: reservas,
            modeloReservas: modeloReservas,
            modeloPortal: modeloPortal,
            consultasHistoria: consultasHistoria,
            sesion: sesion,
            pacienteId: pacienteIdDelShell(),
            pases: pases,
          ),
        ),
      // Pestaña móvil «Reservas» (plan móvil 10, ETA 2): el listado
      // RF-10/11 a página completa — la 2ª pestaña del tab bar deja de ser
      // el wizard (que queda como pantalla apilada en
      // `/paciente/reservar-orden`, ruta INTACTA: el deep-link de la
      // confirmación y el atajo del portal dependen de ella). Patrón de la
      // ruta de confirmación de abajo:
      // - MÓVIL monta `ReservasMovilView` con el repo COMPARTIDO del shell
      //   (`reservas`) y el paciente de la sesión (RN-08, lectura lazy
      //   igual que portal/wizard).
      // - WEB `redirect` a `pacienteReservasVigentes` (la pestaña nueva es
      //   SOLO móvil; la cara escritorio del listado sigue siendo
      //   `ReservasView` con el VM D10 y su navbar «Reservas») — el
      //   builder de abajo nunca corre en web.
      GoRoute(
        path: RutaApp.pacienteReservas.path,
        name: RutaApp.pacienteReservas.name,
        redirect: (context, state) =>
            redirectReservasPaciente(clienteMovil: esClienteMovil),
        builder: (context, state) => ReservasMovilView(
          repositorio: reservas,
          pacienteId: pacienteIdDelShell(),
        ),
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
  redirect: (context, state) =>
      guardPortalPersonal(sesion: sesion, perfil: Perfil.FUNCIONARIO),
  builder: (context, state, child) => FuncionarioShell(
    seccionActual: SeccionFuncionario.values.firstWhere(
      (item) => item.ruta.name == state.topRoute?.name,
    ),
    sesion: sesion,
    onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
    child: child,
  ),
  routes: [
    for (final seccion in SeccionFuncionario.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        builder: (context, state) => switch (seccion) {
          SeccionFuncionario.inicio => InicioFuncionarioView(
            repositorioTurnos: repositorioTurnos,
            sesion: sesion,
          ),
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
          SeccionFuncionario.perfil ||
          SeccionFuncionario.preferencias ||
          SeccionFuncionario.seguridad => _vistaCuenta(
            context,
            seccion.cuenta!,
            ruta: (cuenta) => SeccionFuncionario.deCuenta(cuenta).ruta,
            sesion: sesion,
          ),
        },
      ),
  ],
);

ShellRoute crearRutasMedico(
  NovedadesViewModel novedades,
  SesionActual? sesion,
  SesionRepo? repositorioSesion, {
  AgendaMedica? agendaMedica,
}) {
  final api = ApiClient(
    tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
  );
  final agenda =
      agendaMedica ??
      AgendaMedica(
        repositorio: AgendaMedicaRepositoryHttp(api),
        repositorioParaConsulta: ReservasParaConsultaRepositoryHttp(api),
        repositorioRealizadas: ConsultasRealizadasRepositoryHttp(api),
        repositorioPases: PaseRepositoryHttp(api),
      );
  return ShellRoute(
    redirect: (context, state) =>
        guardPortalPersonal(sesion: sesion, perfil: Perfil.MEDICO),
    // Mismo marco que los paneles de administrador y funcionario.
    builder: (context, state, child) => MarcoPanel(
      appBar: NavbarMedico(
        nombreUsuario: nombreParaBarra(sesion, NavbarMedico.nombrePorDefecto),
        seccionActual: state.uri.path.startsWith(RutaApp.medicoOtorgarPase.path)
            ? SeccionMedico.otorgarPase
            // La historia del paciente marca la sección desde la que se abrió.
            : state.uri.path.startsWith(_prefijoHistoriaPaciente)
            ? (state.uri.queryParameters['desde'] == _desdeCrearConsulta
                  ? SeccionMedico.crearConsulta
                  : SeccionMedico.turnos)
            : state.uri.path.startsWith(RutaApp.medicoCrearConsulta.path)
            ? SeccionMedico.crearConsulta
            : state.uri.path.startsWith(RutaApp.medicoTurnos.path)
            ? SeccionMedico.turnos
            : SeccionMedico.values.firstWhere(
                (item) => item.ruta.name == state.topRoute?.name,
                orElse: () => SeccionMedico.inicio,
              ),
        onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
        onAbrirCuenta: (cuenta) =>
            context.goNamed(SeccionMedico.deCuenta(cuenta).ruta.name),
        onCerrarSesion: () async {
          agenda.limpiar();
          await _cerrarSesion(context, sesion, repositorioSesion);
        },
        sesion: sesion,
      ),
      child: child,
    ),
    routes: [
      // Rutas anteriores: la consulta ya no se abre desde «Mis turnos».
      for (final rutaAnterior in [
        RutaApp.medicoRegistrarConsulta,
        RutaApp.medicoConsultasTurno,
      ])
        GoRoute(
          path: rutaAnterior.path,
          name: rutaAnterior.name,
          redirect: (context, state) => RutaApp.medicoTurnos.path,
        ),
      // Historia clínica de un paciente del médico (desde «Mis turnos» o
      // «Crear consulta»). «Volver» regresa a la pantalla de origen.
      GoRoute(
        path: RutaApp.medicoHistoriaPaciente.path,
        name: RutaApp.medicoHistoriaPaciente.name,
        redirect: (context, state) =>
            int.tryParse(state.pathParameters['pacienteId'] ?? '') == null
            ? RutaApp.medicoTurnos.path
            : null,
        builder: (context, state) {
          final pacienteId = int.parse(state.pathParameters['pacienteId']!);
          final query = state.uri.queryParameters;
          return HistoriaClinicaPacienteView(
            key: ValueKey('historia-$pacienteId'),
            pacienteId: pacienteId,
            nombrePaciente: query['nombre'],
            cedulaPaciente: query['cedula'],
            urlFotoPaciente: state.extra is String
                ? state.extra as String
                : null,
            repositorio:
                agenda.repositorioHistoria ??
                HistoriaClinicaMedicoRepositoryHttp(api),
            onVolver: () => context.go(_destinoAlVolverDeHistoria(query)),
          );
        },
      ),
      for (final seccion in SeccionMedico.values)
        GoRoute(
          path: seccion.ruta.path,
          name: seccion.ruta.name,
          builder: (context, state) => switch (seccion) {
            SeccionMedico.inicio => InicioMedicoView(sesion: sesion),
            SeccionMedico.turnos => _vistaAgendaMedica(context, agenda, sesion),
            SeccionMedico.crearConsulta => CrearConsultaView(
              agenda: agenda,
              repositorio:
                  agenda.repositorioParaConsulta ??
                  ReservasParaConsultaRepositoryHttp(api),
              onSeleccionar: (reserva) => context.goNamed(
                RutaApp.medicoConsulta.name,
                pathParameters: {'reservaId': '${reserva.id}'},
              ),
              onVerHistoria: (reserva) =>
                  _abrirHistoriaPaciente(context, reserva, _desdeCrearConsulta),
            ),
            SeccionMedico.otorgarPase => OtorgarPaseView(
              agenda: agenda,
              repositorio:
                  agenda.repositorioRealizadas ??
                  ConsultasRealizadasRepositoryHttp(api),
              onSeleccionar: (consulta) => context.goNamed(
                RutaApp.medicoPasesConsulta.name,
                pathParameters: {'consultaId': '${consulta.consultaId}'},
              ),
            ),
            SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
            SeccionMedico.perfil ||
            SeccionMedico.preferencias ||
            SeccionMedico.seguridad => _vistaCuenta(
              context,
              seccion.cuenta!,
              ruta: (cuenta) => SeccionMedico.deCuenta(cuenta).ruta,
              sesion: sesion,
            ),
          },
          routes: switch (seccion) {
            SeccionMedico.otorgarPase => [
              // Consulta elegida en «Otorgar pase». Sin la consulta en la
              // lista (p. ej. al recargar la página) vuelve a la lista.
              GoRoute(
                path: ':consultaId',
                name: RutaApp.medicoPasesConsulta.name,
                redirect: (context, state) =>
                    agenda.buscarRealizada(
                          int.tryParse(
                            state.pathParameters['consultaId'] ?? '',
                          ),
                        ) ==
                        null
                    ? RutaApp.medicoOtorgarPase.path
                    : null,
                builder: (context, state) {
                  final consulta = agenda.buscarRealizada(
                    int.parse(state.pathParameters['consultaId']!),
                  )!;
                  return PasesConsultaView(
                    key: ValueKey(consulta.consultaId),
                    consulta: consulta,
                    repositorio:
                        agenda.repositorioPases ?? PaseRepositoryHttp(api),
                    onVolver: () =>
                        context.goNamed(RutaApp.medicoOtorgarPase.name),
                    onActualizada: agenda.actualizarRealizada,
                    especialidades: agenda.especialidades.isNotEmpty
                        ? agenda.especialidades
                        : null,
                    repositorioEspecialidades: agenda.repositorioEspecialidades,
                    sesion: sesion,
                  );
                },
              ),
            ],
            SeccionMedico.crearConsulta => [
              // Formulario de la consulta de la reserva elegida en
              // «Crear consulta». Sin la reserva en la lista (p. ej. al
              // recargar la página) vuelve a la lista.
              GoRoute(
                path: ':reservaId',
                name: RutaApp.medicoConsulta.name,
                redirect: (context, state) =>
                    agenda.buscarParaConsulta(
                          int.tryParse(state.pathParameters['reservaId'] ?? ''),
                        ) ==
                        null
                    ? RutaApp.medicoCrearConsulta.path
                    : null,
                builder: (context, state) {
                  final parametros = state.pathParameters;
                  final reserva = agenda.buscarParaConsulta(
                    int.parse(parametros['reservaId']!),
                  )!;
                  return RegistrarConsultaMedicaView.agenda(
                    key: ValueKey(reserva.id),
                    sesion: sesion,
                    repositorio: agenda.repositorioConsultas,
                    reserva: reserva,
                    borrador: agenda.borrador(reserva.id!),
                    onVolver: () =>
                        context.goNamed(RutaApp.medicoCrearConsulta.name),
                    especialidades: agenda.especialidades.isNotEmpty
                        ? agenda.especialidades
                        : null,
                    repositorioEspecialidades: agenda.repositorioEspecialidades,
                    // Enfermedades, alergias e historia clínica del paciente
                    // a los lados del formulario.
                    repositorioHistoria:
                        agenda.repositorioHistoria ??
                        HistoriaClinicaMedicoRepositoryHttp(api),
                    // Registrada: al inicio del panel, con el mensaje de
                    // éxito; la reserva ya no está pendiente de consulta.
                    onRegistrada: (mensaje) {
                      final avisos = ScaffoldMessenger.of(context);
                      agenda.paraConsulta = [
                        for (final pendiente in agenda.paraConsulta)
                          if (pendiente.id != reserva.id) pendiente,
                      ];
                      context.goNamed(RutaApp.medico.name);
                      avisos.showSnackBar(
                        SnackBar(
                          key: const Key('consulta-registrada-aviso'),
                          content: Text(mensaje),
                          backgroundColor: AppTheme.exito,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  );
                },
                routes: [
                  // Ruta anterior: los pases ahora van en el formulario.
                  GoRoute(
                    path: 'pase',
                    name: RutaApp.medicoPaseConsulta.name,
                    redirect: (context, state) => state.namedLocation(
                      RutaApp.medicoConsulta.name,
                      pathParameters: state.pathParameters,
                    ),
                  ),
                ],
              ),
            ],
            _ => [],
          },
        ),
    ],
  );
}

Widget _vistaAgendaMedica(
  BuildContext context,
  AgendaMedica agenda,
  SesionActual? sesion,
) => ListadoTurnosView(
  sesion: sesion,
  agenda: agenda,
  medicoId: agenda.medicoId,
  turnos: agenda.turnos,
  reservas: agenda.reservas,
  seleccion: agenda.seleccion,
  onVerHistoria: (reserva) =>
      _abrirHistoriaPaciente(context, reserva, _desdeTurnos),
);

const _prefijoHistoriaPaciente = '/medico/historia-clinica/';
const _desdeTurnos = 'turnos';
const _desdeCrearConsulta = 'crear-consulta';

/// Abre la historia clínica del paciente de [reserva]. En la URL viajan el
/// nombre y la cédula (encabezado), [desde] (sección marcada en la barra) y
/// `volver`, la pantalla actual, para regresar ahí. El formulario de la
/// consulta no la abre: la muestra a su derecha.
void _abrirHistoriaPaciente(
  BuildContext context,
  ReservaOrden reserva,
  String desde,
) {
  final pacienteId = reserva.pacienteId;
  if (pacienteId == null) return;
  context.goNamed(
    RutaApp.medicoHistoriaPaciente.name,
    pathParameters: {'pacienteId': '$pacienteId'},
    queryParameters: {
      'nombre': ?reserva.paciente,
      'cedula': ?reserva.cedulaPaciente,
      'desde': desde,
      'volver': GoRouterState.of(context).uri.path,
    },
    // La foto es una URL firmada que vence: no va en la URL. Si se recarga
    // la página se pierde y se muestran las iniciales.
    extra: reserva.urlFotoPaciente,
  );
}

/// Adónde vuelve la historia clínica: `volver` si es una pantalla del médico
/// (no se sigue cualquier URL), si no la sección de [desde].
String _destinoAlVolverDeHistoria(Map<String, String> query) {
  final volver = query['volver'];
  if (volver != null &&
      volver.startsWith('/medico/') &&
      !volver.startsWith(_prefijoHistoriaPaciente)) {
    return volver;
  }
  return query['desde'] == _desdeCrearConsulta
      ? RutaApp.medicoCrearConsulta.path
      : RutaApp.medicoTurnos.path;
}

Future<void> _cerrarSesion(
  BuildContext context,
  SesionActual? sesion,
  SesionRepo? repositorioSesion, {
  RutaApp destino = RutaApp.inicio,
}) async {
  ApiError? error;
  if (sesion?.sesion != null) {
    // Antes del logout: lo que necesita el token vigente (baja del push).
    await sesion!.prepararCierre();
    try {
      final repo =
          repositorioSesion ??
          SesionRepoHttp(
            api: ApiClient(tokenProvider: TokenProviderSesion(sesion)),
          );
      await repo.cerrarSesion();
    } on ApiError catch (e) {
      error = e;
    }
  }

  sesion?.limpiar();
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.maybeOf(context);
  final textos = context.textos;
  context.goNamed(destino.name);
  if (error != null) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          textos.cierreSesionAvisoServidor(error.mensajeDeBackend),
        ),
      ),
    );
  }
}
