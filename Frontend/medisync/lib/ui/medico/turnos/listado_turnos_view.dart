import 'package:flutter/material.dart';

import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/turno_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/agenda.dart';
import '../../../domain/models/turno.dart' show DiaSemana;
import '../../componentes/mostrar_al_aparecer.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'agenda_medica.dart';
import 'consultas_dia_view.dart';
import 'turnos_asignados_view.dart';

class ListadoTurnosView extends StatefulWidget {
  const ListadoTurnosView({
    super.key,
    this.sesion,
    this.agenda,
    this.embebido = false,
    this.controlesAgenda,
    this.minimoConsultas,
    this.maximoConsultas,
    this.consultasDisponibles = true,
    this.cargandoConsultas = false,
    this.repositorio,
    this.repositorioEspecialidades,
    this.medicoId,
    this.turnos = const [],
    this.reservas = const [],
    this.seleccion,
    this.onVerHistoria,
  });

  static const tituloSemana = 'Turnos de la semana';

  /// Abre la historia clínica del paciente de una reserva; null → sin botón.
  final ValueChanged<ReservaOrden>? onVerHistoria;

  final SesionActual? sesion;
  final AgendaMedica? agenda;
  final bool embebido;
  final Widget? controlesAgenda;
  final int? minimoConsultas;
  final int? maximoConsultas;
  final bool consultasDisponibles;
  final bool cargandoConsultas;
  final TurnoRepo? repositorio;
  final EspecialidadRepository? repositorioEspecialidades;
  final int? medicoId;
  final List<TurnoSemanal> turnos;
  final List<ReservaOrden> reservas;
  final SeleccionAgendaMedica? seleccion;

  @override
  State<ListadoTurnosView> createState() => _ListadoTurnosViewState();
}

class _ListadoTurnosViewState extends State<ListadoTurnosView> {
  late final _seleccion = widget.seleccion ?? SeleccionAgendaMedica();
  late final _poseeSeleccion = widget.seleccion == null;

  @override
  void dispose() {
    if (_poseeSeleccion) _seleccion.dispose();
    super.dispose();
  }

  bool _correspondeAlDia(TurnoSemanal turno, DateTime fecha) {
    final dia = turno.diaSemana
        .trim()
        .toUpperCase()
        .replaceAll('É', 'E')
        .replaceAll('Á', 'A');
    return dia == DiaSemana.values[fecha.weekday - 1].name;
  }

  String _etiquetaDia(DateTime fecha) =>
      '${DiaSemana.values[fecha.weekday - 1].etiqueta} ${DateUtilsAgenda.fechaCorta(fecha)}';

  Future<void> _elegirSemana() async {
    final fecha = _seleccion.fecha;
    final elegida = await showDatePicker(
      context: context,
      initialDate: fecha,
      firstDate: DateTime(fecha.year - 100),
      lastDate: DateTime(fecha.year + 100, 12, 31),
      helpText: 'Seleccionar una semana',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      fieldLabelText: 'Fecha de la semana',
      errorFormatText: 'Ingresa una fecha válida.',
      errorInvalidText: 'Selecciona una fecha disponible.',
    );
    if (mounted && elegida != null) _seleccion.cambiarSemana(elegida);
  }

