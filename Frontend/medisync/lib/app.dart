import 'package:flutter/material.dart';

import 'data/services/sesion_actual.dart';
import 'routing/app_router.dart';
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
    ubicacionInicial: widget.ubicacionInicial,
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
    );
  }
}
