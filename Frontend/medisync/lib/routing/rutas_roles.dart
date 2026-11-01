import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/administrador/alta_consultorios/alta_consultorios_view.dart';
import '../ui/administrador/alta_especialidades/alta_especialidades_view.dart';
import '../ui/administrador/alta_pacientes/alta_pacientes_view.dart';
import '../ui/administrador/alta_usuarios/alta_usuarios_view.dart';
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
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/funcionario/novedades/novedades_funcionario_view.dart';
import '../ui/medico/componentes/navbar_medico.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/medico/novedades/novedades_medico_view.dart';
import '../ui/medico/otorgar_pase/otorgar_pase_view.dart';
import '../ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import '../ui/medico/turnos/listado_turnos_view.dart';
import '../ui/paciente/componentes/navbar_paciente.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import '../ui/paciente/movil/componentes/barra_navegacion_inferior.dart';
import '../ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';
import '../ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import '../ui/paciente/movil/shell_paciente_movil.dart';
import '../data/repositories/datos_demo_paciente.dart';
import 'ruta_app.dart';

ShellRoute crearRutasAdmin(NovedadesViewModel novedades) => ShellRoute(
  pageBuilder: (context, state, child) => NoTransitionPage<void>(
    key: state.pageKey,
    child: AdminShell(
      seccionActual: SeccionAdmin.values.firstWhere(
        (seccion) => seccion.ruta.name == state.topRoute?.name,
      ),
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
          child: _vistaAdmin(seccion, novedades),
        ),
      ),
  ],
);

Widget _vistaAdmin(SeccionAdmin seccion, NovedadesViewModel novedades) =>
    switch (seccion) {
      SeccionAdmin.inicio => const InicioAdminView(),
      SeccionAdmin.altaConsultorios => const AltaConsultoriosView(),
      SeccionAdmin.altaEspecialidades => const AltaEspecialidadesView(),
      SeccionAdmin.altaPacientes => const AltaPacientesView(),
      SeccionAdmin.altaUsuarios => const AltaUsuariosView(),
      SeccionAdmin.listadoEspecialidades => const ListadoEspecialidadesView(),
      SeccionAdmin.listadoUsuarios => const ListadoUsuariosView(),
      SeccionAdmin.listadoConsultorios => const ListadoConsultoriosView(),
      SeccionAdmin.perfil => const PerfilView(),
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
///   portal (`/paciente`) repite el encabezado del mockup (eyebrow + saludo
///   con el paciente demo en esta fase mock).
/// - escritorio → el Scaffold de SIEMPRE con `NavbarPaciente`, intacto.
Widget seleccionarShellPaciente(
  BuildContext context, {
  required bool movil,
  required Widget child,
  SeccionPaciente? seccionActual,
  RutaApp? destinoActual,
}) {
  if (movil) {
    final seccion = seccionActual;
    final destinoFinal = destinoActual ?? seccion?.ruta ?? RutaApp.paciente;
    final esPortal = destinoFinal == RutaApp.paciente;
    // Encabezado de la Historia Clínica (mockup de la pantalla, plan
    // móvil 3): título + subtítulo propios, sin eyebrow ni saludo.
    final esHistoria = destinoFinal == RutaApp.pacienteHistoriaClinica;
    return ShellPacienteMovil(
      destinosTab: _destinosTabPaciente,
      seccionActual: seccion ?? SeccionPaciente.inicio,
      // destinoFinal prevalece sobre la sección (rutas sin sección,
      // como novedades, también marcan su pestaña).
      destinoActual: destinoFinal,
      // Encabezado del portal: solo en la ruta de inicio (M5.4).
      eyebrow: esPortal ? 'Portal del paciente' : null,
      saludo: esPortal ? saludoPacienteDemo() : null,
      titulo: esHistoria ? 'Historia Clínica' : null,
      subtitulo: esHistoria
          ? 'Consultá la información de tus consultas realizadas.'
          : null,
      child: child,
    );
  }
  return Scaffold(
    appBar: NavbarPaciente(
      seccionActual: seccionActual ?? SeccionPaciente.inicio,
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.pacientePerfil.name),
      onVolver: () => context.goNamed(RutaApp.inicio.name),
    ),
    body: SafeArea(child: child),
  );
}

/// Vista de INICIO del paciente por plataforma (plan móvil 0 §5.2). Se
/// extrae a helper para poder probar ambos caminos en host (`esClienteMovil`
/// es constante); el runtime la llama con la constante.
Widget vistaInicioPaciente({
  required bool movil,
  required NovedadesViewModel novedades,
}) => movil
    ? InicioPacienteMovilView(novedades: novedades)
    : InicioPacienteView(novedades: novedades);

ShellRoute crearRutasPaciente(NovedadesViewModel novedades) => ShellRoute(
  builder: (context, state, nav) {
    final destino = _destinoPaciente(state);
    return seleccionarShellPaciente(
      context,
      movil: esClienteMovil,
      seccionActual: _seccionPacienteDe(destino),
      destinoActual: destino,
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
          ),
          // La Historia Clínica solo existe en móvil (plan móvil 3):
          // /paciente/historia-clinica monta la pantalla de la tab
          // "Historia"; en web no hay vista → sigue provisional.
          SeccionPaciente.historiaClinica => esClienteMovil
              ? const HistoriaClinicaMovilView()
              : PaginaProvisional(titulo: seccion.texto),
          SeccionPaciente.perfil => const PerfilView(),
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
  ],
);

ShellRoute crearRutasFuncionario(NovedadesViewModel novedades) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarFuncionario(
      seccionActual: SeccionFuncionario.values.firstWhere(
        (item) => item.ruta.name == state.topRoute?.name,
      ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.funcionarioPerfil.name),
      onVolver: () => context.goNamed(RutaApp.inicio.name),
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
          SeccionFuncionario.altaTurno => const AltaTurnoView(),
          SeccionFuncionario.emitirOrden => const EmitirOrdenView(),
          SeccionFuncionario.novedades => NovedadesFuncionarioView(
            modelo: novedades,
          ),
          SeccionFuncionario.perfil => const PerfilView(),
          _ => PaginaProvisional(titulo: seccion.texto),
        },
      ),
  ],
);

ShellRoute crearRutasMedico(NovedadesViewModel novedades) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarMedico(
      seccionActual: SeccionMedico.values.firstWhere(
        (item) => item.ruta.name == state.topRoute?.name,
      ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.medicoPerfil.name),
      onVolver: () => context.goNamed(RutaApp.inicio.name),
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
            const RegistrarConsultaMedicaView(),
          SeccionMedico.otorgarPase => const OtorgarPaseView(),
          SeccionMedico.turnos => const ListadoTurnosView(),
          SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
          SeccionMedico.perfil => const PerfilView(),
        },
      ),
  ],
);