  Widget _selectorSemana(bool compacto) {
    final inicio = _seleccion.inicioSemana;
    final controles = Row(
      children: [
        IconButton(
          tooltip: 'Semana anterior',
          onPressed: () => _seleccion.cambiarSemana(
            DateTime(inicio.year, inicio.month, inicio.day - 7),
          ),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Tooltip(
            message: 'Elegir semana',
            child: OutlinedButton(
              onPressed: _elegirSemana,
              child: Text(
                'Semana del ${DateUtilsAgenda.fechaCorta(inicio)} al ${DateUtilsAgenda.fechaCorta(_seleccion.finSemana)}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Semana siguiente',
          onPressed: () => _seleccion.cambiarSemana(
            DateTime(inicio.year, inicio.month, inicio.day + 7),
          ),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
    final actual = TextButton(
      onPressed: () => _seleccion.cambiarSemana(DateTime.now()),
      child: const Text('Esta semana'),
    );
    return compacto
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [controles, actual],
          )
        : Row(
            children: [
              Expanded(child: controles),
              actual,
            ],
          );
  }

  Widget _panelDias(
    List<DateTime> dias,
    List<TurnoSemanal> turnos,
    Map<DateTime, int> consultasPorDia, {
    required bool hayDiasConTurnos,
  }) => Tarjeta(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        const Text(
          ListadoTurnosView.tituloSemana,
          style: AppTheme.tituloSeccion,
        ),
        if (!widget.consultasDisponibles)
          Text(
            widget.cargandoConsultas ? 'Cargando las reservas de la semana…' : 'No se pueden calcular las reservas de la semana. Vuelve a intentarlo.',
          )
        else if (dias.isEmpty && hayDiasConTurnos)
          const Text(
            'No hay días que cumplan el rango de reservas en esta semana.',
          )
        else if (dias.isEmpty)
          const Text('No tienes turnos habilitados para esta semana.')
        else
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: AppTheme.altoPanelAgenda,
            ),
            child: ListView.separated(
              key: ValueKey(_seleccion.inicioSemana),
              shrinkWrap: true,
              primary: false,
              itemCount: dias.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppTheme.espacioSm),
              itemBuilder: (context, index) {
                final fecha = dias[index];
                final seleccionado = _seleccion.diaSeleccionado == fecha;
                final turnosDia = turnos
                    .where((t) => _correspondeAlDia(t, fecha))
                    .toList();
                final cantidad = consultasPorDia[fecha]!;
                return ListTile(
                  selected: seleccionado,
                  selectedTileColor: AppTheme.paleta(context).primarioSuave,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                    side: BorderSide(
                      color: seleccionado ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
                      width: AppTheme.grosorBordeSeleccion,
                    ),
                  ),
                  contentPadding: const EdgeInsets.all(AppTheme.espacioSm),
                  title: Text(
                    _etiquetaDia(fecha),
                    style: AppTheme.etiquetaCampo,
                  ),
                  subtitle: Text(
                    '${turnosDia.length} ${turnosDia.length == 1 ? 'turno' : 'turnos'}'
                    ' · $cantidad ${cantidad == 1 ? 'reserva' : 'reservas'}',
                    style: AppTheme.textoAyudaCampo,
                  ),
                  trailing: seleccionado
                      ?  Icon(Icons.check_circle, color: AppTheme.paleta(context).primario)
                      : null,
                  onTap: () => _seleccion.seleccionarDia(fecha),
                );
              },
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) =>
      widget.agenda?.repositorio != null ||
          widget.medicoId == null &&
              widget.seleccion == null &&
              widget.turnos.isEmpty &&
              widget.reservas.isEmpty
      ? TurnosAsignadosView(
          agenda: widget.agenda,
          sesion: widget.sesion,
          repositorio: widget.repositorio,
          repositorioEspecialidades: widget.repositorioEspecialidades,
          onVerHistoria: widget.onVerHistoria,
        )
      : AnimatedBuilder(
          animation: _seleccion,
          builder: (context, _) {
            final turnos = widget.turnos
                .where(
                  (t) =>
                      widget.medicoId != null &&
                      t.medicoId == widget.medicoId &&
                      t.estado == EstadoTurno.habilitado,
                )
                .toList();
            final inicio = _seleccion.inicioSemana;
            final diasConTurnos =
                <DateTime>[
                      for (var i = 0; i < 7; i++)
                        DateTime(inicio.year, inicio.month, inicio.day + i),
                    ]
                    .where(
                      (fecha) => turnos.any((t) => _correspondeAlDia(t, fecha)),
                    )
                    .toList();
            final consultasPorDia = <DateTime, int>{
              if (widget.consultasDisponibles)
                for (final fecha in diasConTurnos)
                  fecha: widget.reservas
                      .where(
                        (reserva) =>
                            DateUtilsAgenda.mismoDia(reserva.fecha, fecha) &&
                            turnos.any(
                              (turno) =>
                                  turno.id == reserva.turnoId &&
                                  _correspondeAlDia(turno, fecha),
                            ),
                      )
                      .length,
            };
            final dias = diasConTurnos.where((fecha) {
              final cantidad = consultasPorDia[fecha];
              return cantidad != null &&
                  (widget.minimoConsultas == null ||
                      cantidad >= widget.minimoConsultas!) &&
                  (widget.maximoConsultas == null ||
                      cantidad <= widget.maximoConsultas!);
            }).toList();
            final seleccionado = dias
                .where((d) => d == _seleccion.diaSeleccionado)
                .firstOrNull;
            return LayoutBuilder(
              builder: (context, constraints) => _envolverContenido(
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTheme.anchoContenido,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(
                        constraints.maxWidth < AppTheme.anchoFormulario
                            ? AppTheme.espacioMd
                            : AppTheme.espacioLg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppTheme.espacioLg,
                        children: [
                          if (!widget.embebido)
                            const Text(
                              'Mis turnos',
                              style: AppTheme.tituloPagina,
                            ),
                          const Text(
                            'Elige un día para ver quién reservó en cada '
                            'turno. Las consultas se cargan desde «Crear '
                            'consulta».',
                            style: AppTheme.descripcionPagina,
                          ),
                          _selectorSemana(
                            constraints.maxWidth < AppTheme.anchoFormulario,
                          ),
                          if (widget.controlesAgenda != null)
                            widget.controlesAgenda!,
                          LayoutBuilder(
                            builder: (context, paneles) {
                              final izquierda = _panelDias(
                                dias,
                                turnos,
                                consultasPorDia,
                                hayDiasConTurnos: diasConTurnos.isNotEmpty,
                              );
                              // Al elegir un día se lleva a la vista su
                              // detalle (en pantallas angostas queda debajo
                              // de la lista); no al entrar con uno ya elegido.
                              final derecha = MostrarAlAparecer(
                                clave: seleccionado,
                                alAparecer: false,
                                activo: seleccionado != null,
                                child: ConsultasDiaView(
                                  fecha: seleccionado,
                                  turnos: turnos
                                      .where(
                                        (t) =>
                                            seleccionado != null &&
                                            _correspondeAlDia(t, seleccionado),
                                      )
                                      .toList(),
                                  reservas: widget.reservas,
                                  onVerHistoria: widget.onVerHistoria,
                                ),
                              );
                              return paneles.maxWidth <
                                      AppTheme.anchoAgendaDosPaneles
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      spacing: AppTheme.espacioMd,
                                      children: [izquierda, derecha],
                                    )
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      spacing: AppTheme.espacioLg,
                                      children: [
                                        Expanded(child: izquierda),
                                        Expanded(child: derecha),
                                      ],
                                    );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
  Widget _envolverContenido(Widget contenido) =>
      widget.embebido ? contenido : SingleChildScrollView(child: contenido);
}
