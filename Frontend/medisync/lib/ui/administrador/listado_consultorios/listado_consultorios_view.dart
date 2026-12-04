import 'package:flutter/material.dart';

import '../../../data/repositories/consultorio_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogos.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';
import '../../../l10n/idioma_app.dart';

class ListadoConsultoriosView extends StatefulWidget {
  const ListadoConsultoriosView({
    super.key,
    this.consultorios,
    this.repositorio,
    this.sesion,
  });

  final List<Consultorio>? consultorios;
  final ConsultorioRepository? repositorio;
  final SesionActual? sesion;

  @override
  State<ListadoConsultoriosView> createState() =>
      _ListadoConsultoriosViewState();
}

class _ListadoConsultoriosViewState extends State<ListadoConsultoriosView> {
  ConsultorioRepository? _repositorio;
  ConsultorioRepository get _repo => _repositorio ??=
      widget.repositorio ?? crearConsultorioRepository(sesion: widget.sesion);

  final _busquedaIdController = TextEditingController();
  final _busquedaNumeroController = TextEditingController();
  List<Consultorio> _consultorios = const [];
  int? _piso;
  String _busquedaId = '';
  String _busquedaNumero = '';
  String _ordenCampo = 'numero';
  bool _ordenAscendente = true;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _consultorios = widget.consultorios ?? const [];
    _cargando = widget.consultorios == null;
    if (_cargando) _cargarConsultorios(mostrarCarga: false);
  }

  @override
  void dispose() {
    _busquedaIdController.dispose();
    _busquedaNumeroController.dispose();
    super.dispose();
  }

  Future<void> _cargarConsultorios({bool mostrarCarga = true}) async {
    if (mostrarCarga) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final consultorios = await _repo.listar();
      if (!mounted) return;
      setState(() => _consultorios = consultorios);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _limpiarFiltros() {
    _busquedaIdController.clear();
    _busquedaNumeroController.clear();
    setState(() {
      _busquedaId = '';
      _busquedaNumero = '';
      _piso = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pisos = _consultorios.map((item) => item.piso).toSet().toList()
      ..sort();
    final idBuscado = _busquedaId.trim();
    final numeroBuscado = _busquedaNumero.trim();
    final resultados =
        _consultorios
            .where(
              (consultorio) =>
                  (idBuscado.isEmpty ||
                      consultorio.id.toString().contains(idBuscado)) &&
                  (numeroBuscado.isEmpty ||
                      consultorio.numero.toString().contains(numeroBuscado)) &&
                  (_piso == null || consultorio.piso == _piso),
            )
            .toList()
          ..sort((a, b) {
            final comparacion = switch (_ordenCampo) {
              'id' => a.id.compareTo(b.id),
              'piso' => a.piso.compareTo(b.piso),
              _ => a.numero.compareTo(b.numero),
            };
            if (comparacion != 0) {
              return _ordenAscendente ? comparacion : -comparacion;
            }
            final porNumero = a.numero.compareTo(b.numero);
            if (porNumero != 0) return porNumero;
            return a.id.compareTo(b.id);
          });

    return SeccionAdminView(
      seccion: SeccionAdmin.listadoConsultorios,
      mostrarEncabezado: false,
      contenido: Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              textosActuales.admListadoConsultorios,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTheme.espacioXs),
            Text(
              textosActuales.admListadoConsultoriosExplicacion,
              style: AppTheme.descripcionPagina,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            LayoutBuilder(
              builder: (context, constraints) {
                final filtroPiso = DropdownButtonFormField<String>(
                  key: const ValueKey('filtro-consultorio-piso'),
                  isExpanded: true,
                  initialValue: _piso == null ? 'todos' : '$_piso',
                  decoration: InputDecoration(labelText: textosActuales.funPisoEtiqueta),
                  items: [
                    DropdownMenuItem(
                      value: 'todos',
                      child: Text(textosActuales.funTodosLosPisos),
                    ),
                    for (final piso in pisos)
                      DropdownMenuItem(
                        value: '$piso',
                        child: Text(textosActuales.funPiso(piso)),
                      ),
                  ],
                  onChanged: (valor) =>
                      setState(() => _piso = int.tryParse(valor ?? '')),
                );
                final filtroId = TextField(
                  key: const ValueKey('filtro-consultorio-id'),
                  controller: _busquedaIdController,
                  decoration: InputDecoration(
                    labelText: textosActuales.admBuscarPorId,
                    hintText: textosActuales.admIdConsultorio,
                    prefixIcon: Icon(Icons.tag),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (valor) => setState(() => _busquedaId = valor),
                );
                final filtroNumero = TextField(
                  key: const ValueKey('filtro-consultorio-numero'),
                  controller: _busquedaNumeroController,
                  decoration: InputDecoration(
                    labelText: textosActuales.admBuscarPorNumero,
                    hintText: textosActuales.admNumeroConsultorio,
                    prefixIcon: Icon(Icons.search),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (valor) => setState(() => _busquedaNumero = valor),
                );

                if (constraints.maxWidth < 720) {
                  return Column(
                    children: [
                      filtroPiso,
                      const SizedBox(height: AppTheme.espacioMd),
                      filtroId,
                      const SizedBox(height: AppTheme.espacioMd),
                      filtroNumero,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: filtroPiso),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(flex: 4, child: filtroId),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(flex: 5, child: filtroNumero),
                  ],
                );
              },
            ),
            const SizedBox(height: AppTheme.espacioMd),
            LayoutBuilder(
              builder: (context, constraints) {
                final ordenarPor = DropdownButtonFormField<String>(
                  key: const ValueKey('orden-consultorio-campo'),
                  isExpanded: true,
                  initialValue: _ordenCampo,
                  decoration: InputDecoration(labelText: textosActuales.admOrdenarPor),
                  items: [
                    DropdownMenuItem(value: 'piso', child: Text(textosActuales.funPisoEtiqueta)),
                    DropdownMenuItem(value: 'id', child: Text(textosActuales.admId)),
                    DropdownMenuItem(value: 'numero', child: Text(textosActuales.funNumero)),
                  ],
                  onChanged: (valor) {
                    if (valor != null) {
                      setState(() => _ordenCampo = valor);
                    }
                  },
                );
                final direccion = DropdownButtonFormField<String>(
                  key: const ValueKey('orden-consultorio-direccion'),
                  isExpanded: true,
                  initialValue: _ordenAscendente ? 'asc' : 'desc',
                  decoration: InputDecoration(labelText: textosActuales.admOrden),
                  items: [
                    DropdownMenuItem(value: 'asc', child: Text(textosActuales.admAscendente)),
                    DropdownMenuItem(value: 'desc', child: Text(textosActuales.admDescendente)),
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
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed:
                    _busquedaId.isEmpty &&
                        _busquedaNumero.isEmpty &&
                        _piso == null
                    ? null
                    : _limpiarFiltros,
                child: Text(textosActuales.pacLimpiarFiltros),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _AvisoConsultorios(texto: _error!, esError: true),
            ],
            if (_cargando) ...[
              const SizedBox(height: AppTheme.espacioMd),
              const LinearProgressIndicator(),
            ],
            if (_error != null && _consultorios.isEmpty) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _cargando ? null : _cargarConsultorios,
                  icon: const Icon(Icons.refresh),
                  label: Text(textosActuales.comunReintentar),
                ),
              ),
            ],
            if (!_cargando && (_error == null || _consultorios.isNotEmpty)) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Text(
                textosActuales.admConsultoriosEncontrados(resultados.length),
                style: AppTheme.textoAyudaCampo,
              ),
              const SizedBox(height: AppTheme.espacioSm),
              if (resultados.isEmpty)
                Tarjeta(
                  padding: const EdgeInsets.all(AppTheme.espacioMd),
                  child: Text(
                    _consultorios.isEmpty
                        ? textosActuales.funSinConsultorios
                        : textosActuales.funSinConsultoriosFiltros,
                  ),
                ),
              for (final consultorio in resultados) ...[
                const SizedBox(height: AppTheme.espacioSm),
                Tarjeta(
                  padding: const EdgeInsets.all(AppTheme.espacioMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        textosActuales.pacConsultorioNumero(consultorio.numero),
                        style: AppTheme.etiquetaCampo,
                      ),
                      const SizedBox(height: AppTheme.espacioXs),
                      Text(textosActuales.admIdPiso(consultorio.id, consultorio.piso)),
                      if (consultorio.ubicacion.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.espacioXs),
                        Text(
                          consultorio.ubicacion,
                          style: AppTheme.textoAyudaCampo,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AvisoConsultorios extends StatelessWidget {
  const _AvisoConsultorios({required this.texto, required this.esError});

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
