import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogos.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';

class ListadoEspecialidadesView extends StatefulWidget {
  const ListadoEspecialidadesView({
    super.key,
    this.especialidades,
    this.repositorio,
    this.sesion,
  });

  final List<Especialidad>? especialidades;
  final EspecialidadRepository? repositorio;

  /// Sesión iniciada del app (CU 1.1): fuente del token del repo HTTP.
  /// `null` en tests aislados (inyectan su repo por constructor).
  final SesionActual? sesion;

  @override
  State<ListadoEspecialidadesView> createState() =>
      _ListadoEspecialidadesViewState();
}

class _ListadoEspecialidadesViewState extends State<ListadoEspecialidadesView> {
  EspecialidadRepository? _repositorio;
  EspecialidadRepository get _repo => _repositorio ??=
      widget.repositorio ?? crearEspecialidadRepository(sesion: widget.sesion);

  List<Especialidad> _especialidades = const [];
  final _cambiosEnCurso = <int>{};
  String _busqueda = '';
  bool? _filtroPase;
  String _ordenCampo = 'nombre';
  bool _ordenAscendente = true;
  bool _cargando = true;
  String? _error;
  String? _mensaje;

  @override
  void initState() {
    super.initState();
    _especialidades = widget.especialidades ?? const [];
    _cargando = widget.especialidades == null;
    if (_cargando) _cargarEspecialidades(mostrarCarga: false);
  }

