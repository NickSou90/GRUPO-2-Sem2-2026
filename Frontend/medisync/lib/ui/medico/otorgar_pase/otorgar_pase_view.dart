import 'package:flutter/material.dart';

import '../../../data/services/api_client.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../componentes/banner_mensaje.dart';
import '../../../data/repositories/pase_repo.dart';
import '../../../data/repositories/especialidad_repo.dart';

import '../../../domain/models/catalogos.dart';
import '../../../domain/models/agenda.dart';
import '../componentes/contexto_consulta.dart';
import '../turnos/agenda_medica.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

enum _TipoPase {
  derivacion(
    'Derivación a otra especialidad',
    'Permite continuar la atención en otra área clínica.',
    Icons.north_east,
  ),
  renovacion(
    'Renovación de especialidad',
    'Renueva el pase para continuar la atención en una especialidad.',
    Icons.autorenew,
  );

  const _TipoPase(this.titulo, this.descripcion, this.icono);

  final String titulo;
  final String descripcion;
  final IconData icono;
}

class OtorgarPaseView extends StatefulWidget {
  const OtorgarPaseView({
    super.key,
    this.sesion,
    this.repositorio,
    this.esDemostracion = false,
    this.reserva,
    this.borrador,
    this.onVolver,
    this.especialidades,
    this.repositorioEspecialidades,
  }) : assert(reserva == null || borrador != null);

  final SesionActual? sesion;
  final PaseRepository? repositorio;
  final bool esDemostracion;
  final ReservaOrden? reserva;
  final BorradorConsulta? borrador;
  final VoidCallback? onVolver;

  final List<Especialidad>? especialidades;
  final EspecialidadRepository? repositorioEspecialidades;

  @override
  State<OtorgarPaseView> createState() => _OtorgarPaseViewState();
}

