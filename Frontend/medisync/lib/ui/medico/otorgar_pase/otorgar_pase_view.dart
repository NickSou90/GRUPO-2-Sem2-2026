import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/repositories/pase_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/pase_consulta.dart';
import '../../../domain/models/turno.dart' show DiaSemana;
import '../../componentes/avatar_usuario.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/selector_orden.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart';
import '../../../l10n/idioma_app.dart';

/// «Otorgar pase» del médico (CU 5.2): las consultas que registró, con filtro
/// por paciente (nombre o cédula) y por fecha, y orden por fecha (por defecto,
/// de la más reciente a la más vieja) o por paciente. Al elegir una se abre
/// su detalle para agregarle pases.
///
/// La lista y el filtro quedan en [agenda] para que la ruta del detalle
/// encuentre la consulta y, al volver, se conserve la búsqueda.
class OtorgarPaseView extends StatefulWidget {
  const OtorgarPaseView({
    super.key,
    required this.agenda,
    required this.repositorio,
    required this.onSeleccionar,
    this.hoy,
    this.demoraBusqueda = const Duration(milliseconds: 350),
  });

  final AgendaMedica agenda;
  final ConsultasRealizadasRepository repositorio;
  final ValueChanged<ConsultaRealizada> onSeleccionar;

  /// Reloj para tests; null → hoy.
  final DateTime? hoy;

  /// Espera desde la última tecla antes de buscar.
  final Duration demoraBusqueda;

  static String get titulo => textosActuales.medOtorgarPase;
  static String get descripcion => textosActuales.medOtorgarPaseExplicacion(diasParaOtorgarPases);
  static String get textoVacio => textosActuales.medSinConsultasRegistradas;
  static String get textoSinCoincidencias => textosActuales.medSinCoincidenciasFiltro;

  @override
  State<OtorgarPaseView> createState() => _OtorgarPaseViewState();
}

class _OtorgarPaseViewState extends State<OtorgarPaseView> {
  late final _busqueda = TextEditingController(
    text: widget.agenda.busquedaRealizadas,
  );
  bool _cargando = true;
  bool _cargandoMas = false;
  String? _error;
  int _pagina = 0;
  int _pedido = 0;
  Timer? _demora;

  AgendaMedica get _agenda => widget.agenda;
  bool get _hayFiltro =>
      _agenda.busquedaRealizadas.trim().isNotEmpty ||
      _agenda.fechaRealizadas != null;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _demora?.cancel();
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _cargar({bool mas = false}) async {
    final pedido = ++_pedido;
    final pagina = mas ? _pagina + 1 : 0;
    setState(() {
      if (mas) {
        _cargandoMas = true;
      } else {
        _cargando = true;
      }
      _error = null;
    });
    try {
      final resultado = await widget.repositorio.listar(
        paciente: _agenda.busquedaRealizadas,
        fecha: _agenda.fechaRealizadas,
        orden: _agenda.ordenRealizadas,
        ascendente: _agenda.realizadasAscendente,
        pagina: pagina,
      );
      if (!mounted || pedido != _pedido) return;
      setState(() {
        _pagina = pagina;
        _agenda.realizadas = [
          if (mas) ..._agenda.realizadas,
          ...resultado.consultas,
        ];
        _agenda.totalRealizadas = resultado.total;
      });
    } on ApiError catch (error) {
      if (mounted && pedido == _pedido) {
        setState(() => _error = error.mensajeDeBackend);
      }
    } on FormatException catch (error) {
      if (mounted && pedido == _pedido) setState(() => _error = error.message);
    } finally {
      if (mounted && pedido == _pedido) {
        setState(() {
          _cargando = false;
          _cargandoMas = false;
        });
      }
    }
  }

  void _alEscribir(String texto) {
    _agenda.busquedaRealizadas = texto;
    _demora?.cancel();
    _demora = Timer(widget.demoraBusqueda, _cargar);
  }

  Future<void> _elegirFecha() async {
    final hoy = DateUtils.dateOnly(widget.hoy ?? DateTime.now());
    final actual = _agenda.fechaRealizadas;
    final elegida = await showDatePicker(
      context: context,
      initialDate: actual != null && !actual.isAfter(hoy) ? actual : hoy,
      firstDate: DateTime(hoy.year - 5),
      lastDate: hoy,
      helpText: textosActuales.medFechaConsulta,
    );
    if (!mounted || elegida == null) return;
    _agenda.fechaRealizadas = elegida;
    _cargar();
  }

  void _quitarFecha() {
    _agenda.fechaRealizadas = null;
    _cargar();
  }

  void _cambiarOrden(String campo, bool ascendente) {
    _agenda.ordenRealizadas = OrdenConsultasRealizadas.values.byName(campo);
    _agenda.realizadasAscendente = ascendente;
    _cargar();
  }

  String _etiquetaDia(DateTime fecha) {
    final ahora = widget.hoy ?? DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final dias = hoy.difference(fecha).inDays;
    final nombre =
        '${DiaSemana.values[fecha.weekday - 1].etiqueta} '
        '${DateUtilsAgenda.fechaCorta(fecha)}';
    return switch (dias) {
      0 => textosActuales.medHoyNombre(nombre),
      1 => textosActuales.medAyerNombre(nombre),
      _ => nombre,
    };
  }

