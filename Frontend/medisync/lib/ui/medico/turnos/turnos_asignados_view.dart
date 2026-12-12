import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/busqueda_texto.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/agenda.dart' as lectura;
import 'agenda_medica.dart';
import 'listado_turnos_view.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/selector_orden.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

class TurnosAsignadosView extends StatefulWidget {
  const TurnosAsignadosView({
    super.key,
    this.sesion,
    this.agenda,
    this.repositorio,
    this.repositorioEspecialidades,
    this.onVerHistoria,
  });

  final SesionActual? sesion;
  final AgendaMedica? agenda;
  final TurnoRepo? repositorio;
  final EspecialidadRepository? repositorioEspecialidades;

  /// Abre la historia clínica del paciente de una reserva; null → sin botón.
  final ValueChanged<lectura.ReservaOrden>? onVerHistoria;

  @override
  State<TurnosAsignadosView> createState() => _TurnosAsignadosViewState();
}

class _TurnosAsignadosViewState extends State<TurnosAsignadosView> {
  late final _agenda = widget.agenda ?? AgendaMedica();
  late final TurnoRepo _turnoRepo =
      widget.repositorio ??
      TurnoRepoHttp(
        ApiClient(
          tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
        ),
      );
  late final EspecialidadRepository _especialidadRepo =
      widget.repositorioEspecialidades ??
      crearEspecialidadRepository(sesion: widget.sesion);
  final _minimoController = TextEditingController();
  final _maximoController = TextEditingController();

  List<Turno> _turnos = const [];
  List<Especialidad> _especialidades = const [];
  bool _cargandoTurnos = true;
  bool _cargandoEspecialidades = true;
  String? _errorTurnos;
  String? _errorEspecialidades;
  String? _errorFiltro;
  int? _minimoAplicado;
  int? _maximoAplicado;
  OrdenDiasAgenda _ordenDias = OrdenDiasAgenda.fecha;
  bool _diasAscendente = true;
  String _busquedaEspecialidad = '';
  // null: todas; true: solo las que requieren pase; false: las que no.
  bool? _filtroPaseEspecialidad;
  String _ordenEspecialidades = 'nombre';
  bool _especialidadesAscendente = true;
  // La sección «Especialidades» arranca plegada: solo el título.
  bool _especialidadesExpandidas = false;
  bool _cargandoPacientes = false;
  String? _errorPacientes;
  int _solicitudPacientes = 0;
  DateTime? _semanaPacientes;

  bool get _consultasDisponibles =>
      !_cargandoTurnos &&
      !_cargandoPacientes &&
      _errorTurnos == null &&
      _errorPacientes == null;

  @override
  void initState() {
    super.initState();
    _agenda.seleccion.addListener(_cambioSeleccion);
    _cargarTurnos();
    _cargarEspecialidades();
  }

  @override
  void dispose() {
    _agenda.seleccion.removeListener(_cambioSeleccion);
    if (widget.agenda == null) _agenda.seleccion.dispose();
    _minimoController.dispose();
    _maximoController.dispose();
    super.dispose();
  }