class _OtorgarPaseViewState extends State<OtorgarPaseView> {
  late final _borrador = widget.borrador ?? BorradorConsulta();
  late final _cedulaController = TextEditingController(
    text: widget.reserva?.cedulaPaciente?.replaceAll(RegExp(r'[^0-9]'), ''),
  );
  late List<Especialidad> _especialidades = widget.especialidades ?? const [];
  bool _cargandoEspecialidades = false;
  String? _errorEspecialidades;
  final _formKey = GlobalKey<FormState>();
  bool _guardando = false;
  String? _error;
  bool get _otorgado => _borrador.paseId != null;
  late final _repo =
      widget.repositorio ??
      PaseRepositoryHttp(
        ApiClient(
          tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
        ),
      );
  final _claveEspecialidad = GlobalKey<FormFieldState<Especialidad>>();
  final _claveTipo = GlobalKey<FormFieldState<_TipoPase>>();
  final _claveVencimiento = GlobalKey<FormFieldState<DateTime>>();
  final _busquedaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.especialidades == null) _cargarEspecialidades();
  }

  Future<void> _cargarEspecialidades() async {
    setState(() {
      _cargandoEspecialidades = true;
      _errorEspecialidades = null;
    });
    try {
      final repo =
          widget.repositorioEspecialidades ??
          crearEspecialidadRepository(sesion: widget.sesion);
      final especialidades = await repo.listar();
      if (mounted) setState(() => _especialidades = especialidades);
    } on ApiError catch (error) {
      if (mounted) {
        setState(() => _errorEspecialidades = error.mensajeDeBackend);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorEspecialidades =
              'No se pudieron cargar las especialidades.',
        );
      }
    } finally {
      if (mounted) setState(() => _cargandoEspecialidades = false);
    }
  }

  @override
  void dispose() {
    _cedulaController.dispose();
    _busquedaController.dispose();
    super.dispose();
  }

  void _limpiar() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _formKey.currentState?.reset();
    if (widget.reserva == null) _cedulaController.clear();
    _claveEspecialidad.currentState?.didChange(null);
    _claveTipo.currentState?.didChange(null);
    _busquedaController.clear();
    _claveVencimiento.currentState?.didChange(null);
    _borrador.vencimientoPase = null;
    setState(() => _error = null);
  }

  Especialidad? get _especialidadInicial {
    for (final especialidad in _especialidades) {
      if (especialidad.id == _borrador.especialidadPaseId) {
        return especialidad;
      }
    }
    return null;
  }

  _TipoPase? get _tipoInicial {
    for (final tipo in _TipoPase.values) {
      if (tipo.name == _borrador.tipoPase) return tipo;
    }
    return null;
  }

  void _conservar() {
    _borrador.especialidadPaseId = _claveEspecialidad.currentState?.value?.id;
    _borrador.tipoPase = _claveTipo.currentState?.value?.name;
    if (!_otorgado) setState(() => _borrador.paseValidado = false);
  }

  Future<void> _otorgar() async {
    if (_guardando ||
        _otorgado ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (widget.esDemostracion) {
      setState(() => _borrador.paseValidado = true);
      return;
    }
    if (widget.reserva != null && _borrador.consultaRegistrada == null) {
      setState(() => _error = 'Registrá la consulta antes de otorgar el pase.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final id = await _repo.otorgar(
        cedulaPaciente: _cedulaController.text.trim(),
        especialidadId: _borrador.especialidadPaseId!,
        vencimiento: _borrador.vencimientoPase!,
      );
      if (!mounted) return;
      setState(() {
        _borrador.paseId = id;
        _borrador.paseValidado = true;
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo otorgar el pase. Intentá nuevamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _vencimiento() => FormField<DateTime>(
    key: _claveVencimiento,
    initialValue: _borrador.vencimientoPase,
    validator: (fecha) {
      final hoy = DateUtils.dateOnly(DateTime.now());
      if (fecha == null) return 'Seleccioná el vencimiento del pase.';
      if (fecha.isBefore(hoy) ||
          fecha.isAfter(hoy.add(const Duration(days: 365)))) {
        return 'El vencimiento debe estar entre hoy y los próximos 365 días.';
      }
      return null;
    },
    builder: (campo) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioSm,
      children: [
        const Text('Fecha de vencimiento *', style: AppTheme.etiquetaCampo),
        OutlinedButton.icon(
          onPressed: _guardando || _otorgado
              ? null
              : () async {
                  final hoy = DateUtils.dateOnly(DateTime.now());
                  final ultima = hoy.add(const Duration(days: 365));
                  final inicial = campo.value;
                  final elegida = await showDatePicker(
                    context: context,
                    initialDate:
                        inicial != null &&
                            !inicial.isBefore(hoy) &&
                            !inicial.isAfter(ultima)
                        ? inicial
                        : hoy,
                    firstDate: hoy,
                    lastDate: ultima,
                  );
                  if (!mounted || elegida == null) return;
                  campo.didChange(elegida);
                  _borrador.vencimientoPase = elegida;
                },
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            campo.value == null
                ? 'Seleccionar vencimiento'
                : DateUtilsAgenda.fechaCorta(campo.value!),
          ),
        ),
        if (campo.errorText != null)
          Text(campo.errorText!, style: AppTheme.indicadorObligatorio),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final padding = EdgeInsets.all(
        constraints.maxWidth < AppTheme.anchoMovil
            ? AppTheme.espacioMd
            : AppTheme.espacioLg,
      );
      return SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.anchoFormularioAmplio,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppTheme.espacioLg,
              children: [
                if (widget.onVolver != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _guardando ? null : widget.onVolver,
                      icon: const Icon(Icons.arrow_back),
                      label: Text(
                        widget.reserva == null
                            ? 'Volver a Mis turnos'
                            : 'Volver a la consulta',
                      ),
                    ),
                  ),
                if (widget.reserva case final reserva?)
                  ContextoConsulta(reserva: reserva),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioXs,
                  children: [
                    Text('MÉDICO · PASES', style: AppTheme.migaCategoria),
                    Text('Otorgar pase', style: AppTheme.tituloPagina),
                    Text(
                      'Indicá el paciente, la especialidad, el tipo de pase y su vencimiento.',
                      style: AppTheme.descripcionPagina,
                    ),
                  ],
                ),
                if (widget.esDemostracion)
                  const Text(
                    'El pase queda asociado a esta consulta. Los datos se conservan solo durante esta sesión y todavía no se guardan.',
                    style: AppTheme.textoAyudaCampo,
                  ),
                if (_error != null)
                  BannerMensaje(tipo: TipoBanner.error, texto: _error!),
                if (_otorgado)
                  BannerMensaje(
                    tipo: TipoBanner.exito,
                    texto: 'Pase #${_borrador.paseId} otorgado con éxito.',
                  ),
                if (widget.esDemostracion && _borrador.paseValidado)
                  const Text(
                    'Pase preparado para esta consulta.',
                    style: AppTheme.etiquetaCampo,
                  ),
                Tarjeta(
                  padding: padding,
                  child: Form(
                    key: _formKey,
                    onChanged: _conservar,
                    child: AbsorbPointer(
                      absorbing: _guardando || _otorgado,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppTheme.espacioLg,
                        children: [
                          const Text(
                            'Datos del pase',
                            style: AppTheme.tituloSeccion,
                          ),
                          const Divider(),
                          if (!widget.esDemostracion || widget.reserva == null)
                            _CampoPase(
                              etiqueta: 'Cédula de identidad del paciente',
                              child: TextFormField(
                                key: const ValueKey('cedula-pase'),
                                controller: _cedulaController,
                                readOnly: widget.reserva != null,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText:
                                      'Ingresá la cédula sin puntos ni guion',
                                  hintMaxLines: 2,
                                  errorMaxLines: 2,
                                  filled: widget.reserva != null,
                                  fillColor: AppTheme.fondoCampoBloqueado,
                                  prefixIcon: const Icon(Icons.badge_outlined),
                                ),
                                validator: (valor) {
                                  final cedula = valor?.trim() ?? '';
                                  if (cedula.isEmpty) {
                                    return 'Ingresá la cédula del paciente.';
                                  }
                                  if (!RegExp(r'^\d{7,8}$').hasMatch(cedula)) {
                                    return 'Ingresá una cédula de 7 u 8 dígitos, sin puntos ni guion.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          _selectorEspecialidad(),
                          _selectorTipo(),
                          if (!widget.esDemostracion) _vencimiento(),
                          const Divider(),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final limpiar = OutlinedButton.icon(
                                onPressed: _guardando || _otorgado
                                    ? null
                                    : _limpiar,
                                icon: const Icon(
                                  Icons.cleaning_services_outlined,
                                ),
                                label: const Text('Limpiar'),
                              );
                              final otorgar = FilledButton.icon(
                                onPressed:
                                    _guardando ||
                                        _cargandoEspecialidades ||
                                        _errorEspecialidades != null ||
                                        _otorgado ||
                                        _borrador.paseValidado
                                    ? null
                                    : _otorgar,
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Otorgar pase'),
                              );
                              if (constraints.maxWidth <
                                  AppTheme.anchoFormulario) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: AppTheme.espacioSm,
                                  children: [otorgar, limpiar],
                                );
                              }
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                spacing: AppTheme.espacioMd,
                                children: [limpiar, otorgar],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _selectorTipo() => _CampoPase(
    etiqueta: 'Tipo de pase',
    child: FormField<_TipoPase>(
      key: _claveTipo,
      initialValue: _tipoInicial,
      validator: (valor) =>
          valor == null ? 'Seleccioná el tipo de pase.' : null,
      builder: (campo) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioSm,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final opciones = [
                for (final tipo in _TipoPase.values)
                  _OpcionTipoPase(
                    tipo: tipo,
                    seleccionada: campo.value == tipo,
                    onSeleccionar: () => campo.didChange(tipo),
                  ),
              ];
              if (constraints.maxWidth < AppTheme.anchoMovil) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppTheme.espacioSm,
                  children: opciones,
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppTheme.espacioSm,
                  children: [
                    for (final opcion in opciones) Expanded(child: opcion),
                  ],
                ),
              );
            },
          ),
          if (campo.hasError)
            Text(campo.errorText!, style: AppTheme.textoErrorCampo),
        ],
      ),
    ),
  );

  Widget _selectorEspecialidad() => _CampoPase(
    etiqueta: 'Especialidad',
    child: FormField<Especialidad>(
      key: _claveEspecialidad,
      initialValue: _especialidadInicial,
      validator: (valor) =>
          valor == null ? 'Seleccioná una especialidad.' : null,
      builder: (campo) {
        final busqueda = _busquedaController.text.trim().toLowerCase();
        final resultados = _especialidades
            .where(
              (especialidad) =>
                  especialidad.nombre.toLowerCase().contains(busqueda),
            )
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.espacioSm,
          children: [
            TextField(
              controller: _busquedaController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Buscar especialidad',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            if (_cargandoEspecialidades) const LinearProgressIndicator(),
            if (_errorEspecialidades != null) ...[
              Text(_errorEspecialidades!, style: AppTheme.textoErrorCampo),
              TextButton.icon(
                onPressed: _cargandoEspecialidades
                    ? null
                    : _cargarEspecialidades,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar especialidades'),
              ),
            ] else if (!_cargandoEspecialidades)
              Material(
                clipBehavior: Clip.antiAlias,
                color: AppTheme.fondoCaja,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppTheme.borde),
                  borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                ),
                child: resultados.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(AppTheme.espacioMd),
                        child: Text(
                          _especialidades.isEmpty
                              ? 'No hay especialidades disponibles.'
                              : 'No hay especialidades que coincidan con la búsqueda.',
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
                          itemCount: resultados.length,
                          itemBuilder: (context, index) {
                            final especialidad = resultados[index];
                            final seleccionada =
                                campo.value?.id == especialidad.id;
                            return ListTile(
                              selected: seleccionada,
                              selectedTileColor: AppTheme.primarioSuave,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.espacioMd,
                              ),
                              title: Text(
                                especialidad.nombre,
                                style: AppTheme.etiquetaCampo,
                              ),
                              trailing: seleccionada
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: AppTheme.primario,
                                    )
                                  : null,
                              onTap: () => campo.didChange(especialidad),
                            );
                          },
                        ),
                      ),
              ),
            if (campo.value != null)
              Text(
                'Seleccionada: ${campo.value!.nombre}',
                style: AppTheme.textoAyudaCampo,
              ),
            if (campo.hasError)
              Text(campo.errorText!, style: AppTheme.textoErrorCampo),
          ],
        );
      },
    ),
  );
}

