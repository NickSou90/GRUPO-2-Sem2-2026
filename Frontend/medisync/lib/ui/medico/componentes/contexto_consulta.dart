import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class ContextoConsulta extends StatelessWidget {
  const ContextoConsulta({super.key, required this.reserva});

  final ReservaOrden reserva;

  @override
  Widget build(BuildContext context) => Tarjeta(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioXs,
      children: [
        Text(
          'Consulta · número ${reserva.numero}',
          style: AppTheme.tituloSeccion,
        ),
        if (reserva.paciente != null)
          Text(reserva.paciente!, style: AppTheme.etiquetaCampo),
        if (reserva.cedulaPaciente != null)
          Text(
            'Cédula: ${reserva.cedulaPaciente}',
            style: AppTheme.textoAyudaCampo,
          ),
        Text(
          '${reserva.fecha.day}/${reserva.fecha.month}/${reserva.fecha.year}'
          '${reserva.hora == null ? '' : ' · ${reserva.hora}'}',
          style: AppTheme.textoAyudaCampo,
        ),
        if (reserva.especialidad != null)
          Text(reserva.especialidad!, style: AppTheme.textoAyudaCampo),
      ],
    ),
  );
}
