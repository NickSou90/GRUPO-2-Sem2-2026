import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
import '../ui/medico/turnos/agenda_medica.dart';
import '../data/repositories/agenda_medica_repo.dart';
import '../ui/paciente/componentes/navbar_paciente.dart';
import '../ui/paciente/confirmacion_reserva/confirmacion_reserva_view.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view_model.dart';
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

ShellRoute crearRutasPaciente(
  NovedadesViewModel novedades, {
  SesionActual? sesion,
  SesionRepo? repositorioSesion,
}) => ShellRoute(
  builder: (context, state, child) => Scaffold(
    appBar: NavbarPaciente(
      // Las rutas que no son secciones del navbar (puntual: la
      // confirmación de reserva del CU 2.2) caen en `orElse`: la barra
      // resalta «Reservar orden», su flujo padre.
      seccionActual: SeccionPaciente.values.firstWhere(
        (item) => item.ruta.name == state.topRoute?.name,
        orElse: () => SeccionPaciente.reservarOrden,
      ),
      onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
      onVerPerfil: () => context.goNamed(RutaApp.pacientePerfil.name),
      onCerrarSesion: () => _cerrarSesion(context, sesion, repositorioSesion),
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
          // CU 2.2: pantalla en fase HTTP — la [sesion] del app alimenta el
          // `TokenProviderSesion` de la fábrica (swap del plan §2); `null`
          // (tests/dashboard aislados) → HTTP sin token → `ErrorSesion`.
          SeccionPaciente.reservarOrden => ReservarOrdenView(sesion: sesion),
          SeccionPaciente.perfil => PerfilView(sesion: sesion),
          _ => PaginaProvisional(titulo: seccion.texto),
        },
      ),
    // Confirmación de reserva (CU 2.2): llega desde la V2 con el paquete
    // `DatosConfirmacionReserva` como `extra`; sin datos (deep-link)
    // la vista misma muestra el aviso y el botón de volver.
    GoRoute(
      path: RutaApp.pacienteReservaConfirmada.path,
      name: RutaApp.pacienteReservaConfirmada.name,
      builder: (context, state) => ConfirmacionReservaView(
        datos: state.extra is DatosConfirmacionReserva
            ? state.extra! as DatosConfirmacionReserva
            : null,
      ),
    ),
  ],
);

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
  SesionRepo? repositorioSesion, {
  AgendaMedica? agendaMedica,
}) {
  final agenda =
      agendaMedica ??
      AgendaMedica(
        repositorio: AgendaMedicaRepositoryHttp(
          ApiClient(
            tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
          ),
        ),
      );
  return ShellRoute(
    builder: (context, state, child) => Scaffold(
      appBar: NavbarMedico(
        seccionActual: state.topRoute?.name == RutaApp.medicoPaseConsulta.name
            ? SeccionMedico.otorgarPase
            : state.uri.path.startsWith(RutaApp.medicoTurnos.path)
            ? SeccionMedico.turnos
            : SeccionMedico.values.firstWhere(
                (item) => item.ruta.name == state.topRoute?.name,
                orElse: () => SeccionMedico.inicio,
              ),
        onSeleccionar: (seccion) => context.goNamed(seccion.ruta.name),
        onVerPerfil: () => context.goNamed(RutaApp.medicoPerfil.name),
        onCerrarSesion: () async {
          agenda.limpiar();
          await _cerrarSesion(context, sesion, repositorioSesion);
        },
      ),
      body: SafeArea(child: child),
    ),
    routes: [
      for (final rutaAnterior in [RutaApp.medicoRegistrarConsulta])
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
            SeccionMedico.turnos => _vistaAgendaMedica(context, agenda, sesion),
            SeccionMedico.otorgarPase => OtorgarPaseView(
              key: const ValueKey('pase-independiente'),
              sesion: sesion,
              repositorio: agenda.repositorioPases,
              especialidades:
                  agenda.especialidades.isNotEmpty || agenda.esDemostracion
                  ? agenda.especialidades
                  : null,
              onVolver: () => context.goNamed(RutaApp.medicoTurnos.name),
            ),
            SeccionMedico.novedades => NovedadesMedicoView(modelo: novedades),
            SeccionMedico.perfil => PerfilView(sesion: sesion),
          },
          routes: seccion != SeccionMedico.turnos
              ? []
              : [
                  GoRoute(
                    path: ':turnoId/consultas',
                    name: RutaApp.medicoConsultasTurno.name,
                    redirect: (context, state) =>
                        agenda.buscarTurno(
                              int.tryParse(
                                state.pathParameters['turnoId'] ?? '',
                              ),
                            ) ==
                            null
                        ? RutaApp.medicoTurnos.path
                        : null,
                    builder: (context, state) =>
                        _vistaAgendaMedica(context, agenda, sesion),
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
                          return RegistrarConsultaMedicaView.agenda(
                            key: ValueKey(reserva.id),
                            sesion: sesion,
                            repositorio: agenda.repositorioConsultas,
                            esDemostracion: agenda.esDemostracion,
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
                                sesion: sesion,
                                repositorio: agenda.repositorioPases,
                                esDemostracion: agenda.esDemostracion,
                                reserva: reserva,
                                borrador: agenda.borrador(reserva.id!),
                                especialidades:
                                    agenda.especialidades.isNotEmpty ||
                                        agenda.esDemostracion
                                    ? agenda.especialidades
                                    : null,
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
