import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../estilos/app_theme.dart';

class InicioPacienteView extends StatelessWidget {
  const InicioPacienteView({super.key, this.novedades, this.proximaConsulta});

  final NovedadesViewModel? novedades;
  final ReservaOrden? proximaConsulta;

  Widget _consulta(BuildContext context) {
    final consulta = proximaConsulta;
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.event_outlined,
            size: 40,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          Text(
            'Próxima consulta',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          if (consulta == null)
            const Text('No hay próximas consultas disponibles.')
          else ...[
            Text('Médico: ${consulta.medico ?? 'No disponible'}'),
            Text('Especialidad: ${consulta.especialidad ?? 'No disponible'}'),
            Text(
              'Fecha: ${consulta.fecha.day}/${consulta.fecha.month}/${consulta.fecha.year}',
            ),
            Text('Hora: ${consulta.hora ?? 'No disponible'}'),
            Text('Consultorio: ${consulta.consultorio ?? 'No disponible'}'),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: 'Inicio de paciente',
    descripcion: 'Tu espacio de atención y novedades institucionales.',
    child: LayoutBuilder(
      builder: (context, constraints) {
        final seccionNovedades = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Novedades institucionales',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            ListaNovedades(modelo: novedades),
          ],
        );
        if (constraints.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _consulta(context),
              const SizedBox(height: AppTheme.espacioLg),
              seccionNovedades,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _consulta(context)),
            const SizedBox(width: AppTheme.espacioLg),
            Expanded(child: seccionNovedades),
          ],
        );
      },
    ),
  );
}
