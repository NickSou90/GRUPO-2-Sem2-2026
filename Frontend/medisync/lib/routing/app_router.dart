import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/services/sesion_actual.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';

/// Ubicación inicial cuando el app no recibe una explícita.
///
/// El upstream (CU 1.1 M3) convirtió el inicio de sesión web en pop-up de
/// `InicioView`: la ruta `/iniciar-sesion` ya no existe en el router. Mientras
/// el Plan Móvil 1 (M3) no cree la vista/ruta de login MÓVIL, ambas
/// plataformas arrancan en el portal público.
///
/// Helper testeable: el runtime lo llama con la constante [esClienteMovil];
/// los tests pasan el booleano para cubrir ambos caminos, igual que
/// `seleccionarShellPaciente` (plan Móvil 0, M3). Cuando la vista móvil de
/// login exista, mobile pasa a `RutaApp.iniciarSesion.path`.
String ubicacionInicialPorPlataforma({required bool clienteMovil}) =>
    RutaApp.inicio.path;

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
    initialLocation:
        ubicacionInicial ?? ubicacionInicialPorPlataforma(clienteMovil: esClienteMovil),
    routes: [
      GoRoute(
        path: RutaApp.inicio.path,
        name: RutaApp.inicio.name,
        builder: (context, state) =>
            InicioView(novedades: modeloNovedades, sesion: sesion),
      ),
      crearRutasPaciente(modeloNovedades),
      crearRutasMedico(modeloNovedades),
      crearRutasFuncionario(modeloNovedades, sesion),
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