class _CampoPase extends StatelessWidget {
  const _CampoPase({required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppTheme.espacioSm,
    children: [
      Text.rich(
        TextSpan(
          text: etiqueta,
          children: const [
            TextSpan(text: ' *', style: AppTheme.indicadorObligatorio),
          ],
        ),
        style: AppTheme.etiquetaCampo,
      ),
      child,
    ],
  );
}

class _OpcionTipoPase extends StatelessWidget {
  const _OpcionTipoPase({
    required this.tipo,
    required this.seleccionada,
    required this.onSeleccionar,
  });

  final _TipoPase tipo;
  final bool seleccionada;
  final VoidCallback onSeleccionar;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: seleccionada,
    inMutuallyExclusiveGroup: true,
    child: Material(
      color: seleccionada ? AppTheme.primarioSuave : AppTheme.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radio),
        side: BorderSide(
          color: seleccionada ? AppTheme.primario : AppTheme.borde,
          width: AppTheme.grosorBordeSeleccion,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSeleccionar,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.espacioMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppTheme.espacioSm,
            children: [
              Icon(tipo.icono, color: AppTheme.primario),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioXs,
                  children: [
                    Text(tipo.titulo, style: AppTheme.etiquetaCampo),
                    Text(tipo.descripcion, style: AppTheme.textoAyudaCampo),
                  ],
                ),
              ),
              Icon(
                seleccionada
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: seleccionada
                    ? AppTheme.primario
                    : AppTheme.textoAtenuado,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
