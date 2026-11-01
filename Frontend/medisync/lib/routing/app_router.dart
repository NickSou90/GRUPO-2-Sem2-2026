import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/services/sesion_actual.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';
import '../ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';

/// Construye el router del app.
///
/// [sesion] (§7.5 del plan CU 1.1) es la sesión del app que el builder de
/// iniciar-sesión entrega a `IniciarSesionView` (y, desde CU 2.2, la fábrica
/// de reserva entrega a `TokenProviderSesion`); `null` en tests (las vistas
/// corre demo / HTTP sin token → `ErrorSesion`).
GoRouter crearAppRouter({
  String? ubicacionInicial,
  NovedadesViewModel? novedades,
  SesionActual? sesion,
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
        // §7.5 (M3): sesión del app con wiring real; `null` (tests/demo)
        // → la vista aislada corre con el repo demo.
        builder: (context, state) => IniciarSesionView(sesion: sesion),
      ),
      crearRutasPaciente(modeloNovedades, sesion: sesion),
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
