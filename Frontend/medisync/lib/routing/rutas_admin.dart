import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/administrador/alta_consultorios/alta_consultorios_view.dart';
import '../ui/administrador/alta_especialidades/alta_especialidades_view.dart';
import '../ui/administrador/alta_pacientes/alta_pacientes_view.dart';
import '../ui/administrador/alta_usuarios/alta_usuarios_view.dart';
import '../ui/administrador/inicio/inicio_admin_view.dart';
import '../ui/administrador/listado_especialidades/listado_especialidades_view.dart';
import '../ui/administrador/listado_usuarios/listado_usuarios_view.dart';
import '../ui/administrador/navegacion/admin_shell.dart';
import '../ui/administrador/navegacion/seccion_admin.dart';
import '../ui/administrador/novedades/novedades_admin_view.dart';

ShellRoute crearRutasAdmin() {
  return ShellRoute(
    pageBuilder: (context, state, child) => NoTransitionPage<void>(
      key: state.pageKey,
      child: AdminShell(
        seccionActual: SeccionAdmin.values.firstWhere(
          (seccion) => seccion.ruta.name == state.topRoute?.name,
        ),
        child: child,
      ),
    ),
    // Rutas hermanas: se reemplaza la vista y se descarta su estado al salir.
    routes: [
      for (final seccion in SeccionAdmin.values)
        GoRoute(
          path: seccion.ruta.path,
          name: seccion.ruta.name,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: _vistaAdmin(seccion),
          ),
        ),
    ],
  );
}

Widget _vistaAdmin(SeccionAdmin seccion) => switch (seccion) {
  SeccionAdmin.inicio => const InicioAdminView(),
  SeccionAdmin.altaConsultorios => const AltaConsultoriosView(),
  SeccionAdmin.altaEspecialidades => const AltaEspecialidadesView(),
  SeccionAdmin.altaPacientes => const AltaPacientesView(),
  SeccionAdmin.altaUsuarios => const AltaUsuariosView(),
  SeccionAdmin.listadoEspecialidades => const ListadoEspecialidadesView(),
  SeccionAdmin.listadoUsuarios => const ListadoUsuariosView(),
  SeccionAdmin.novedades => const NovedadesAdminView(),
};
