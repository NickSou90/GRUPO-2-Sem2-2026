import 'package:flutter/material.dart';

import '../../../data/repositories/estadisticas_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/estadisticas_porcentajes.dart';
import '../../../domain/models/reserva_por_mes.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';
import 'grafico_torta.dart';
import '../../../l10n/idioma_app.dart';
import '../../../l10n/fechas.dart' show nombresMeses;

class EstadisticasAdminView extends StatefulWidget {
  const EstadisticasAdminView({
    super.key,
    this.repositorio,
    this.sesion,
    this.fechaInicial,
  });

  final EstadisticasRepository? repositorio;
  final SesionActual? sesion;
  final DateTime? fechaInicial;

  @override
  State<EstadisticasAdminView> createState() => _EstadisticasAdminViewState();
}

class _EstadisticasAdminViewState extends State<EstadisticasAdminView> {
  /// Meses con mayúscula inicial en el idioma activo («Enero» / «January»).
  static List<String> get _meses => [
    for (final mes in nombresMeses) '${mes[0].toUpperCase()}${mes.substring(1)}',
  ];

  EstadisticasRepository? _repositorio;
  EstadisticasRepository get _repo => _repositorio ??=
      widget.repositorio ?? crearEstadisticasRepository(sesion: widget.sesion);

  int _anioInicio = 0;
  int _mesInicio = 1;
  int _anioFin = 0;
  int _mesFin = 1;
  int _idSolicitud = 0;
  List<ReservaPorMes> _reservas = const [];
  bool _cargando = true;
  String? _error;

  ReservasCanceladas? _canceladas;
  OcupacionCupos? _cupos;
  UsoCanales? _usoCanales;
  bool _cargandoPorcentajes = true;
  String? _errorPorcentajes;

  bool get _periodoValido =>
      DateTime(
        _anioInicio,
        _mesInicio,
      ).compareTo(DateTime(_anioFin, _mesFin)) <=
      0;

  @override
  void initState() {
    super.initState();
    final ahora = widget.fechaInicial ?? DateTime.now();
    _anioInicio = ahora.year;
    _mesInicio = 1;
    _anioFin = ahora.year;
    _mesFin = ahora.month;
    _cargarReservas();
  }

