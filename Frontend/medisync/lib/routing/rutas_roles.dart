import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/services/sesion_actual.dart';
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
import 'ruta_app.dart';

/// [sesion] es la sesión iniciada del app (CU 1.1): las pantallas que llaman
/// al backend la usan como fuente del JWT. Puede ser `null` en tests.
ShellRoute crearRutasAdmin(
  NovedadesViewModel novedades, {
  SesionActual? sesion,
}) => ShellRoute(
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
  SeccionAdmin.listadoUsuarios => const ListadoUsuariosView(),
  SeccionAdmin.listadoConsultorios => const ListadoConsultoriosView(),
  SeccionAdmin.perfil => const PerfilView(),
  SeccionAdmin.novedades => NovedadesAdminView(modelo: novedades),
};

ShellRoute crearRutasPaciente(NovedadesViewModel novedades) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarPaciente(
      seccionActual: SeccionPaciente.values.firstWhere(
        (item) => item.ruta.name == state.topRoute?.name,
      ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.pacientePerfil.name),
      onVolver: () => context.goNamed(RutaApp.inicio.name),
    ),
    body: SafeArea(child: child),
  ),
  routes: [
    for (final seccion in SeccionPaciente.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        builder: (context, state) => switch (seccion) {
          SeccionPaciente.inicio => InicioPacienteView(novedades: novedades),
          SeccionPaciente.perfil => const PerfilView(),
          _ => PaginaProvisional(titulo: seccion.texto),
        },
      ),
  ],
);

/// [sesion] es la sesión iniciada del app (CU 1.1, single instancia en
/// memoria): alta de turno y emitir orden la usan como fuente del JWT. Puede
/// ser `null` en tests.
ShellRoute crearRutasFuncionario(
  NovedadesViewModel novedades,
  SesionActual? sesion,
) => ShellRoute(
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

          SeccionFuncionario.altaTurno => AltaTurnoView(sesion: sesion),

          SeccionFuncionario.emitirOrden => EmitirOrdenView(sesion: sesion),

          SeccionFuncionario.novedades => NovedadesFuncionarioView(
            modelo: novedades,
            sesion: sesion,
          ),
          SeccionFuncionario.perfil => const PerfilView(),
          _ => PaginaProvisional(titulo: seccion.texto),
        },
      ),
  ],
);

ShellRoute crearRutasMedico(
  NovedadesViewModel novedades,
  SesionActual? sesion,
) => ShellRoute(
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
          SeccionMedico.turnos => ListadoTurnosView(sesion: sesion),
          SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
          SeccionMedico.perfil => const PerfilView(),
        },
      ),
  ],
);
