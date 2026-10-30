import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/medico/turnos/agenda_medica.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';

GoRouter crearAppRouter({
  String? ubicacionInicial,
  NovedadesViewModel? novedades,
  AgendaMedica? agendaMedica,
}) {
  final modeloNovedades = novedades ?? NovedadesViewModel();
  return GoRouter(
    initialLocation: ubicacionInicial,
    routes: [
      GoRoute(
        path: RutaApp.inicio.path,
        name: RutaApp.inicio.name,
        builder: (context, state) => InicioView(novedades: modeloNovedades),
      ),
      crearRutasPaciente(modeloNovedades),
      crearRutasMedico(modeloNovedades, agendaMedica ?? AgendaMedica()),
      crearRutasFuncionario(modeloNovedades),
      crearRutasAdmin(modeloNovedades),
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
