import 'package:flutter/material.dart';

import '../../../domain/models/agenda.dart';
import '../../../domain/models/turno.dart' show DiaSemana;
import '../../componentes/avatar_usuario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'agenda_medica.dart';
import '../../../l10n/idioma_app.dart';

/// «Reservas de ese día» de «Mis turnos»: quién reservó en cada turno del
/// día elegido, agrupado por turno (franja, especialidad y consultorio).
/// Es solo de lectura: las consultas se cargan desde «Crear consulta».
class ConsultasDiaView extends StatelessWidget {
  const ConsultasDiaView({
    super.key,
    required this.fecha,
    required this.turnos,
    required this.reservas,
    this.onVerHistoria,
  });

  final DateTime? fecha;
  final List<TurnoSemanal> turnos;
  final List<ReservaOrden> reservas;

  /// Abre la historia clínica del paciente de la reserva; null → sin botón.
  final ValueChanged<ReservaOrden>? onVerHistoria;

  static String get titulo => textosActuales.medReservasDeEseDia;

  static int _porHoraYNumero(ReservaOrden a, ReservaOrden b) {
    final horaA = a.hora;
    final horaB = b.hora;
    if (horaA == null && horaB != null) return 1;
    if (horaA != null && horaB == null) return -1;
    final hora = (horaA ?? '').compareTo(horaB ?? '');
    return hora != 0 ? hora : a.numero.compareTo(b.numero);
  }

  @override
  Widget build(BuildContext context) {
    final dia = fecha;
    final turnosDelDia = [...turnos]
      ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));
    final porTurno = <int, List<ReservaOrden>>{
      for (final turno in turnosDelDia)
        turno.id: [
          for (final reserva in reservas)
            if (dia != null &&
                reserva.turnoId == turno.id &&
                DateUtilsAgenda.mismoDia(reserva.fecha, dia))
              reserva,
        ]..sort(_porHoraYNumero),
    };
    final total = porTurno.values.fold<int>(0, (suma, l) => suma + l.length);

    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioMd,
        children: [
          Text(titulo, style: AppTheme.tituloSeccion),
          if (dia == null)
            Text(
              textosActuales.medSeleccionaDia,
              style: AppTheme.descripcionPagina,
            )
          else ...[
            Text(
              '${DiaSemana.values[dia.weekday - 1].etiqueta} '
              '${DateUtilsAgenda.fechaCorta(dia)}',
              style: AppTheme.descripcionPagina,
            ),
            Text(
              textosActuales.medReservasDia(total),
              style: AppTheme.textoAyudaCampo,
            ),
            const Divider(),
            if (turnosDelDia.isEmpty)
              Text(textosActuales.medSinTurnosDia)
            else
              LayoutBuilder(
                // En paneles muy angostos (teléfonos de 320px) se omite la
                // foto: el nombre del paciente tiene prioridad.
                builder: (context, restricciones) {
                  final conFoto =
                      restricciones.maxWidth >=
                      AppTheme.anchoMinimoConFotoLista;
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: AppTheme.altoPanelAgenda,
                    ),
                    child: ListView(
                      key: ValueKey(dia),
                      shrinkWrap: true,
                      primary: false,
                      children: [
                        for (final (i, turno) in turnosDelDia.indexed) ...[
                          if (i > 0) const Divider(height: AppTheme.espacioLg),
                          _GrupoTurno(
                            turno: turno,
                            reservas: porTurno[turno.id]!,
                            conFoto: conFoto,
                            onVerHistoria: onVerHistoria,
                          ),
                        ],
                      ],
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

/// Un turno del día con sus reservas; cada una puede abrir la historia
/// clínica de su paciente.
class _GrupoTurno extends StatelessWidget {
  const _GrupoTurno({
    required this.turno,
    required this.reservas,
    required this.conFoto,
    this.onVerHistoria,
  });

  final TurnoSemanal turno;
  final List<ReservaOrden> reservas;
  final bool conFoto;
  final ValueChanged<ReservaOrden>? onVerHistoria;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey('grupo-turno-${turno.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
             Icon(Icons.schedule, size: 18, color: AppTheme.paleta(context).primario),
            const SizedBox(width: AppTheme.espacioXs),
            Expanded(
              child: Text(
                [
                  textosActuales.medTurnoHorario(turno.horaInicio, turno.horaFin),
                  turno.especialidad,
                  turno.consultorio,
                ].whereType<String>().join(' · '),
                style: AppTheme.etiquetaCampo,
              ),
            ),
            Text(
              '${reservas.length}',
              style: AppTheme.textoAyudaCampo,
              semanticsLabel:
                  textosActuales.medReservasCantidad(reservas.length),
            ),
          ],
        ),
        if (reservas.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: AppTheme.espacioXs),
            child: Text(
              textosActuales.medNadieReservo,
              style: AppTheme.textoAyudaCampo,
            ),
          )
        else
          for (final reserva in reservas)
            ListTile(
              key: ValueKey('reserva-dia-${reserva.id}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: conFoto
                  ? AvatarPersona(
                      key: ValueKey('avatar-paciente-${reserva.id}'),
                      url: reserva.urlFotoPaciente,
                      nombre: reserva.paciente ?? '',
                      radio: AppTheme.radioAvatarLista,
                    )
                  : null,
              title: Text(
                reserva.paciente ?? textosActuales.medPacienteSinNombre,
                style: AppTheme.etiquetaCampo,
              ),
              subtitle: Text(
                [
                  reserva.hora ?? textosActuales.medHorarioNoInformado,
                  textosActuales.medNumeroDato(reserva.numero),
                  if (reserva.cedulaPaciente case final ci?) textosActuales.medCiDato(ci),
                ].join(' · '),
                style: AppTheme.textoAyudaCampo,
              ),
              trailing: _acciones(context, reserva),
            ),
      ],
    );
  }
}

extension on _GrupoTurno {
  /// Estado de la reserva y, si se puede, el acceso a la historia clínica.
  Widget? _acciones(BuildContext context, ReservaOrden reserva) {
    final verHistoria = onVerHistoria;
    final insignia = reserva.estado == null
        ? null
        : _InsigniaEstado(emitida: reserva.emitida);
    if (verHistoria == null || reserva.pacienteId == null) return insignia;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?insignia,
        IconButton(
          key: ValueKey('historia-paciente-${reserva.id}'),
          tooltip: textosActuales.medVerHistoriaClinica,
          onPressed: () => verHistoria(reserva),
          icon:  Icon(Icons.history_edu, color: AppTheme.paleta(context).primario),
        ),
      ],
    );
  }
}

/// «Orden emitida» / «Reservada».
class _InsigniaEstado extends StatelessWidget {
  const _InsigniaEstado({required this.emitida});

  final bool emitida;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: AppTheme.paddingInsigniaContador,
      decoration: BoxDecoration(
        color: emitida
            ? esquema.primaryContainer
            : esquema.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        emitida ? textosActuales.medOrdenEmitida : textosActuales.medReservada,
        style: AppTheme.textoEtiquetaEstado.copyWith(
          color: emitida
              ? esquema.onPrimaryContainer
              : esquema.onTertiaryContainer,
        ),
      ),
    );
  }
}