  Widget _filtros() => LayoutBuilder(
    builder: (context, espacio) {
      final buscador = TextField(
        key: const Key('otorgar-pase-buscar'),
        controller: _busqueda,
        onChanged: _alEscribir,
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: textosActuales.medBuscarPaciente,
        ),
      );
      final fecha = _agenda.fechaRealizadas;
      final filtroFecha = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: OutlinedButton.icon(
              key: const Key('otorgar-pase-fecha'),
              onPressed: _elegirFecha,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                fecha == null
                    ? textosActuales.medFiltrarPorFecha
                    : textosActuales.pacFechaDato(DateUtilsAgenda.fechaCorta(fecha)),
              ),
            ),
          ),
          if (fecha != null)
            IconButton(
              key: const Key('otorgar-pase-quitar-fecha'),
              tooltip: textosActuales.medQuitarFiltroFecha,
              onPressed: _quitarFecha,
              icon: const Icon(Icons.close),
            ),
        ],
      );
      final orden = SelectorOrden(
        clave: 'otorgar-pase-orden',
        campos: {
          OrdenConsultasRealizadas.fecha.name: textosActuales.comunFecha,
          OrdenConsultasRealizadas.paciente.name: textosActuales.rolPaciente,
        },
        campo: _agenda.ordenRealizadas.name,
        ascendente: _agenda.realizadasAscendente,
        onCambio: _cambiarOrden,
      );
      if (espacio.maxWidth < AppTheme.anchoMovil) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.espacioSm,
          children: [buscador, filtroFecha, orden],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioMd,
        children: [
          Row(
            spacing: AppTheme.espacioMd,
            children: [
              Expanded(child: buscador),
              filtroFecha,
            ],
          ),
          orden,
        ],
      );
    },
  );

  Widget _contenido() {
    final consultas = _agenda.realizadas;
    if (_cargando && consultas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppTheme.espacioLg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = _error;
    if (error != null) {
      return Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(error, style: AppTheme.textoErrorCampo),
            TextButton.icon(
              key: const Key('otorgar-pase-reintentar'),
              onPressed: _cargar,
              icon: const Icon(Icons.refresh),
              label: Text(textosActuales.comunReintentar),
            ),
          ],
        ),
      );
    }
    if (consultas.isEmpty) {
      return Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Text(
          _hayFiltro
              ? OtorgarPaseView.textoSinCoincidencias
              : OtorgarPaseView.textoVacio,
        ),
      );
    }
    // Por fecha se agrupan por día; por paciente, una sola lista con la
    // fecha en cada fila (los días no quedan juntos).
    final porPaciente =
        _agenda.ordenRealizadas == OrdenConsultasRealizadas.paciente;
    final porDia = <DateTime?, List<ConsultaRealizada>>{};
    for (final consulta in consultas) {
      porDia.putIfAbsent(porPaciente ? null : consulta.fecha, () => []).add(consulta);
    }
    final total = _agenda.totalRealizadas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        if (_cargando) const LinearProgressIndicator(),
        Text(
          textosActuales.medConsultasCantidad(total),
          style: AppTheme.textoAyudaCampo,
        ),
        for (final MapEntry(key: dia, value: delDia) in porDia.entries)
          Tarjeta(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (dia != null) ...[
                  Text(_etiquetaDia(dia), style: AppTheme.tituloSeccion),
                  const SizedBox(height: AppTheme.espacioSm),
                ],
                for (final (i, consulta) in delDia.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _FilaConsulta(
                    consulta: consulta,
                    fecha: dia == null ? _etiquetaDia(consulta.fecha) : null,
                    onTap: () => widget.onSeleccionar(consulta),
                  ),
                ],
              ],
            ),
          ),
        if (consultas.length < total)
          Center(
            child: OutlinedButton.icon(
              key: const Key('otorgar-pase-cargar-mas'),
              onPressed: _cargandoMas ? null : () => _cargar(mas: true),
              icon: const Icon(Icons.expand_more),
              label: Text(_cargandoMas ? textosActuales.medCargandoPuntos : textosActuales.medVerMasConsultas),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: OtorgarPaseView.titulo,
    descripcion: OtorgarPaseView.descripcion,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [_filtros(), _contenido()],
    ),
  );
}

class _FilaConsulta extends StatelessWidget {
  const _FilaConsulta({
    required this.consulta,
    required this.onTap,
    this.fecha,
  });

  final ConsultaRealizada consulta;
  final VoidCallback onTap;

  /// Día de la consulta, cuando la lista no está agrupada por día.
  final String? fecha;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, restricciones) {
      final conFoto =
          restricciones.maxWidth >= AppTheme.anchoMinimoConFotoLista;
      final pases = consulta.cantidadPases;
      return ListTile(
        key: ValueKey('consulta-realizada-${consulta.consultaId}'),
        contentPadding: EdgeInsets.zero,
        leading: conFoto
            ? AvatarPersona(
                url: consulta.urlFotoPaciente,
                nombre: consulta.nombrePaciente,
                radio: AppTheme.radioAvatarLista,
              )
            : null,
        title: Text(consulta.nombrePaciente, style: AppTheme.etiquetaCampo),
        subtitle: Text(
          [
            textosActuales.medCiDato(consulta.cedulaPaciente),
            ?fecha,
            ?consulta.hora,
            consulta.especialidad,
            textosActuales.medPasesCantidad(pases),
            if (!consulta.admitePases) textosActuales.medFueraDePlazo,
          ].join(' · '),
          style: AppTheme.textoAyudaCampo,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
    },
  );
}
