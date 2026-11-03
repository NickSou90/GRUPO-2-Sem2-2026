import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/services/sesion_actual.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';

/// Construye el router del app.
///
/// [sesion] (§7.5 del plan CU 1.1) es la sesión del app entregada a
/// `InicioView`; el inicio de sesión abre un pop-up vía
/// `mostrarIniciarSesion` (no es una ruta).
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
        builder: (context, state) =>
            InicioView(novedades: modeloNovedades, sesion: sesion),
      ),
      crearRutasPaciente(modeloNovedades, sesion: sesion),
      crearRutasMedico(modeloNovedades, sesion),
      crearRutasFuncionario(modeloNovedades, sesion),
      crearRutasAdmin(modeloNovedades, sesion: sesion),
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
