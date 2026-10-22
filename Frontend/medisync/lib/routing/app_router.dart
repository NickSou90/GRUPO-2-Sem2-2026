import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';
import '../ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';

GoRouter crearAppRouter({
  String? ubicacionInicial,
  NovedadesViewModel? novedades,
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
      GoRoute(
        path: RutaApp.iniciarSesion.path,
        name: RutaApp.iniciarSesion.name,
        // M1–M2: IniciarSesionView() (demo aislada).
        // M3: IniciarSesionView(sesion: sesion) — wiring real de §7.5.
        builder: (context, state) => IniciarSesionView(),
      ),
      crearRutasPaciente(modeloNovedades),
      crearRutasMedico(modeloNovedades),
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
