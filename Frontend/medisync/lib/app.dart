import 'package:flutter/material.dart';

import 'routing/app_router.dart';
import 'ui/estilos/app_theme.dart';
import 'ui/compartidas/novedades/novedades_view_model.dart';

class MediSyncApp extends StatefulWidget {
  const MediSyncApp({super.key});

  @override
  State<MediSyncApp> createState() => _MediSyncAppState();
}

class _MediSyncAppState extends State<MediSyncApp> {
  final _novedades = NovedadesViewModel();
  late final _router = crearAppRouter(novedades: _novedades);

  @override
  void dispose() {
    _router.dispose();
    _novedades.dispose();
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
