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
import '../ui/funcionario/componentes/navbar_funcionario.dart';
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/funcionario/novedades/novedades_funcionario_view.dart';
import '../ui/medico/componentes/navbar_medico.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/medico/novedades/novedades_medico_view.dart';
import '../ui/medico/otorgar_pase/otorgar_pase_view.dart';
import '../ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';
import '../ui/medico/turnos/listado_turnos_view.dart';
import '../ui/medico/turnos/agenda_medica.dart';
import '../ui/paciente/componentes/navbar_paciente.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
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
          SeccionFuncionario.altaTurno => const AltaTurnoView(),
          SeccionFuncionario.novedades => NovedadesFuncionarioView(
            modelo: novedades,
          ),
          SeccionFuncionario.perfil => const PerfilView(),
          _ => PaginaProvisional(titulo: seccion.texto),
        },
      ),
  ],
);

ShellRoute crearRutasMedico(
  NovedadesViewModel novedades,
  AgendaMedica agenda,
) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarMedico(
      seccionActual: state.uri.path.startsWith(RutaApp.medicoTurnos.path)
          ? SeccionMedico.turnos
          : SeccionMedico.values.firstWhere(
              (item) => item.ruta.name == state.topRoute?.name,
              orElse: () => SeccionMedico.inicio,
            ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.medicoPerfil.name),
      onVolver: () => context.goNamed(RutaApp.inicio.name),
    ),
    body: SafeArea(child: child),
  ),
  routes: [
    for (final rutaAnterior in [
      RutaApp.medicoRegistrarConsulta,
      RutaApp.medicoOtorgarPase,
    ])
      GoRoute(
        path: rutaAnterior.path,
        name: rutaAnterior.name,
        redirect: (context, state) => RutaApp.medicoTurnos.path,
      ),
    for (final seccion in SeccionMedico.values)
      GoRoute(
        path: seccion.ruta.path,
        name: seccion.ruta.name,
        builder: (context, state) => switch (seccion) {
          SeccionMedico.inicio => const InicioMedicoView(),
          SeccionMedico.turnos => _vistaAgendaMedica(context, agenda),
          SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
          SeccionMedico.perfil => const PerfilView(),
        },
        routes: seccion != SeccionMedico.turnos
            ? []
            : [
                GoRoute(
                  path: ':turnoId/consultas',
                  name: RutaApp.medicoConsultasTurno.name,
                  redirect: (context, state) =>
                      agenda.buscarTurno(
                            int.tryParse(state.pathParameters['turnoId'] ?? ''),
                          ) ==
                          null
                      ? RutaApp.medicoTurnos.path
                      : null,
                  builder: (context, state) =>
                      _vistaAgendaMedica(context, agenda),
                  routes: [
                    GoRoute(
                      path: ':reservaId',
                      name: RutaApp.medicoConsulta.name,
                      redirect: (context, state) =>
                          agenda.buscarReserva(
                                int.tryParse(
                                  state.pathParameters['turnoId'] ?? '',
                                ),
                                int.tryParse(
                                  state.pathParameters['reservaId'] ?? '',
                                ),
                              ) ==
                              null
                          ? RutaApp.medicoTurnos.path
                          : null,
                      builder: (context, state) {
                        final parametros = state.pathParameters;
                        final reserva = agenda.buscarReserva(
                          int.parse(parametros['turnoId']!),
                          int.parse(parametros['reservaId']!),
                        )!;
                        return RegistrarConsultaMedicaView(
                          key: ValueKey(reserva.id),
                          reserva: reserva,
                          borrador: agenda.borrador(reserva.id!),
                          onVolver: () {
                            agenda.seleccion.mostrarReserva(reserva);
                            context.goNamed(RutaApp.medicoTurnos.name);
                          },
                          onOtorgarPase: () => context.goNamed(
                            RutaApp.medicoPaseConsulta.name,
                            pathParameters: parametros,
                          ),
                        );
                      },
                      routes: [
                        GoRoute(
                          path: 'pase',
                          name: RutaApp.medicoPaseConsulta.name,
                          redirect: (context, state) {
                            final id = int.tryParse(
                              state.pathParameters['reservaId'] ?? '',
                            );
                            if (id == null || !agenda.borrador(id).validada) {
                              return state.namedLocation(
                                RutaApp.medicoConsulta.name,
                                pathParameters: state.pathParameters,
                              );
                            }
                            return null;
                          },
                          builder: (context, state) {
                            final parametros = state.pathParameters;
                            final reserva = agenda.buscarReserva(
                              int.parse(parametros['turnoId']!),
                              int.parse(parametros['reservaId']!),
                            )!;
                            return OtorgarPaseView(
                              key: ValueKey(reserva.id),
                              reserva: reserva,
                              borrador: agenda.borrador(reserva.id!),
                              especialidades: agenda.especialidades,
                              onVolver: () => context.goNamed(
                                RutaApp.medicoConsulta.name,
                                pathParameters: parametros,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
      ),
  ],
);

Widget _vistaAgendaMedica(BuildContext context, AgendaMedica agenda) =>
    ListadoTurnosView(
      medicoId: agenda.medicoId,
      turnos: agenda.turnos,
      reservas: agenda.reservas,
      seleccion: agenda.seleccion,
      esDemostracion: agenda.esDemostracion,
      onSeleccionarReserva: (reserva) {
        agenda.seleccion.mostrarReserva(reserva);
        context.goNamed(
          RutaApp.medicoConsulta.name,
          pathParameters: {
            'turnoId': '${reserva.turnoId}',
            'reservaId': '${reserva.id}',
          },
        );
      },
    );
