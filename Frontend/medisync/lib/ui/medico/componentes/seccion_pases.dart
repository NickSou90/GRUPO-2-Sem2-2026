import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/busqueda_texto.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/pase_consulta.dart';
import '../../componentes/mostrar_al_aparecer.dart';
import '../../estilos/app_theme.dart';
import '../turnos/agenda_medica.dart' show DateUtilsAgenda;
import '../../../l10n/idioma_app.dart';

/// Pases de una consulta (CU 5.1 y CU 5.2): muestra los ya otorgados y los
/// agregados sin confirmar, y debajo la opción «Agregar pase». Al elegirla
/// lista las especialidades que requieren pase; la de la consulta queda como
/// renovación y las demás como derivación. Con «Agregar a la lista» se abre
/// una ventana para indicar la vigencia del pase en meses (1 a 12); el
/// backend calcula el vencimiento.
///
/// Los pases sin confirmar los guarda quien la usa ([pendientes] /
/// [onCambiar]); esta sección solo los edita.
class SeccionPases extends StatefulWidget {
  const SeccionPases({
    super.key,
    required this.especialidadConsultaId,
    required this.pendientes,
    required this.onCambiar,
    this.otorgados = const [],
    this.habilitado = true,
    String? estadoPendientes,
    this.descripcion,
    this.especialidades,
    this.repositorioEspecialidades,
    this.sesion,
    this.hoy,
  }) : _estadoPendientesPropio = estadoPendientes;

  /// Especialidad de la consulta: un pase a ella es una renovación.
  final int? especialidadConsultaId;
  final List<PaseSolicitado> pendientes;
  final ValueChanged<List<PaseSolicitado>> onCambiar;

  /// Pases ya guardados de la consulta (solo lectura).
  final List<PaseDeConsulta> otorgados;

  /// false → no se agregan ni se quitan pases (consulta guardada o guardando).
  final bool habilitado;

  /// Cómo se muestra el estado de [pendientes] (p. ej. «Otorgado» una vez
  /// confirmada la consulta).
  final String? _estadoPendientesPropio;
  String get estadoPendientes => _estadoPendientesPropio ?? textosActuales.medSinConfirmar;
  final String? descripcion;

  /// Especialidades ya cargadas (tests o caché); null → se piden al abrir.
  final List<Especialidad>? especialidades;
  final EspecialidadRepository? repositorioEspecialidades;
  final SesionActual? sesion;

  /// Reloj para tests; null → hoy.
  final DateTime? hoy;

  static String get textoAgregar => textosActuales.medAgregarPase;
  static String get textoSinEspecialidades => textosActuales.medSinEspecialidadesConPase;
  static String get textoSinVigencia => textosActuales.medIndicaVigencia(mesesVigenciaMinimaPase, mesesVigenciaMaximaPase);
  static String get textoVigenciaFueraDeRango => textosActuales.medVigenciaInvalida(mesesVigenciaMinimaPase, mesesVigenciaMaximaPase);

  @override
  State<SeccionPases> createState() => _SeccionPasesState();
}

class _SeccionPasesState extends State<SeccionPases> {
  late List<Especialidad>? _especialidades = widget.especialidades;
  bool _cargando = false;
  String? _errorCarga;

  bool _abierto = false;
  final _busqueda = TextEditingController();
  Especialidad? _seleccionada;
  String? _errorPanel;

  DateTime get _hoy => DateUtils.dateOnly(widget.hoy ?? DateTime.now());

