import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/turno_repo.dart';
import '../../../data/repositories/turno_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/turno.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';

class TurnosAsignadosView extends StatefulWidget {
  const TurnosAsignadosView({
    super.key,
    this.sesion,
    this.repositorio,
    this.repositorioEspecialidades,
  });

  final SesionActual? sesion;
  final TurnoRepo? repositorio;
  final EspecialidadRepository? repositorioEspecialidades;

  @override
  State<TurnosAsignadosView> createState() => _TurnosAsignadosViewState();
}

class _TurnosAsignadosViewState extends State<TurnosAsignadosView> {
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
  String _busquedaEspecialidad = '';

  @override
  void initState() {
    super.initState();
    _cargarTurnos();
    _cargarEspecialidades();
  }

  @override
  void dispose() {
    _minimoController.dispose();
    _maximoController.dispose();
    super.dispose();
  }

  Future<void> _cargarTurnos({int? minimoReservas, int? maximoReservas}) async {
    setState(() {
      _cargandoTurnos = true;
      _errorTurnos = null;
      _errorFiltro = null;
    });

    try {
      final turnos = await _turnoRepo.listarMisTurnos(
        minimoReservas: minimoReservas,
        maximoReservas: maximoReservas,
      );
      if (!mounted) return;
      setState(() => _turnos = turnos);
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

  void _aplicarFiltroReservas() {
    final minimo = int.tryParse(_minimoController.text);
    final maximo = int.tryParse(_maximoController.text);
    if ((_minimoController.text.isNotEmpty && minimo == null) ||
        (_maximoController.text.isNotEmpty && maximo == null)) {
      setState(() => _errorFiltro = 'Ingresá cantidades de reservas válidas.');
      return;
    }
    if (minimo != null && maximo != null && minimo > maximo) {
      setState(() => _errorFiltro = 'El mínimo no puede superar al máximo.');
      return;
    }
    _cargarTurnos(minimoReservas: minimo, maximoReservas: maximo);
  }

  void _limpiarFiltroReservas() {
    _minimoController.clear();
    _maximoController.clear();
    _cargarTurnos();
  }

  @override
  Widget build(BuildContext context) {
    final especialidadesPorId = {
      for (final especialidad in _especialidades) especialidad.id: especialidad,
    };
    final especialidadesFiltradas = _especialidades
        .where(
          (especialidad) => especialidad.nombre.toLowerCase().contains(
            _busquedaEspecialidad.trim().toLowerCase(),
          ),
        )
        .toList(growable: false);

    return PaginaContenido(
      titulo: 'Mis turnos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _construirSeccionTurnos(especialidadesPorId),
          const SizedBox(height: AppTheme.espacioLg),
          _construirSeccionEspecialidades(especialidadesFiltradas),
        ],
      ),
    );
  }

  Widget _construirSeccionTurnos(Map<int, Especialidad> especialidades) {
    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Turnos asignados', style: AppTheme.tituloSeccion),
          const SizedBox(height: AppTheme.espacioXs),
          const Text(
            'Consultá tus turnos y filtrá por cantidad de reservas activas.',
            style: AppTheme.descripcionPagina,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final campos = [
                Expanded(
                  child: _campoCantidad(
                    _minimoController,
                    'Mínimo de reservas',
                  ),
                ),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(
                  child: _campoCantidad(
                    _maximoController,
                    'Máximo de reservas',
                  ),
                ),
              ];
              return constraints.maxWidth < AppTheme.anchoMovil
                  ? Column(
                      children: [
                        _campoCantidad(_minimoController, 'Mínimo de reservas'),
                        const SizedBox(height: AppTheme.espacioSm),
                        _campoCantidad(_maximoController, 'Máximo de reservas'),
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
                onPressed: _cargandoTurnos ? null : _aplicarFiltroReservas,
                icon: const Icon(Icons.filter_list),
                label: const Text('Filtrar turnos'),
              ),
              OutlinedButton(
                onPressed: _cargandoTurnos ? null : _limpiarFiltroReservas,
                child: const Text('Limpiar filtro'),
              ),
            ],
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
                onPressed: _cargandoTurnos ? null : () => _cargarTurnos(),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ),
          ],
          const SizedBox(height: AppTheme.espacioMd),
          if (_cargandoTurnos)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppTheme.espacioLg),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_turnos.isEmpty)
            const Text('No hay turnos para mostrar.')
          else
            for (final turno in _turnos)
              _tarjetaTurno(turno, especialidades[turno.especialidadId]),
        ],
      ),
    );
  }

  Widget _campoCantidad(TextEditingController controller, String etiqueta) =>
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: etiqueta),
        onSubmitted: (_) => _aplicarFiltroReservas(),
      );

  Widget _tarjetaTurno(Turno turno, Especialidad? especialidad) {
    final cantidad = turno.cantidadReservas;
    return Padding(
      padding: const EdgeInsets.only(top: AppTheme.espacioSm),
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.event_available_outlined),
          title: Text('${turno.diaSemana.etiqueta} · ${turno.franja}'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  especialidad?.nombre ??
                      (turno.especialidadId == null
                          ? 'Sin especialidad'
                          : 'Especialidad ${turno.especialidadId}'),
                  'Consultorio ${turno.consultorioId}',
                  turno.estado.etiqueta,
                ].join(' ? '),
              ),
              if (cantidad != null)
                Chip(
                  avatar: const Icon(Icons.people_outline),
                  label: Text(
                    '$cantidad ${cantidad == 1 ? 'reserva' : 'reservas'}',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirSeccionEspecialidades(
    List<Especialidad> especialidadesFiltradas,
  ) {
    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Especialidades', style: AppTheme.tituloSeccion),
          const SizedBox(height: AppTheme.espacioXs),
          const Text(
            'Buscá por nombre y consultá si se requiere pase previo.',
            style: AppTheme.descripcionPagina,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Buscar especialidad por nombre',
            ),
            onChanged: (valor) => setState(() => _busquedaEspecialidad = valor),
          ),
          const SizedBox(height: AppTheme.espacioSm),
          if (_errorEspecialidades != null) ...[
            _mensajeError(_errorEspecialidades!),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _cargandoEspecialidades
                    ? null
                    : _cargarEspecialidades,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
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
            const Text('No hay especialidades disponibles.')
          else if (especialidadesFiltradas.isEmpty)
            const Text('No se encontraron especialidades con ese nombre.')
          else
            for (final especialidad in especialidadesFiltradas)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.medical_services_outlined),
                title: Text(especialidad.nombre),
                subtitle: Chip(
                  label: Text(
                    especialidad.requierePase
                        ? 'Requiere pase'
                        : 'No requiere pase',
                  ),
                  backgroundColor: especialidad.requierePase
                      ? AppTheme.primarioSuave
                      : AppTheme.fondoCaja,
                ),
              ),
        ],
      ),
    );
  }

  Widget _mensajeError(String mensaje) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    decoration: BoxDecoration(
      color: AppTheme.peligroSuave,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.peligro),
    ),
    child: Text(mensaje, style: AppTheme.textoErrorCampo),
  );
}