  Future<void> _cargarTurnos() async {
    setState(() {
      _cargandoTurnos = true;
      _errorTurnos = null;
      _errorFiltro = null;
    });

    try {
      final turnos = await _turnoRepo.listarMisTurnos();
      if (!mounted) return;
      setState(() {
        _turnos = turnos;
      });
      _actualizarAgenda();
      await _cargarPacientes();
    } on ApiError catch (error) {
      if (mounted) setState(() => _errorTurnos = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorTurnos = error.message);
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() => _errorTurnos = error.message?.toString());
      }
    } finally {
      if (mounted) setState(() => _cargandoTurnos = false);
    }
  }

  Future<void> _cargarEspecialidades() async {
    setState(() {
      _cargandoEspecialidades = true;
      _errorEspecialidades = null;
    });

    try {
      final especialidades = await _especialidadRepo.listar();
      if (!mounted) return;
      setState(() => _especialidades = especialidades);
      _actualizarAgenda();
    } on ApiError catch (error) {
      if (mounted) {
        setState(() => _errorEspecialidades = error.mensajeDeBackend);
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorEspecialidades = error.message);
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() => _errorEspecialidades = error.message?.toString());
      }
    } finally {
      if (mounted) setState(() => _cargandoEspecialidades = false);
    }
  }

  void _actualizarAgenda() {
    final agenda = _agenda;
    agenda.medicoId = _turnos.firstOrNull?.medicoId;
    agenda.especialidades = _especialidades;
    agenda.turnos = [
      for (final turno in _turnos)
        lectura.TurnoSemanal(
          id: turno.id,
          medicoId: turno.medicoId,
          diaSemana: turno.diaSemana.name,
          horaInicio: turno.horaInicioCorta,
          horaFin: turno.horaFinCorta,
          estado: switch (turno.estado) {
            EstadoTurno.HABILITADO => lectura.EstadoTurno.habilitado,
            EstadoTurno.SUSPENDIDO_TEMPORAL =>
              lectura.EstadoTurno.suspendidoTemporal,
            EstadoTurno.SUSPENDIDO_PERMANENTE =>
              lectura.EstadoTurno.suspendidoPermanente,
          },
          especialidad: _especialidades
              .where((e) => e.id == turno.especialidadId)
              .firstOrNull
              ?.nombre,
          consultorio: textosActuales.pacConsultorioNumero(turno.consultorioId),
        ),
    ];
  }

  void _cambioSeleccion() {
    if (_agenda.seleccion.inicioSemana != _semanaPacientes) {
      _cargarPacientes();
    }
  }

  Future<void> _cargarPacientes() async {
    final agenda = _agenda;
    final repo = agenda.repositorio;
    if (repo == null) return;
    final solicitud = ++_solicitudPacientes;
    final inicio = agenda.seleccion.inicioSemana;
    _semanaPacientes = inicio;
    setState(() {
      _cargandoPacientes = true;
      _errorPacientes = null;
      agenda.reservas = const [];
    });
    try {
      final resultados = await Future.wait([
        for (final turno in agenda.turnos)
          if (turno.estado == lectura.EstadoTurno.habilitado)
            repo.pacientes(
              turno,
              DateTime(
                inicio.year,
                inicio.month,
                inicio.day +
                    (DiaSemana.values
                                .firstWhere((d) => d.name == turno.diaSemana)
                                .index +
                            1) %
                        7,
              ),
            ),
      ]);
      if (!mounted || solicitud != _solicitudPacientes) return;
      setState(() => agenda.reservas = resultados.expand((r) => r).toList());
    } on ApiError catch (error) {
      if (mounted && solicitud == _solicitudPacientes) {
        setState(() => _errorPacientes = error.mensajeDeBackend);
      }
    } catch (_) {
      if (mounted && solicitud == _solicitudPacientes) {
        setState(
          () => _errorPacientes =
              textosActuales.medErrorPacientesTurno,
        );
      }
    } finally {
      if (mounted && solicitud == _solicitudPacientes) {
        setState(() => _cargandoPacientes = false);
      }
    }
  }

  void _aplicarFiltroConsultas() {
    if (!_consultasDisponibles) return;
    final minimo = int.tryParse(_minimoController.text);
    final maximo = int.tryParse(_maximoController.text);
    if ((_minimoController.text.isNotEmpty && minimo == null) ||
        (_maximoController.text.isNotEmpty && maximo == null)) {
      setState(() => _errorFiltro = textosActuales.medCantidadesInvalidas);
      return;
    }
    if (minimo != null && maximo != null && minimo > maximo) {
      setState(() => _errorFiltro = textosActuales.medMinimoSuperaMaximo);
      return;
    }
    setState(() {
      _minimoAplicado = minimo;
      _maximoAplicado = maximo;
      _errorFiltro = null;
    });
  }

  void _limpiarFiltroConsultas() {
    _minimoController.clear();
    _maximoController.clear();
    setState(() {
      _minimoAplicado = null;
      _maximoAplicado = null;
      _errorFiltro = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final especialidadesFiltradas = _especialidades
        .where(
          (especialidad) =>
              contieneBusqueda(especialidad.nombre, _busquedaEspecialidad) &&
              (_filtroPaseEspecialidad == null ||
                  especialidad.requierePase == _filtroPaseEspecialidad),
        )
        .toList()
      ..sort((a, b) {
        if (_ordenEspecialidades == 'pase') {
          final porPase = (a.requierePase ? 1 : 0).compareTo(
            b.requierePase ? 1 : 0,
          );
          if (porPase != 0) {
            return _especialidadesAscendente ? porPase : -porPase;
          }
          return compararSinTildes(a.nombre, b.nombre);
        }
        final porNombre = compararSinTildes(a.nombre, b.nombre);
        return _especialidadesAscendente ? porNombre : -porNombre;
      });

    return PaginaContenido(
      titulo: textosActuales.medMisTurnos,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListadoTurnosView(
            embebido: true,
            medicoId: _agenda.medicoId,
            turnos: _agenda.turnos,
            reservas: _agenda.reservas,
            seleccion: _agenda.seleccion,
            controlesAgenda: _construirFiltroConsultas(),
            minimoConsultas: _minimoAplicado,
            maximoConsultas: _maximoAplicado,
            ordenDias: _ordenDias,
            ordenAscendente: _diasAscendente,
            consultasDisponibles: _consultasDisponibles,
            cargandoConsultas: _cargandoTurnos || _cargandoPacientes,
            onVerHistoria: widget.onVerHistoria,
          ),
          const SizedBox(height: AppTheme.espacioLg),
          _construirSeccionEspecialidades(especialidadesFiltradas),
        ],
      ),
    );
  }

  Widget _construirFiltroConsultas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(textosActuales.medReservasPorDia, style: AppTheme.etiquetaCampo),
        const SizedBox(height: AppTheme.espacioXs),
        Text(
          textosActuales.medReservasPorDiaExplicacion,
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(height: AppTheme.espacioMd),
        LayoutBuilder(
          builder: (context, constraints) {
            final campos = [
              Expanded(
                child: _campoCantidad(_minimoController, textosActuales.medMinimoReservas),
              ),
              const SizedBox(width: AppTheme.espacioMd),
              Expanded(
                child: _campoCantidad(_maximoController, textosActuales.medMaximoReservas),
              ),
            ];
            return constraints.maxWidth < AppTheme.anchoMovil
                ? Column(
                    children: [
                      _campoCantidad(_minimoController, textosActuales.medMinimoReservas),
                      const SizedBox(height: AppTheme.espacioSm),
                      _campoCantidad(_maximoController, textosActuales.medMaximoReservas),
                    ],
                  )
                : Row(children: campos);
          },
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Wrap(
          spacing: AppTheme.espacioSm,
          runSpacing: AppTheme.espacioSm,
          children: [
            FilledButton.icon(
              onPressed: _consultasDisponibles ? _aplicarFiltroConsultas : null,
              icon: const Icon(Icons.filter_list),
              label: Text(textosActuales.medFiltrarDias),
            ),
            OutlinedButton(
              onPressed: _consultasDisponibles ? _limpiarFiltroConsultas : null,
              child: Text(textosActuales.medLimpiarFiltro),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Wrap(
          spacing: AppTheme.espacioSm,
          runSpacing: AppTheme.espacioSm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(textosActuales.medFiltrosAplicados, style: AppTheme.textoAyudaCampo),
            if (_minimoAplicado == null && _maximoAplicado == null)
              Text(
                textosActuales.medSinFiltrosReservas,
                style: AppTheme.textoAyudaCampo,
              ),
            if (_minimoAplicado != null)
              Chip(label: Text(textosActuales.medMinimoDato(_minimoAplicado!))),
            if (_maximoAplicado != null)
              Chip(label: Text(textosActuales.medMaximoDato(_maximoAplicado!))),
          ],
        ),
        const SizedBox(height: AppTheme.espacioMd),
        SelectorOrden(
          clave: 'orden-dias-medico',
          campos: {
            OrdenDiasAgenda.fecha.name: textosActuales.funDia,
            OrdenDiasAgenda.reservas.name: textosActuales.pacReservas,
          },
          campo: _ordenDias.name,
          ascendente: _diasAscendente,
          onCambio: (campo, ascendente) => setState(() {
            _ordenDias = OrdenDiasAgenda.values.byName(campo);
            _diasAscendente = ascendente;
          }),
        ),
        if (_errorFiltro != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          _mensajeError(_errorFiltro!),
        ],
        if (_errorTurnos != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          _mensajeError(_errorTurnos!),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _cargandoTurnos ? null : _cargarTurnos,
              icon: const Icon(Icons.refresh),
              label: Text(textosActuales.comunReintentar),
            ),
          ),
        ],
        if (_cargandoTurnos || _cargandoPacientes) ...[
          const SizedBox(height: AppTheme.espacioMd),
          const LinearProgressIndicator(),
        ],
        if (_errorPacientes != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          _mensajeError(_errorPacientes!),
          TextButton(
            onPressed: _cargarPacientes,
            child: Text(textosActuales.medReintentarPacientes),
          ),
        ],
      ],
    );
  }

  Widget _campoCantidad(TextEditingController controller, String etiqueta) =>
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: etiqueta),
        onSubmitted: (_) => _aplicarFiltroConsultas(),
      );

  Widget _construirSeccionEspecialidades(
    List<Especialidad> especialidadesFiltradas,
  ) {
    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const ValueKey('encabezado-especialidades-medico'),
            borderRadius: BorderRadius.circular(AppTheme.radio),
            onTap: () => setState(
              () => _especialidadesExpandidas = !_especialidadesExpandidas,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppTheme.altoTapMinimo,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      textosActuales.medEspecialidades,
                      style: AppTheme.tituloSeccion,
                    ),
                  ),
                  Icon(
                    _especialidadesExpandidas
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: AppTheme.paleta(context).textoSecundario,
                  ),
                ],
              ),
            ),
          ),
          if (_especialidadesExpandidas)
            ..._contenidoEspecialidades(especialidadesFiltradas),
        ],
      ),
    );
  }

  List<Widget> _contenidoEspecialidades(
    List<Especialidad> especialidadesFiltradas,
  ) {
    return [
      const SizedBox(height: AppTheme.espacioXs),
      Text(
        textosActuales.medEspecialidadesExplicacion,
        style: AppTheme.descripcionPagina,
      ),
      const SizedBox(height: AppTheme.espacioMd),
      TextField(
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: textosActuales.medBuscarEspecialidadNombre,
        ),
        onChanged: (valor) => setState(() => _busquedaEspecialidad = valor),
      ),
      const SizedBox(height: AppTheme.espacioMd),
      DropdownButtonFormField<String>(
        key: const ValueKey('filtro-pase-especialidades-medico'),
        isExpanded: true,
        initialValue: switch (_filtroPaseEspecialidad) {
          null => 'todas',
          true => 'con',
          false => 'sin',
        },
        decoration: InputDecoration(labelText: textosActuales.admPasePrevio),
        items: [
          DropdownMenuItem(
            value: 'todas',
            child: Text(textosActuales.pacTodasEspecialidades),
          ),
          DropdownMenuItem(
            value: 'con',
            child: Text(textosActuales.medRequierePase),
          ),
          DropdownMenuItem(
            value: 'sin',
            child: Text(textosActuales.medNoRequierePase),
          ),
        ],
        onChanged: (valor) => setState(
          () => _filtroPaseEspecialidad = switch (valor) {
            'con' => true,
            'sin' => false,
            _ => null,
          },
        ),
      ),
      const SizedBox(height: AppTheme.espacioMd),
      SelectorOrden(
        clave: 'orden-especialidades-medico',
        campos: {
          'nombre': textosActuales.comunNombre,
          'pase': textosActuales.admPasePrevio,
        },
        campo: _ordenEspecialidades,
        ascendente: _especialidadesAscendente,
        onCambio: (campo, ascendente) => setState(() {
          _ordenEspecialidades = campo;
          _especialidadesAscendente = ascendente;
        }),
      ),
      const SizedBox(height: AppTheme.espacioSm),
      if (_errorEspecialidades != null) ...[
        _mensajeError(_errorEspecialidades!),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _cargandoEspecialidades ? null : _cargarEspecialidades,
            icon: const Icon(Icons.refresh),
            label: Text(textosActuales.comunReintentar),
          ),
        ),
      ] else if (_cargandoEspecialidades && _especialidades.isEmpty)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(AppTheme.espacioLg),
            child: CircularProgressIndicator(),
          ),
        )
      else if (_especialidades.isEmpty)
        Text(textosActuales.medSinEspecialidades)
      else if (especialidadesFiltradas.isEmpty)
        Text(textosActuales.medSinEspecialidadesNombre)
      else
        for (final especialidad in especialidadesFiltradas)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.medical_services_outlined),
            title: Text(especialidad.nombre),
            subtitle: Chip(
              label: Text(
                especialidad.requierePase
                    ? textosActuales.medRequierePase
                    : textosActuales.medNoRequierePase,
              ),
              backgroundColor: especialidad.requierePase
                  ? AppTheme.paleta(context).primarioSuave
                  : AppTheme.paleta(context).fondoCaja,
            ),
          ),
    ];
  }

  Widget _mensajeError(String mensaje) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: esquema.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: esquema.error),
      ),
      child: Text(
        mensaje,
        style: AppTheme.textoErrorCampo.copyWith(
          color: esquema.onErrorContainer,
        ),
      ),
    );
  }
}
