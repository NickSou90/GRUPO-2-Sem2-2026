import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import 'habilitar_turno_view_model.dart';

class HabilitarTurnoView extends StatefulWidget {
  const HabilitarTurnoView({super.key, this.repositorio, this.sesion});

  final TurnoRepo? repositorio;
  final SesionActual? sesion;

  @override
  State<HabilitarTurnoView> createState() => _HabilitarTurnoViewState();
}

class _HabilitarTurnoViewState extends State<HabilitarTurnoView> {
  late final HabilitarTurnoViewModel _modelo;

  @override
  void initState() {
    super.initState();
    final repo =
        widget.repositorio ??
        TurnoRepoHttp(
          ApiClient(
            tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
          ),
        );
    _modelo = HabilitarTurnoViewModel(repo);
    unawaited(_modelo.cargar());
  }

  @override
  void dispose() {
    _modelo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _modelo,
    builder: (context, _) => PaginaContenido(
      titulo: 'Habilitar turno',
      descripcion:
          'Selecciona un turno suspendido temporalmente. Puedes mantener o '
          'modificar su día y franja horaria semanal.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_modelo.error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
              child: BannerMensaje(tipo: TipoBanner.error, texto: error),
            ),
          if (_modelo.mensaje case final mensaje?)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
              child: BannerMensaje(tipo: TipoBanner.exito, texto: mensaje),
            ),
          if (_modelo.cargando)
            const Center(child: CircularProgressIndicator())
          else if (_modelo.error != null && _modelo.turnos.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => unawaited(_modelo.cargar()),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            )
          else if (_modelo.turnos.isEmpty)
            const Text('No hay turnos suspendidos temporalmente.')
          else
            for (final turno in _modelo.turnos)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                child: _TurnoSuspendidoCard(
                  key: ValueKey('habilitar-turno-${turno.id}'),
                  turno: turno,
                  habilitando: _modelo.turnoEnProceso == turno.id,
                  bloqueado: _modelo.turnoEnProceso != null,
                  onHabilitar:
                      ({
                        required diaSemana,
                        required horaInicio,
                        required horaFin,
                      }) => _modelo.habilitar(
                        turnoId: turno.id,
                        diaSemana: diaSemana,
                        horaInicio: horaInicio,
                        horaFin: horaFin,
                      ),
                ),
              ),
        ],
      ),
    ),
  );
}

typedef _HabilitarTurno = Future<void> Function({
  required DiaSemana diaSemana,
  required TimeOfDay horaInicio,
  required TimeOfDay horaFin,
});

class _TurnoSuspendidoCard extends StatefulWidget {
  const _TurnoSuspendidoCard({
    super.key,
    required this.turno,
    required this.habilitando,
    required this.bloqueado,
    required this.onHabilitar,
  });

  final Turno turno;
  final bool habilitando;
  final bool bloqueado;
  final _HabilitarTurno onHabilitar;

  @override
  State<_TurnoSuspendidoCard> createState() => _TurnoSuspendidoCardState();
}

class _TurnoSuspendidoCardState extends State<_TurnoSuspendidoCard> {
  late DiaSemana _diaSemana;
  late TimeOfDay _horaInicio;
  late TimeOfDay _horaFin;

  @override
  void initState() {
    super.initState();
    _diaSemana = widget.turno.diaSemana;
    _horaInicio = _parseHora(widget.turno.horaInicio);
    _horaFin = _parseHora(widget.turno.horaFin);
  }

  static TimeOfDay _parseHora(String hora) {
    final partes = hora.split(':');
    return TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1]));
  }

  Future<void> _elegirHora({required bool inicio}) async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: inicio ? _horaInicio : _horaFin,
    );
    if (elegida == null || !mounted) return;
    setState(() {
      if (inicio) {
        _horaInicio = elegida;
      } else {
        _horaFin = elegida;
      }
    });
  }

  Future<void> _habilitar() => widget.onHabilitar(
    diaSemana: _diaSemana,
    horaInicio: _horaInicio,
    horaFin: _horaFin,
  );

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Turno #${widget.turno.id}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            'Consultorio ${widget.turno.consultorioId} · '
            'Médico ${widget.turno.medicoId}',
          ),
          const SizedBox(height: AppTheme.espacioMd),
          DropdownButtonFormField<DiaSemana>(
            initialValue: _diaSemana,
            decoration: const InputDecoration(labelText: 'Día semanal'),
            items: [
              for (final dia in DiaSemana.values)
                DropdownMenuItem(value: dia, child: Text(dia.etiqueta)),
            ],
            onChanged: widget.bloqueado
                ? null
                : (dia) {
                    if (dia != null) setState(() => _diaSemana = dia);
                  },
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Wrap(
            spacing: AppTheme.espacioSm,
            runSpacing: AppTheme.espacioSm,
            children: [
              OutlinedButton.icon(
                onPressed: widget.bloqueado
                    ? null
                    : () => _elegirHora(inicio: true),
                icon: const Icon(Icons.schedule),
                label: Text('Inicio: ${_textoHora(_horaInicio)}'),
              ),
              OutlinedButton.icon(
                onPressed: widget.bloqueado
                    ? null
                    : () => _elegirHora(inicio: false),
                icon: const Icon(Icons.schedule),
                label: Text('Fin: ${_textoHora(_horaFin)}'),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(
            'Las horas deben estar en punto o y media. El sistema verificará '
            'que el médico y el consultorio estén disponibles.',
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: widget.bloqueado ? null : _habilitar,
              icon: widget.habilitando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.event_available_outlined),
              label: Text(
                widget.habilitando ? 'Habilitando…' : 'Habilitar turno',
              ),
            ),
          ),
        ],
      ),
    ),
  );

  static String _textoHora(TimeOfDay hora) =>
      '${hora.hour.toString().padLeft(2, '0')}:'
      '${hora.minute.toString().padLeft(2, '0')}';
}
