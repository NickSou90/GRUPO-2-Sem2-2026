import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/administrador/inicio/inicio_admin_view.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/funcionario/alta_turno/alta_turno_view.dart';
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import 'ruta_app.dart';

GoRouter crearAppRouter({String? ubicacionInicial}) {
  // Agregar aquí las futuras secciones y redirecciones según la sesión.
  return GoRouter(
    initialLocation: ubicacionInicial,
    routes: [
      GoRoute(
        path: RutaApp.inicio.path,
        name: RutaApp.inicio.name,
        builder: (context, state) => const InicioView(),
      ),
      GoRoute(
        path: RutaApp.paciente.path,
        name: RutaApp.paciente.name,
        builder: (context, state) => const InicioPacienteView(),
      ),
      GoRoute(
        path: RutaApp.medico.path,
        name: RutaApp.medico.name,
        builder: (context, state) => const InicioMedicoView(),
      ),
      GoRoute(
        path: RutaApp.funcionario.path,
        name: RutaApp.funcionario.name,
        builder: (context, state) => const InicioFuncionarioView(),
        routes: [
          GoRoute(
            path: 'alta-turno',
            name: RutaApp.funcionarioAltaTurno.name,
            builder: (context, state) => const AltaTurnoView(),
          ),
        ],
      ),
      GoRoute(
        path: RutaApp.administrador.path,
        name: RutaApp.administrador.name,
        builder: (context, state) => const InicioAdminView(),
      ),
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