  @override
  void didUpdateWidget(SeccionPases anterior) {
    super.didUpdateWidget(anterior);
    if (!widget.habilitado && _abierto) _cerrar();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final repo =
          widget.repositorioEspecialidades ??
          crearEspecialidadRepository(sesion: widget.sesion);
      final especialidades = await repo.listar();
      if (mounted) setState(() => _especialidades = especialidades);
    } on ApiError catch (error) {
      if (mounted) setState(() => _errorCarga = error.mensajeDeBackend);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorCarga = textosActuales.medErrorEspecialidades,
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _abrir() {
    setState(() {
      _abierto = true;
      _seleccionada = null;
      _errorPanel = null;
      _busqueda.clear();
    });
    if (_especialidades == null && !_cargando) _cargar();
  }

  void _cerrar() => setState(() {
    _abierto = false;
    _seleccionada = null;
    _errorPanel = null;
  });

  TipoPase _tipo(Especialidad especialidad) => TipoPase.para(
    especialidadPase: especialidad.id,
    especialidadConsulta: widget.especialidadConsultaId,
  );

  /// Las que requieren pase y no están ya agregadas; la de la consulta
  /// (renovación) primero y el resto por nombre.
  List<Especialidad> get _disponibles {
    final agregadas = {for (final p in widget.pendientes) p.especialidad.id};
    final texto = _busqueda.text;
    return [
      for (final especialidad in _especialidades ?? const <Especialidad>[])
        if (especialidad.requierePase &&
            !agregadas.contains(especialidad.id) &&
            contieneBusqueda(especialidad.nombre, texto))
          especialidad,
    ]..sort((a, b) {
      final ra = a.id == widget.especialidadConsultaId ? 0 : 1;
      final rb = b.id == widget.especialidadConsultaId ? 0 : 1;
      return ra != rb ? ra - rb : compararSinTildes(a.nombre, b.nombre);
    });
  }

  /// Pide la vigencia en una ventana emergente y, si se confirma, suma el
  /// pase a la lista.
  Future<void> _agregar() async {
    final especialidad = _seleccionada;
    if (especialidad == null) {
      setState(() => _errorPanel = textosActuales.medSeleccionaEspecialidadPase);
      return;
    }
    setState(() => _errorPanel = null);
    final tipo = _tipo(especialidad);
    final meses = await showDialog<int>(
      context: context,
      builder: (_) => _DialogoVigenciaPase(
        especialidad: especialidad,
        tipo: tipo,
        hoy: _hoy,
      ),
    );
    if (meses == null || !mounted || !widget.habilitado) return;
    widget.onCambiar([
      ...widget.pendientes,
      PaseSolicitado(
        especialidad: especialidad,
        mesesVigencia: meses,
        tipo: tipo,
        hoy: _hoy,
      ),
    ]);
    _cerrar();
  }

  void _quitar(PaseSolicitado pase) => widget.onCambiar([
    for (final actual in widget.pendientes)
      if (!identical(actual, pase)) actual,
  ]);

  @override
  Widget build(BuildContext context) {
    final hayPases =
        widget.otorgados.isNotEmpty || widget.pendientes.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppTheme.espacioXs,
          children: [
            Text(textosActuales.medPases, style: AppTheme.tituloSeccion),
            Text(
              widget.descripcion ??
                  textosActuales.medPasesExplicacion,
              style: AppTheme.textoAyudaCampo,
            ),
          ],
        ),
        if (!hayPases && !widget.habilitado)
          Text(
            textosActuales.medConsultaSinPases,
            style: AppTheme.textoAyudaCampo,
          ),
        for (final pase in widget.otorgados)
          _FilaPase(
            key: ValueKey('pase-otorgado-${pase.id}'),
            tipo: pase.tipo,
            especialidad: pase.especialidad,
            vencimiento: pase.vencimiento,
            estado: pase.estadoLegible,
          ),
        for (final pase in widget.pendientes)
          _FilaPase(
            key: ValueKey('pase-pendiente-${pase.especialidad.id}'),
            tipo: pase.tipo,
            especialidad: pase.especialidad.nombre,
            meses: pase.mesesVigencia,
            vencimiento: pase.vencimiento,
            estado: widget.estadoPendientes,
            onQuitar: widget.habilitado ? () => _quitar(pase) : null,
          ),
        if (widget.habilitado)
          _abierto
              // Al abrirse, y al elegir la especialidad (aparece la vigencia),
              // el panel se lleva a la vista.
              ? MostrarAlAparecer(
                  clave: (_seleccionada?.id, _cargando),
                  child: _panel(),
                )
              : Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const Key('agregar-pase'),
                    onPressed: _abrir,
                    icon: const Icon(Icons.add),
                    label: Text(SeccionPases.textoAgregar),
                  ),
                ),
      ],
    );
  }

  Widget _panel() => DecoratedBox(
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).fondoCaja,
      border: Border.all(color: AppTheme.paleta(context).borde),
      borderRadius: BorderRadius.circular(AppTheme.radio),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioSm,
        children: [
          Text(textosActuales.medNuevoPase, style: AppTheme.etiquetaCampo),
          ..._listaEspecialidades(),
          if (_seleccionada case final especialidad?) ...[
            Text(
              '${especialidad.nombre} · ${_tipo(especialidad).titulo}',
              key: const Key('pase-tipo-elegido'),
              style: AppTheme.etiquetaCampo,
            ),
          ],
          if (_errorPanel != null)
            Text(_errorPanel!, style: AppTheme.textoErrorCampo),
          LayoutBuilder(
            builder: (context, espacio) {
              final cancelar = OutlinedButton(
                key: const Key('pase-cancelar'),
                onPressed: _cerrar,
                child: Text(textosActuales.comunCancelar),
              );
              final agregar = FilledButton.icon(
                key: const Key('pase-agregar'),
                onPressed: _agregar,
                icon: const Icon(Icons.add_task),
                label: Text(textosActuales.medAgregarALista),
              );
              if (espacio.maxWidth < AppTheme.anchoMovil) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppTheme.espacioSm,
                  children: [agregar, cancelar],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: AppTheme.espacioSm,
                children: [
                  Flexible(child: cancelar),
                  Flexible(child: agregar),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  List<Widget> _listaEspecialidades() {
    if (_cargando) return const [LinearProgressIndicator()];
    if (_errorCarga != null) {
      return [
        Text(_errorCarga!, style: AppTheme.textoErrorCampo),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _cargar,
            icon: const Icon(Icons.refresh),
            label: Text(textosActuales.medReintentarEspecialidades),
          ),
        ),
      ];
    }
    final disponibles = _disponibles;
    return [
      TextField(
        key: const Key('pase-buscar-especialidad'),
        controller: _busqueda,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: textosActuales.medBuscarEspecialidad,
          prefixIcon: Icon(Icons.search),
        ),
      ),
      Material(
        clipBehavior: Clip.antiAlias,
        color: AppTheme.paleta(context).superficie,
        shape: RoundedRectangleBorder(
          side:  BorderSide(color: AppTheme.paleta(context).borde),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
        child: disponibles.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(AppTheme.espacioMd),
                child: Text(
                  _busqueda.text.trim().isEmpty
                      ? SeccionPases.textoSinEspecialidades
                      : textosActuales.medSinCoincidenciasEspecialidad,
                  style: AppTheme.textoAyudaCampo,
                ),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: AppTheme.altoListaSeleccion,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  primary: false,
                  padding: EdgeInsets.zero,
                  itemCount: disponibles.length,
                  itemBuilder: (context, indice) {
                    final especialidad = disponibles[indice];
                    final seleccionada = _seleccionada?.id == especialidad.id;
                    return ListTile(
                      key: ValueKey('pase-especialidad-${especialidad.id}'),
                      selected: seleccionada,
                      selectedTileColor: AppTheme.paleta(context).primarioSuave,
                      title: Text(
                        especialidad.nombre,
                        style: AppTheme.etiquetaCampo,
                      ),
                      subtitle: Text(
                        _tipo(especialidad).titulo,
                        style: AppTheme.textoAyudaCampo,
                      ),
                      trailing: seleccionada
                          ?  Icon(
                              Icons.check_circle,
                              color: AppTheme.paleta(context).primario,
                            )
                          : null,
                      onTap: () => setState(() {
                        _seleccionada = especialidad;
                        _errorPanel = null;
                      }),
                    );
                  },
                ),
              ),
      ),
    ];
  }
}

