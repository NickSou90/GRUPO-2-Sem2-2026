import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class ContextoConsulta extends StatelessWidget {
  const ContextoConsulta({
    super.key,
    required this.reserva,
    this.onVerHistoria,
  });

  final ReservaOrden reserva;

  /// Abre la historia clínica del paciente; null → sin el botón.
  final VoidCallback? onVerHistoria;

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
          Row(
            children: [
              AvatarPersona(
                key: const Key('avatar-paciente-consulta'),
                url: reserva.urlFotoPaciente,
                nombre: reserva.paciente!,
                radio: AppTheme.radioAvatarLista,
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Expanded(
                child: Text(reserva.paciente!, style: AppTheme.etiquetaCampo),
              ),
            ],
          ),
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
        if (onVerHistoria case final verHistoria?)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('contexto-ver-historia'),
              onPressed: verHistoria,
              icon: const Icon(Icons.history_edu),
              label: const Text('Ver historia clínica'),
            ),
          ),
      ],
    ),
  );
}
