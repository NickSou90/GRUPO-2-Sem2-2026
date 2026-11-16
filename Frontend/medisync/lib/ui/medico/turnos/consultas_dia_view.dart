import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../../domain/models/turno.dart' show DiaSemana;
import '../../componentes/avatar_usuario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'agenda_medica.dart';

class ConsultasDiaView extends StatelessWidget {
  const ConsultasDiaView({
    super.key,
    required this.fecha,
    required this.turnos,
    required this.reservas,
    this.onSeleccionarReserva,
  });

  final DateTime? fecha;
  final List<TurnoSemanal> turnos;
  final List<ReservaOrden> reservas;
  final ValueChanged<ReservaOrden>? onSeleccionarReserva;

  @override
  Widget build(BuildContext context) {
    final porId = {for (final turno in turnos) turno.id: turno};
    final consultas =
        reservas
            .where(
              (r) =>
                  fecha != null &&
                  porId.containsKey(r.turnoId) &&
                  DateUtilsAgenda.mismoDia(r.fecha, fecha!),
            )
            .toList()
          ..sort((a, b) {
            final horaA = a.hora;
            final horaB = b.hora;
            if (horaA == null && horaB != null) return 1;
            if (horaA != null && horaB == null) return -1;
            final hora = (horaA ?? '').compareTo(horaB ?? '');
            if (hora != 0) return hora;
            final franja = porId[a.turnoId]!.horaInicio.compareTo(
              porId[b.turnoId]!.horaInicio,
            );
            if (franja != 0) return franja;
            final numero = a.numero.compareTo(b.numero);
            return numero != 0 ? numero : a.turnoId.compareTo(b.turnoId);
          });
    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioMd,
        children: [
          const Text('Consultas del día', style: AppTheme.tituloSeccion),
          if (fecha == null)
            const Text(
              'Seleccioná un día para ver todas sus consultas.',
              style: AppTheme.descripcionPagina,
            )
          else ...[
            Text(
              '${DiaSemana.values[fecha!.weekday - 1].etiqueta} ${DateUtilsAgenda.fechaCorta(fecha!)}',
              style: AppTheme.descripcionPagina,
            ),
            Text(
              '${consultas.length} consultas para este día',
              style: AppTheme.textoAyudaCampo,
            ),
            const Divider(),
            if (consultas.isEmpty)
              const Text('No hay consultas para el día seleccionado.')
            else
              LayoutBuilder(
                // En paneles muy angostos (teléfonos de 320px) se omite la
                // foto: el nombre del paciente tiene prioridad y, con el
                // avatar, se partiría en más líneas.
                builder: (context, restricciones) {
                  final conFoto =
                      restricciones.maxWidth >=
                      AppTheme.anchoMinimoConFotoLista;
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: AppTheme.altoPanelAgenda,
                    ),
                    child: ListView.separated(
                      key: ValueKey(fecha),
                      shrinkWrap: true,
                      primary: false,
                      itemCount: consultas.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final reserva = consultas[index];
                        final turno = porId[reserva.turnoId]!;
                        final puedeAbrir =
                            reserva.id != null && onSeleccionarReserva != null;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: conFoto
                              ? AvatarPersona(
                                  key: ValueKey(
                                    'avatar-paciente-${reserva.id}',
                                  ),
                                  url: reserva.urlFotoPaciente,
                                  nombre: reserva.paciente ?? '',
                                  radio: AppTheme.radioAvatarLista,
                                )
                              : null,
                          title: Text(
                            reserva.paciente ??
                                'Paciente sin nombre disponible',
                            style: AppTheme.etiquetaCampo,
                          ),
                          subtitle: Text(
                            [
                              reserva.hora ?? 'Horario no informado',
                              'Reserva ${reserva.numero}',
                              reserva.especialidad ?? turno.especialidad,
                              reserva.consultorio ?? turno.consultorio,
                            ].whereType<String>().join(' · '),
                            style: AppTheme.textoAyudaCampo,
                          ),
                          trailing: puedeAbrir
                              ? const Icon(Icons.chevron_right)
                              : null,
                          onTap: puedeAbrir
                              ? () => onSeleccionarReserva!(reserva)
                              : null,
                        );
                      },
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}
