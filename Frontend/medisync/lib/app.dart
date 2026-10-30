import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'demo/agenda_medica_demo.dart';
import 'routing/app_router.dart';
import 'ui/medico/turnos/agenda_medica.dart';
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
  final _novedades = NovedadesViewModel();
  late final _agenda = widget.usarAgendaDemo
      ? crearAgendaMedicaDemo()
      : AgendaMedica();
  late final _router = crearAppRouter(
    novedades: _novedades,
    agendaMedica: _agenda,
  );

  @override
  void dispose() {
    _router.dispose();
    _agenda.seleccion.dispose();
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
