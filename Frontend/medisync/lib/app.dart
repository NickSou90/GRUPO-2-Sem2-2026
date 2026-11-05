import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'data/services/sesion_actual.dart';
import 'demo/agenda_medica_demo.dart';
import 'routing/app_router.dart';
import 'ui/estilos/app_theme.dart';
import 'ui/compartidas/novedades/novedades_view_model.dart';

class MediSyncApp extends StatefulWidget {
  const MediSyncApp({
    super.key,
    this.usarAgendaDemo = const bool.fromEnvironment(
      'AGENDA_MEDICA_DEMO',
      defaultValue: kDebugMode,
    ),
  });

  final bool usarAgendaDemo;

  @override
  State<MediSyncApp> createState() => _MediSyncAppState();
}

class _MediSyncAppState extends State<MediSyncApp> {
  final _sesion = SesionActual();
  late final _novedades = NovedadesViewModel(sesion: _sesion);
  late final _agenda = widget.usarAgendaDemo ? crearAgendaMedicaDemo() : null;
  late final _router = crearAppRouter(
    ubicacionInicial: ubicacionDesdeEnlace(Uri.base),
    novedades: _novedades,
    agendaMedica: _agenda,
    sesion: _sesion,
  );

  @override
  void dispose() {
    _router.dispose();
    _agenda?.seleccion.dispose();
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