/// Ventana emergente para la vigencia del pase: botones +/– y el número
/// editable en el medio. Devuelve los meses elegidos, o null si se cancela.
class _DialogoVigenciaPase extends StatefulWidget {
  const _DialogoVigenciaPase({
    required this.especialidad,
    required this.tipo,
    required this.hoy,
  });

  final Especialidad especialidad;
  final TipoPase tipo;
  final DateTime hoy;

  @override
  State<_DialogoVigenciaPase> createState() => _DialogoVigenciaPaseState();
}

class _DialogoVigenciaPaseState extends State<_DialogoVigenciaPase> {
  final _meses = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _meses.dispose();
    super.dispose();
  }

  /// Meses escritos en el campo; null si está vacío.
  int? get _mesesElegidos => int.tryParse(_meses.text);

  bool _mesesValidos(int? meses) =>
      meses != null &&
      meses >= mesesVigenciaMinimaPase &&
      meses <= mesesVigenciaMaximaPase;

  /// Botones +/–: suma o resta un mes sin salir de 1 a 12; con el campo
  /// vacío arranca en el mínimo.
  void _sumarMeses(int delta) {
    final actual = _mesesElegidos;
    final nuevo = actual == null
        ? mesesVigenciaMinimaPase
        : (actual + delta).clamp(
            mesesVigenciaMinimaPase,
            mesesVigenciaMaximaPase,
          );
    setState(() {
      _meses.text = '$nuevo';
      _error = null;
    });
  }

  void _confirmar() {
    final meses = _mesesElegidos;
    if (meses == null) {
      setState(() => _error = SeccionPases.textoSinVigencia);
      return;
    }
    if (!_mesesValidos(meses)) {
      setState(() => _error = SeccionPases.textoVigenciaFueraDeRango);
      return;
    }
    Navigator.of(context).pop(meses);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const Key('pase-dialogo-vigencia'),
    title: Text(textosActuales.medVigenciaPase, textAlign: TextAlign.center),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: AppTheme.espacioSm,
        children: [
          Text(
            widget.especialidad.nombre,
            textAlign: TextAlign.center,
            style: AppTheme.etiquetaCampo,
          ),
          Text(
            widget.tipo.titulo,
            textAlign: TextAlign.center,
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioXs),
          _campoMeses(),
          if (_error != null)
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTheme.textoErrorCampo,
            ),
        ],
      ),
    ),
    actionsAlignment: MainAxisAlignment.center,
    actions: [
      OutlinedButton(
        key: const Key('pase-vigencia-cancelar'),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(textosActuales.comunCancelar),
      ),
      FilledButton.icon(
        key: const Key('pase-confirmar-vigencia'),
        onPressed: _confirmar,
        icon: const Icon(Icons.add_task),
        label: Text(textosActuales.comunAgregar),
      ),
    ],
  );

  /// Botones +/–: fondo blanco con contorno e ícono azules; en gris cuando
  /// no se pueden usar (el – en 1 mes o con el campo vacío, el + en 12).
  static ButtonStyle _estiloBotonMeses(BuildContext context) => ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (estados) => estados.contains(WidgetState.disabled)
          ? AppTheme.paleta(context).fondoControl
          : AppTheme.paleta(context).superficie,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (estados) => estados.contains(WidgetState.disabled)
          ? AppTheme.paleta(context).textoAtenuado
          : AppTheme.paleta(context).primario,
    ),
    side: WidgetStateProperty.resolveWith(
      (estados) => BorderSide(
        color: estados.contains(WidgetState.disabled)
            ? AppTheme.paleta(context).borde
            : AppTheme.paleta(context).primario,
      ),
    ),
  );

  /// Vigencia en meses: botones +/– y el número editable en el medio.
  Widget _campoMeses() {
    final meses = _mesesElegidos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: AppTheme.espacioXs,
      children: [
        Text(
          textosActuales.medVigenciaRango(mesesVigenciaMinimaPase, mesesVigenciaMaximaPase),
          textAlign: TextAlign.center,
          style: AppTheme.etiquetaCampo,
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppTheme.espacioXs,
          children: [
            IconButton.outlined(
              key: const Key('pase-meses-menos'),
              tooltip: textosActuales.medUnMesMenos,
              style: _estiloBotonMeses(context),
              onPressed: meses != null && meses > mesesVigenciaMinimaPase
                  ? () => _sumarMeses(-1)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 88,
              child: TextField(
                key: const Key('pase-meses'),
                controller: _meses,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  hintText: textosActuales.medMeses,
                  isDense: true,
                ),
              ),
            ),
            IconButton.outlined(
              key: const Key('pase-meses-mas'),
              tooltip: textosActuales.medUnMesMas,
              style: _estiloBotonMeses(context),
              onPressed: meses == null || meses < mesesVigenciaMaximaPase
                  ? () => _sumarMeses(1)
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (_mesesValidos(meses))
          Text(
            textosActuales.medVenceEl(DateUtilsAgenda.fechaCorta(vencimientoPorMeses(widget.hoy, meses!))),
            key: const Key('pase-vence-el'),
            style: AppTheme.textoAyudaCampo,
          ),
      ],
    );
  }
}

