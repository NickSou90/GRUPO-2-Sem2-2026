import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class ListadoTurnosView extends StatelessWidget {
  const ListadoTurnosView({
    super.key,
    this.medicoId,
    this.turnos = const [],
    this.reservas = const [],
  });

  final int? medicoId;
  final List<TurnoSemanal> turnos;
  final List<ReservaOrden> reservas;

  @override
  Widget build(BuildContext context) {
    final propios = turnos
        .where(
          (turno) =>
              medicoId != null &&
              turno.medicoId == medicoId &&
              turno.estado == EstadoTurno.habilitado,
        )
        .toList();
    return PaginaContenido(
      titulo: 'Mis turnos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (propios.isEmpty)
            const Tarjeta(child: Text('No hay turnos disponibles.')),
          for (final turno in propios)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
              child: Tarjeta(
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  key: ValueKey(turno.id),
                  title: Text(
                    '${turno.diaSemana} · ${turno.horaInicio}–${turno.horaFin}',
                  ),
                  subtitle: Text(
                    [
                      turno.especialidad,
                      turno.consultorio,
                    ].whereType<String>().join(' · '),
                  ),
                  children: [
                    if (!reservas.any((reserva) => reserva.turnoId == turno.id))
                      const ListTile(
                        title: Text('Este turno no tiene reservas.'),
                      ),
                    for (final reserva in reservas.where(
                      (reserva) => reserva.turnoId == turno.id,
                    ))
                      ListTile(
                        title: Text(
                          'Reserva ${reserva.numero}${reserva.paciente == null ? '' : ' · ${reserva.paciente}'}',
                        ),
                        subtitle: Text(
                          '${reserva.fecha.day}/${reserva.fecha.month}/${reserva.fecha.year}${reserva.hora == null ? '' : ' · ${reserva.hora}'}',
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