  Future<void> _cargarEspecialidades({bool mostrarCarga = true}) async {
    if (mostrarCarga) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final especialidades = await _repo.listar();
      if (!mounted) return;
      setState(() {
        _especialidades = especialidades;
        _mensaje = null;
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _confirmarCambio(
    Especialidad especialidad,
    bool requierePase,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar cambio'),
        content: Text(
          '¿Querés ${requierePase ? 'activar' : 'desactivar'} el pase previo '
          'para ${especialidad.nombre}? Este cambio solo se aplica a nuevas '
          'reservas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() {
      _cambiosEnCurso.add(especialidad.id);
      _error = null;
      _mensaje = null;
    });
    try {
      final actualizada = await _repo.configurarPasePrevio(
        especialidadId: especialidad.id,
        requierePase: requierePase,
      );
      if (!mounted) return;
      setState(() {
        _especialidades = [
          for (final item in _especialidades)
            if (item.id == actualizada.id) actualizada else item,
        ];
        _mensaje =
            '${actualizada.nombre}: '
            '${actualizada.requierePase ? 'requiere' : 'no requiere'} pase '
            'previo. Cambio guardado; aplica a nuevas reservas.';
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) {
        setState(() => _cambiosEnCurso.remove(especialidad.id));
      }
    }
  }

  void _limpiarFiltros() {
    setState(() {
      _busqueda = '';
      _filtroPase = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final consulta = _busqueda.trim().toLowerCase();
    final resultados = _especialidades
        .where(
          (especialidad) =>
              especialidad.nombre.toLowerCase().contains(consulta) &&
              (_filtroPase == null || especialidad.requierePase == _filtroPase),
        )
        .toList()
      ..sort((a, b) {
        if (_ordenCampo == 'pase') {
          final porPase = (a.requierePase ? 1 : 0).compareTo(
            b.requierePase ? 1 : 0,
          );
          if (porPase != 0) return _ordenAscendente ? porPase : -porPase;
        } else {
          final porNombre = a.nombre.toLowerCase().compareTo(
            b.nombre.toLowerCase(),
          );
          if (porNombre != 0) {
            return _ordenAscendente ? porNombre : -porNombre;
          }
        }
        final porNombre = a.nombre.toLowerCase().compareTo(
          b.nombre.toLowerCase(),
        );
        return porNombre != 0 ? porNombre : a.id.compareTo(b.id);
      });

    return SeccionAdminView(
      seccion: SeccionAdmin.listadoEspecialidades,
      mostrarEncabezado: false,
      contenido: Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final compacto = constraints.maxWidth < 560;
                final titulo = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Listado de Especialidades Médicas',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppTheme.espacioXs),
                    const Text(
                      'Consulta todas las especialidades y modifica si '
                      'requieren pase previo.',
                      style: AppTheme.descripcionPagina,
                    ),
                  ],
                );
                final alta = OutlinedButton.icon(
                  onPressed: () =>
                      context.goNamed(RutaApp.adminAltaEspecialidades.name),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Alta de especialidades'),
                );
                if (compacto) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      titulo,
                      const SizedBox(height: AppTheme.espacioMd),
                      Align(alignment: Alignment.centerLeft, child: alta),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titulo),
                    const SizedBox(width: AppTheme.espacioMd),
                    alta,
                  ],
                );
              },
            ),
            const SizedBox(height: AppTheme.espacioLg),
            LayoutBuilder(
              builder: (context, constraints) {
                final filtro = DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _filtroPase == null
                      ? 'todas'
                      : _filtroPase!
                      ? 'con'
                      : 'sin',
                  decoration: const InputDecoration(labelText: 'Pase previo'),
                  items: const [
                    DropdownMenuItem(
                      value: 'todas',
                      child: Text('Todas las especialidades'),
                    ),
                    DropdownMenuItem(
                      value: 'con',
                      child: Text('Requiere pase'),
                    ),
                    DropdownMenuItem(
                      value: 'sin',
                      child: Text('No requiere pase'),
                    ),
                  ],
                  onChanged: (valor) => setState(
                    () => _filtroPase = switch (valor) {
                      'con' => true,
                      'sin' => false,
                      _ => null,
                    },
                  ),
                );
                final busqueda = TextField(
                  decoration: const InputDecoration(
                    labelText: 'Buscar por nombre',
                    hintText: 'Escribe el nombre de una especialidad...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (valor) => setState(() => _busqueda = valor),
                );
                if (constraints.maxWidth < 560) {
                  return Column(
                    children: [
                      filtro,
                      const SizedBox(height: AppTheme.espacioMd),
                      busqueda,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: filtro),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(flex: 9, child: busqueda),
                  ],
                );
              },
            ),
            const SizedBox(height: AppTheme.espacioMd),
            LayoutBuilder(
              builder: (context, constraints) {
                final ordenarPor = DropdownButtonFormField<String>(
                  key: const ValueKey('orden-especialidades-campo'),
                  isExpanded: true,
                  initialValue: _ordenCampo,
                  decoration: const InputDecoration(labelText: 'Ordenar por'),
                  items: const [
                    DropdownMenuItem(
                      value: 'nombre',
                      child: Text('Nombre'),
                    ),
                    DropdownMenuItem(
                      value: 'pase',
                      child: Text('Pase previo'),
                    ),
                  ],
                  onChanged: (valor) {
                    if (valor != null) {
                      setState(() => _ordenCampo = valor);
                    }
                  },
                );
                final direccion = DropdownButtonFormField<String>(
                  key: const ValueKey('orden-especialidades-direccion'),
                  isExpanded: true,
                  initialValue: _ordenAscendente ? 'asc' : 'desc',
                  decoration: const InputDecoration(labelText: 'Orden'),
                  items: const [
                    DropdownMenuItem(
                      value: 'asc',
                      child: Text('Ascendente'),
                    ),
                    DropdownMenuItem(
                      value: 'desc',
                      child: Text('Descendente'),
                    ),
                  ],
                  onChanged: (valor) {
                    if (valor != null) {
                      setState(() => _ordenAscendente = valor == 'asc');
                    }
                  },
                );
                if (constraints.maxWidth < 560) {
                  return Column(
                    children: [
                      ordenarPor,
                      const SizedBox(height: AppTheme.espacioMd),
                      direccion,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: ordenarPor),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(child: direccion),
                  ],
                );
              },
            ),
            const SizedBox(height: AppTheme.espacioSm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _busqueda.isEmpty && _filtroPase == null
                    ? null
                    : _limpiarFiltros,
                child: const Text('Limpiar filtros'),
              ),
            ),
            if (_mensaje != null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _Aviso(texto: _mensaje!, esError: false),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _Aviso(texto: _error!, esError: true),
            ],
            if (_cargando) ...[
              const SizedBox(height: AppTheme.espacioMd),
              const LinearProgressIndicator(),
            ],
            if (_error != null && _especialidades.isEmpty) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _cargando ? null : _cargarEspecialidades,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ),
            ],
            if (!_cargando &&
                (_error == null || _especialidades.isNotEmpty)) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Text(
                '${resultados.length} '
                '${resultados.length == 1 ? 'especialidad encontrada' : 'especialidades encontradas'}',
                style: AppTheme.textoAyudaCampo,
              ),
              const SizedBox(height: AppTheme.espacioSm),
              if (resultados.isEmpty)
                Tarjeta(
                  padding: const EdgeInsets.all(AppTheme.espacioMd),
                  child: Text(
                    _especialidades.isEmpty
                        ? 'No hay especialidades disponibles.'
                        : 'No hay especialidades que coincidan con los filtros.',
                  ),
                ),
              for (final especialidad in resultados) ...[
                const SizedBox(height: AppTheme.espacioSm),
                _TarjetaEspecialidad(
                  especialidad: especialidad,
                  cargando: _cambiosEnCurso.contains(especialidad.id),
                  onChanged: (valor) => _confirmarCambio(especialidad, valor),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TarjetaEspecialidad extends StatelessWidget {
  const _TarjetaEspecialidad({
    required this.especialidad,
    required this.cargando,
    required this.onChanged,
  });

  final Especialidad especialidad;
  final bool cargando;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Tarjeta(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(especialidad.nombre, style: AppTheme.etiquetaCampo),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.primarioSuave,
                borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioSm + 2,
                  vertical: AppTheme.espacioXs + 2,
                ),
                child: Text(
                  especialidad.requierePase
                      ? 'Requiere pase previo'
                      : 'No requiere pase previo',
                  style: AppTheme.textoInsignia,
                ),
              ),
            ),
          ],
        ),
        if (especialidad.descripcion.isNotEmpty) ...[
          const SizedBox(height: AppTheme.espacioXs),
          Text(especialidad.descripcion, style: AppTheme.textoAyudaCampo),
        ],
        const SizedBox(height: AppTheme.espacioSm),
        Row(
          children: [
            Switch.adaptive(
              value: especialidad.requierePase,
              onChanged: cargando ? null : onChanged,
            ),
            const SizedBox(width: AppTheme.espacioXs),
            const Expanded(child: Text('Requiere pase previo')),
            if (cargando) ...[
              const SizedBox(width: AppTheme.espacioSm),
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, required this.esError});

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
      child: Text(texto, style: TextStyle(color: AppTheme.texto)),
    );
  }
}
