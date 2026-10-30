import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class InicioMedicoView extends StatelessWidget {
  const InicioMedicoView({super.key});

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: 'Inicio de médico',
    child: Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioMd,
        children: [
          const Text(
            'Entrá a Mis turnos, elegí un día de la semana y seleccioná una consulta para registrar sus datos y otorgar un pase si corresponde.',
          ),
          FilledButton.icon(
            onPressed: () => context.goNamed(RutaApp.medicoTurnos.name),
            icon: const Icon(Icons.calendar_month_outlined),
            label: const Text('Ir a Mis turnos'),
          ),
        ],
      ),
    ),
  );
}
