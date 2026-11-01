import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/services/sesion_actual.dart';
import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import '../ui/paciente/movil/plataforma_cliente.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';
import '../ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';

/// Ubicación inicial cuando el app no recibe una explícita.
///
/// En móvil la app abre directamente en el inicio de sesión (CU 1.1) y
/// redirige por perfil detrás del éxito; en web mantiene el portal público
/// con «Iniciar sesión / Registrarse».
///
/// Helper testeable: el runtime lo llama con la constante [esClienteMovil]
/// (host de tests → móvil); los tests pasan el booleano para cubrir ambos
/// caminos, igual que `seleccionarShellPaciente` (plan Móvil 0, M3).
String ubicacionInicialPorPlataforma({required bool clienteMovil}) =>
    clienteMovil ? RutaApp.iniciarSesion.path : RutaApp.inicio.path;

/// Construye el router del app.
///
/// [sesion] (§7.5 del plan CU 1.1) es la sesión del app que el builder de
/// iniciar-sesión entrega a `IniciarSesionView`; `null` en tests (la vista
/// corre demo).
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
        builder: (context, state) => InicioView(novedades: modeloNovedades),
      ),
      GoRoute(
        path: RutaApp.iniciarSesion.path,
        name: RutaApp.iniciarSesion.name,
        // §7.5 (M3): sesión del app con wiring real; `null` (tests/demo)
        // → la vista aislada corre con el repo demo.
        builder: (context, state) => IniciarSesionView(sesion: sesion),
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
