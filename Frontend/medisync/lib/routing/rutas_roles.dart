import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/compartidas/perfil/perfil_view.dart';
import '../ui/componentes/pagina_contenido.dart';
import '../ui/funcionario/componentes/navbar_funcionario.dart';
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/funcionario/novedades/novedades_funcionario_view.dart';
import '../ui/medico/componentes/navbar_medico.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/medico/novedades/novedades_medico_view.dart';
import '../ui/medico/turnos/listado_turnos_view.dart';
import '../ui/paciente/componentes/navbar_paciente.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import 'ruta_app.dart';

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
          SeccionMedico.turnos => const ListadoTurnosView(),
          SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
          SeccionMedico.perfil => const PerfilView(),
          _ => PaginaProvisional(titulo: seccion.texto),
        },
      ),
  ],
);