  Future<void> _cargarReservas() async {
    final solicitud = ++_idSolicitud;
    if (!_periodoValido) {
      setState(() {
        _cargando = false;
        _error = textosActuales.admMesInicialInvalido;
      });
      return;
    }

    setState(() {
      _cargando = true;
      _error = null;
    });
    _cargarPorcentajes(solicitud);
    try {
      final reservas = await _repo.reservasPorPeriodo(
        desde: DateTime(_anioInicio, _mesInicio),
        hasta: DateTime(_anioFin, _mesFin),
      );
      if (!mounted || solicitud != _idSolicitud) return;
      setState(() => _reservas = reservas);
    } on ApiError catch (error) {
      if (mounted && solicitud == _idSolicitud) {
        setState(() => _error = error.mensajeDeBackend);
      }
    } on FormatException catch (error) {
      if (mounted && solicitud == _idSolicitud) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted && solicitud == _idSolicitud) {
        setState(() => _cargando = false);
      }
    }
  }

  /// Estadísticas en porcentaje (gráficos de torta) del mismo período, del
  /// primer día del mes inicial al último día del mes final. El uso de
  /// canales no depende del período.
  Future<void> _cargarPorcentajes(int solicitud) async {
    setState(() {
      _cargandoPorcentajes = true;
      _errorPorcentajes = null;
    });
    final desde = DateTime(_anioInicio, _mesInicio);
    final hasta = DateTime(_anioFin, _mesFin + 1, 0);
    try {
      final resultados = await Future.wait<Object>([
        _repo.reservasCanceladas(desde: desde, hasta: hasta),
        _repo.ocupacionCupos(desde: desde, hasta: hasta),
        _repo.usoCanales(),
      ]);
      if (!mounted || solicitud != _idSolicitud) return;
      setState(() {
        _canceladas = resultados[0] as ReservasCanceladas;
        _cupos = resultados[1] as OcupacionCupos;
        _usoCanales = resultados[2] as UsoCanales;
      });
    } on ApiError catch (error) {
      if (mounted && solicitud == _idSolicitud) {
        setState(() => _errorPorcentajes = error.mensajeDeBackend);
      }
    } on FormatException catch (error) {
      if (mounted && solicitud == _idSolicitud) {
        setState(() => _errorPorcentajes = error.message);
      }
    } finally {
      if (mounted && solicitud == _idSolicitud) {
        setState(() => _cargandoPorcentajes = false);
      }
    }
  }

  void _cambiarFiltro(VoidCallback cambiar) {
    setState(cambiar);
    _cargarReservas();
  }

  String _etiquetaMes(ReservaPorMes reserva) =>
      '${_meses[reserva.mes - 1]} ${reserva.anio}';

  String _etiquetaPeriodo() {
    final inicio = '${_meses[_mesInicio - 1]} $_anioInicio';
    final fin = '${_meses[_mesFin - 1]} $_anioFin';
    return inicio == fin ? inicio : '$inicio – $fin';
  }

  @override
  Widget build(BuildContext context) {
    final anios = List<int>.generate(101, (index) => 2000 + index);
    final total = _reservas.fold<int>(
      0,
      (suma, reserva) => suma + reserva.cantidadReservas,
    );
    final maximo = _reservas.fold<int>(
      0,
      (mayor, reserva) =>
          reserva.cantidadReservas > mayor ? reserva.cantidadReservas : mayor,
    );

    return SeccionAdminView(
      seccion: SeccionAdmin.estadisticas,
      mostrarEncabezado: false,
      contenido: Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              textosActuales.admEstadisticas,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTheme.espacioXs),
            Text(
              textosActuales.admEstadisticasExplicacion,
              style: AppTheme.descripcionPagina,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            _filtros(anios),
            if (!_periodoValido) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _AvisoEstadisticas(
                texto: textosActuales.admMesInicialInvalido,
                esError: true,
              ),
            ],
            if (_error != null && _periodoValido) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _AvisoEstadisticas(texto: _error!, esError: true),
            ],
            if (_cargando) ...[
              const SizedBox(height: AppTheme.espacioMd),
              const LinearProgressIndicator(),
            ],
            if (_error != null && _reservas.isEmpty && _periodoValido) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _cargando ? null : _cargarReservas,
                  icon: const Icon(Icons.refresh),
                  label: Text(textosActuales.comunReintentar),
                ),
              ),
            ],
            if (!_cargando && _periodoValido && _error == null) ...[
              const SizedBox(height: AppTheme.espacioLg),
              Tarjeta(
                padding: const EdgeInsets.all(AppTheme.espacioMd),
                child: Row(
                  children: [
                     Icon(
                      Icons.calendar_month_outlined,
                      color: AppTheme.paleta(context).primario,
                    ),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            textosActuales.admReservasPeriodo,
                            style: AppTheme.textoAyudaCampo,
                          ),
                          const SizedBox(height: AppTheme.espacioXs),
                          Text(
                            '$total',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Text(
                        _etiquetaPeriodo(),
                        textAlign: TextAlign.end,
                        style: AppTheme.textoAyudaCampo,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.espacioLg),
              _seccionPorcentajes(),
              const SizedBox(height: AppTheme.espacioLg),
              Text(textosActuales.admReservasPorMes, style: AppTheme.tituloSeccion),
              const SizedBox(height: AppTheme.espacioMd),
              if (_reservas.isEmpty)
                Tarjeta(
                  child: Text(textosActuales.admSinMeses),
                ),
              for (final reserva in _reservas) ...[
                const SizedBox(height: AppTheme.espacioSm),
                _FilaEstadisticaMes(
                  etiqueta: _etiquetaMes(reserva),
                  cantidad: reserva.cantidadReservas,
                  maximo: maximo,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _seccionPorcentajes() {
    final canceladas = _canceladas;
    final cupos = _cupos;
    final uso = _usoCanales;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(textosActuales.admPorcentajes, style: AppTheme.tituloSeccion),
        const SizedBox(height: AppTheme.espacioMd),
        if (_cargandoPorcentajes)
          const LinearProgressIndicator()
        else if (_errorPorcentajes != null)
          _AvisoEstadisticas(texto: _errorPorcentajes!, esError: true)
        else if (canceladas != null && cupos != null && uso != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final tarjetas = [
                TarjetaGraficoTorta(
                  key: const ValueKey('torta-reservas-canceladas'),
                  titulo: textosActuales.pacReservas,
                  textoSinDatos: textosActuales.admSinReservasPeriodo,
                  porciones: [
                    PorcionTorta(
                      etiqueta: textosActuales.admCanceladas,
                      valor: canceladas.canceladas,
                      color: ColoresTorta.naranja,
                    ),
                    PorcionTorta(
                      etiqueta: textosActuales.admNoCanceladas,
                      valor: canceladas.noCanceladas,
                      color: ColoresTorta.azul,
                    ),
                  ],
                ),
                TarjetaGraficoTorta(
                  key: const ValueKey('torta-ocupacion-cupos'),
                  titulo: textosActuales.admCupos,
                  textoSinDatos:
                      textosActuales.admSinCupos,
                  porciones: [
                    PorcionTorta(
                      etiqueta: textosActuales.admReservados,
                      valor: cupos.cuposReservados,
                      color: ColoresTorta.azul,
                    ),
                    PorcionTorta(
                      etiqueta: textosActuales.admLibres,
                      valor: cupos.cuposLibres,
                      color: ColoresTorta.naranja,
                    ),
                  ],
                ),
                TarjetaGraficoTorta(
                  key: const ValueKey('torta-uso-canales'),
                  titulo: textosActuales.admPlataformas,
                  textoSinDatos: textosActuales.admSinPacientesPlataforma,
                  porciones: [
                    PorcionTorta(
                      etiqueta: textosActuales.admSoloWeb,
                      valor: uso.soloWeb,
                      color: ColoresTorta.azul,
                    ),
                    PorcionTorta(
                      etiqueta: textosActuales.admSoloApp,
                      valor: uso.soloMovil,
                      color: ColoresTorta.naranja,
                    ),
                    PorcionTorta(
                      etiqueta: textosActuales.admWebYApp,
                      valor: uso.ambas,
                      color: ColoresTorta.verdeAgua,
                    ),
                    PorcionTorta(
                      etiqueta: textosActuales.admNoUsan,
                      valor: uso.ninguna,
                      color: ColoresTorta.amarillo,
                    ),
                  ],
                ),
              ];
              if (constraints.maxWidth < 900) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < tarjetas.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppTheme.espacioMd),
                      tarjetas[i],
                    ],
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < tarjetas.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppTheme.espacioMd),
                      Expanded(child: tarjetas[i]),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _filtros(List<int> anios) => LayoutBuilder(
    builder: (context, constraints) {
      final inicio = _selectoresFecha(
        prefijo: 'inicio',
        titulo: textosActuales.comunDesde,
        anio: _anioInicio,
        mes: _mesInicio,
        anios: anios,
        onAnio: (valor) => _cambiarFiltro(() => _anioInicio = valor),
        onMes: (valor) => _cambiarFiltro(() => _mesInicio = valor),
      );
      final fin = _selectoresFecha(
        prefijo: 'fin',
        titulo: textosActuales.comunHasta,
        anio: _anioFin,
        mes: _mesFin,
        anios: anios,
        onAnio: (valor) => _cambiarFiltro(() => _anioFin = valor),
        onMes: (valor) => _cambiarFiltro(() => _mesFin = valor),
      );
      if (constraints.maxWidth < 680) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            inicio,
            const SizedBox(height: AppTheme.espacioMd),
            fin,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: inicio),
          const SizedBox(width: AppTheme.espacioMd),
          Expanded(child: fin),
        ],
      );
    },
  );

  Widget _selectoresFecha({
    required String prefijo,
    required String titulo,
    required int anio,
    required int mes,
    required List<int> anios,
    required ValueChanged<int> onAnio,
    required ValueChanged<int> onMes,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(titulo, style: AppTheme.etiquetaCampo),
      const SizedBox(height: AppTheme.espacioXs),
      Row(
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<int>(
              key: ValueKey('estadisticas-$prefijo-mes'),
              isExpanded: true,
              initialValue: mes,
              decoration: InputDecoration(labelText: textosActuales.admMes),
              items: [
                for (var index = 0; index < _meses.length; index++)
                  DropdownMenuItem(
                    value: index + 1,
                    child: Text(_meses[index]),
                  ),
              ],
              onChanged: (valor) {
                if (valor != null) onMes(valor);
              },
            ),
          ),
          const SizedBox(width: AppTheme.espacioSm),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<int>(
              key: ValueKey('estadisticas-$prefijo-anio'),
              isExpanded: true,
              initialValue: anio,
              decoration: InputDecoration(labelText: textosActuales.admAnio),
              items: [
                for (final opcion in anios)
                  DropdownMenuItem(value: opcion, child: Text('$opcion')),
              ],
              onChanged: (valor) {
                if (valor != null) onAnio(valor);
              },
            ),
          ),
        ],
      ),
    ],
  );
}

class _FilaEstadisticaMes extends StatelessWidget {
  const _FilaEstadisticaMes({
    required this.etiqueta,
    required this.cantidad,
    required this.maximo,
  });

  final String etiqueta;
  final int cantidad;
  final int maximo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 112,
        child: Text(etiqueta, style: AppTheme.textoAyudaCampo),
      ),
      const SizedBox(width: AppTheme.espacioSm),
      Expanded(
        child: LinearProgressIndicator(
          value: maximo == 0 ? 0 : cantidad / maximo,
          minHeight: 10,
          borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
          backgroundColor: AppTheme.paleta(context).primarioSuave,
        ),
      ),
      const SizedBox(width: AppTheme.espacioSm),
      SizedBox(
        width: 44,
        child: Text(
          '$cantidad',
          textAlign: TextAlign.end,
          style: AppTheme.etiquetaCampo,
        ),
      ),
    ],
  );
}

class _AvisoEstadisticas extends StatelessWidget {
  const _AvisoEstadisticas({required this.texto, required this.esError});

  final String texto;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final color = esError ? AppTheme.peligro : AppTheme.exito;
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      child: Text(texto, style: TextStyle(color: AppTheme.paleta(context).texto)),
    );
  }
}
