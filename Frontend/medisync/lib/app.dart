import 'package:flutter/material.dart';

import 'data/services/sesion_actual.dart';
import 'routing/app_router.dart';
import 'ui/componentes/aviso_conexion_servidor.dart';
import 'ui/estilos/app_theme.dart';
import 'ui/compartidas/novedades/novedades_view_model.dart';

class MediSyncApp extends StatefulWidget {
  /// Ubicación inicial del router; `null` → decide por plataforma
  /// (`ubicacionInicialPorPlataforma`): móvil abre en /iniciar-sesion y
  /// web en el portal público. Los tests de flujos web pasan
  /// `RutaApp.inicio.path` explícito.
  const MediSyncApp({super.key, this.ubicacionInicial});

  final String? ubicacionInicial;

  @override
  State<MediSyncApp> createState() => _MediSyncAppState();
}

class _MediSyncAppState extends State<MediSyncApp> {
  final _sesion = SesionActual();

  /// La sesión alimenta las novedades (CU 1.1 merged): el repo HTTP usa su
  /// token mientras exista; sin sesión el `ApiClient` clasifica el `ErrorSesion`.
  late final _novedades = NovedadesViewModel(sesion: _sesion);
  late final _router = crearAppRouter(
    // El parámetro explícito (tests móviles/web) tiene prioridad; si es
    // `null`, RF-04/RF-27 (web) deciden desde el enlace profundo en `Uri.base`
    // (`/restablecer-password?...` o `/activar-cuenta?...`), y si tampoco hay enlace, el router
    // resuelve por plataforma (`ubicacionInicialPorPlataforma`).
    ubicacionInicial: widget.ubicacionInicial ?? ubicacionDesdeEnlace(Uri.base),
    novedades: _novedades,
    sesion: _sesion,
  );

  @override
  void dispose() {
    _router.dispose();
    _novedades.dispose();
    _sesion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'mediSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      routerConfig: _router,
      // Aviso global mientras el backend se despierta (EstadoServidor).
      builder: (context, child) =>
          AvisoConexionServidor(child: child ?? const SizedBox.shrink()),
    );
  }
}
