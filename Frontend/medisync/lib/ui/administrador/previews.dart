import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../routing/app_router.dart';
import '../../routing/ruta_app.dart';
import '../estilos/app_theme.dart';

@Preview(
  name: 'Inicio admin · móvil',
  group: 'Administrador',
  size: Size(320, 800),
)
@Preview(
  name: 'Inicio admin · web',
  group: 'Administrador',
  size: Size(1280, 900),
)
Widget inicioAdminPreview() => const _AdminPreview(ruta: RutaApp.administrador);

@Preview(name: 'Módulo admin', group: 'Administrador', size: Size(564, 800))
Widget moduloAdminPreview() =>
    const _AdminPreview(ruta: RutaApp.adminAltaConsultorios);

@Preview(name: 'Inicio paciente', group: 'Paciente', size: Size(1280, 900))
@Preview(
  name: 'Inicio paciente · móvil',
  group: 'Paciente',
  size: Size(320, 800),
)
Widget inicioPacientePreview() => const _AdminPreview(ruta: RutaApp.paciente);

@Preview(
  name: 'Novedades funcionario',
  group: 'Funcionario',
  size: Size(564, 800),
)
Widget novedadesFuncionarioPreview() =>
    const _AdminPreview(ruta: RutaApp.funcionarioNovedades);

@Preview(name: 'Turnos médico', group: 'Médico', size: Size(564, 800))
Widget turnosMedicoPreview() => const _AdminPreview(ruta: RutaApp.medicoTurnos);

class _AdminPreview extends StatefulWidget {
  const _AdminPreview({required this.ruta});

  final RutaApp ruta;

  @override
  State<_AdminPreview> createState() => _AdminPreviewState();
}

class _AdminPreviewState extends State<_AdminPreview> {
  late final _router = crearAppRouter(ubicacionInicial: widget.ruta.path);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(theme: AppTheme.claro, routerConfig: _router);
  }
}