class _FilaPase extends StatelessWidget {
  const _FilaPase({
    super.key,
    required this.tipo,
    required this.especialidad,
    required this.vencimiento,
    required this.estado,
    this.meses,
    this.onQuitar,
  });

  final TipoPase tipo;
  final String especialidad;

  /// Vigencia elegida (solo los pases sin confirmar).
  final int? meses;
  final DateTime vencimiento;
  final String estado;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppTheme.paleta(context).superficie,
      border: Border.all(color: AppTheme.paleta(context).borde),
      borderRadius: BorderRadius.circular(AppTheme.radio),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppTheme.espacioSm,
        children: [
          Icon(
            tipo == TipoPase.renovacion ? Icons.autorenew : Icons.north_east,
            color: AppTheme.paleta(context).primario,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppTheme.espacioXs,
              children: [
                Text(especialidad, style: AppTheme.etiquetaCampo),
                Text(
                  textosActuales.medPaseDetalle(
                    tipo.titulo,
                    meses != null ? '${textoMeses(meses!)} · ' : '',
                    DateUtilsAgenda.fechaCorta(vencimiento),
                    estado,
                  ),
                  style: AppTheme.textoAyudaCampo,
                ),
              ],
            ),
          ),
          if (onQuitar != null)
            IconButton(
              tooltip: textosActuales.medQuitarPase,
              onPressed: onQuitar,
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    ),
  );
}
