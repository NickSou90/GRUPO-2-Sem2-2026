import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/pagina_contenido.dart';
import '../../estilos/app_theme.dart';
import 'turnos_consultorio_view_model.dart';

class TurnosConsultorioView extends StatefulWidget {
  const TurnosConsultorioView({super.key, this.repositorio, this.sesion});

  final TurnoRepo? repositorio;
  final SesionActual? sesion;

  @override
  State<TurnosConsultorioView> createState() => _TurnosConsultorioViewState();
}

class _TurnosConsultorioViewState extends State<TurnosConsultorioView> {
  late final TurnosConsultorioViewModel _modelo;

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
    _modelo = TurnosConsultorioViewModel(repo);
    unawaited(_modelo.cargarConsultorios());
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
      titulo: 'Turnos por consultorio',
      descripcion:
          'Filtrá consultorios por nombre o piso y sus turnos por día '
          'de la semana.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_modelo.error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
              child: BannerMensaje(tipo: TipoBanner.error, texto: error),
            ),
          if (_modelo.cargandoConsultorios)
            const Center(child: CircularProgressIndicator())
          else if (_modelo.consultorios.isEmpty)
            _modelo.consultoriosCargados
                ? const Text('No hay consultorios disponibles.')
                : Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => unawaited(_modelo.cargarConsultorios()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  )
          else ...[
            TextField(
              key: const ValueKey('filtro-nombre-consultorio'),
              decoration: const InputDecoration(
                labelText: 'Buscar consultorio',
                hintText: 'Nombre o ubicación',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _modelo.filtrarNombreConsultorio,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            DropdownButtonFormField<int?>(
              key: const ValueKey('filtro-piso-consultorio'),
              initialValue: _modelo.pisoConsultorio,
              decoration: const InputDecoration(labelText: 'Piso'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Todos los pisos'),
                ),
                for (final piso in _modelo.pisosConsultorios)
                  DropdownMenuItem<int?>(
                    value: piso,
                    child: Text('Piso $piso'),
                  ),
              ],
              onChanged: _modelo.buscando
                  ? null
                  : _modelo.filtrarPisoConsultorio,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            if (_modelo.consultoriosFiltrados.isEmpty)
              const Text('No hay consultorios que coincidan con los filtros.')
            else
              DropdownButtonFormField<int>(
                key: const ValueKey('filtro-consultorio'),
                initialValue: _modelo.consultorioId,
                decoration: const InputDecoration(labelText: 'Consultorio'),
                hint: const Text('Seleccioná un consultorio'),
                items: [
                  for (final consultorio in _modelo.consultoriosFiltrados)
                    DropdownMenuItem(
                      value: consultorio.id,
                      child: Text(_etiquetaConsultorio(consultorio)),
                    ),
                ],
                onChanged: _modelo.buscando
                    ? null
                    : _modelo.seleccionarConsultorio,
              ),
            const SizedBox(height: AppTheme.espacioMd),
            DropdownButtonFormField<String>(
              key: const ValueKey('filtro-dia-semana'),
              initialValue: _modelo.diaSemana?.name ?? 'TODOS',
              decoration: const InputDecoration(labelText: 'Día de la semana'),
              items: [
                const DropdownMenuItem(
                  value: 'TODOS',
                  child: Text('Todos los días'),
                ),
                for (final dia in DiaSemana.values)
                  DropdownMenuItem(value: dia.name, child: Text(dia.etiqueta)),
              ],
              onChanged: _modelo.buscando
                  ? null
                  : (valor) => _modelo.seleccionarDia(
                      valor == null || valor == 'TODOS'
                          ? null
                          : DiaSemana.desdeJson(valor),
                    ),
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _modelo.buscando || _modelo.consultorioId == null
                    ? null
                    : () => unawaited(_modelo.buscar()),
                icon: _modelo.buscando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: Text(_modelo.buscando ? 'Buscando…' : 'Buscar turnos'),
              ),
            ),
            const SizedBox(height: AppTheme.espacioLg),
            if (_modelo.busquedaRealizada && _modelo.turnos.isEmpty)
              const Text('No hay turnos para los filtros seleccionados.')
            else
              for (final turno in _modelo.turnos)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.espacioMd),
                  child: _TurnoConsultorioCard(
                    turno: turno,
                    nombreConsultorio: _modelo.etiquetaConsultorio(
                      turno.consultorioId,
                    ),
                    nombreMedico: _modelo.nombreMedico(turno.medicoId),
                    urlFotoMedico: _modelo.urlFotoMedico(turno.medicoId),
                    nombreEspecialidad: _modelo.nombreEspecialidad(
                      turno.especialidadId,
                    ),
                  ),
                ),
          ],
        ],
      ),
    ),
  );

  String _etiquetaConsultorio(Referencia consultorio) {
    final numero = consultorio.numero;
    final nombre = numero == null ? consultorio.texto : 'Consultorio $numero';
    final ubicacion = numero == null || consultorio.texto == nombre
        ? ''
        : ' · ${consultorio.texto}';
    final piso = consultorio.piso == null ? '' : ' · Piso ${consultorio.piso}';
    return '$nombre$ubicacion$piso';
  }
}

class _TurnoConsultorioCard extends StatelessWidget {
  const _TurnoConsultorioCard({
    required this.turno,
    required this.nombreConsultorio,
    required this.nombreMedico,
    required this.nombreEspecialidad,
    this.urlFotoMedico,
  });

  final Turno turno;
  final String nombreConsultorio;
  final String nombreMedico;
  final String nombreEspecialidad;
  final String? urlFotoMedico;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Turno #${turno.id}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text('${turno.diaSemana.etiqueta} · ${turno.franja}'),
          Text('Especialidad: $nombreEspecialidad'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioXs),
            child: Row(
              children: [
                AvatarPersona(
                  key: ValueKey('avatar-medico-turno-${turno.id}'),
                  url: urlFotoMedico,
                  nombre: nombreMedico,
                  radio: AppTheme.radioAvatarListaChico,
                ),
                const SizedBox(width: AppTheme.espacioSm),
                Expanded(
                  child: Text('$nombreConsultorio · Médico: $nombreMedico'),
                ),
              ],
            ),
          ),
          Text('Estado: ${turno.estado.etiqueta}'),
          Text('Cupos: ${turno.capacidadMaxima}'),
        ],
      ),
    ),
  );
}
