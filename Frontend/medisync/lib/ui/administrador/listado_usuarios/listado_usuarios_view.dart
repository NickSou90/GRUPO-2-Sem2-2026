import 'package:flutter/material.dart';

import '../../../data/repositories/usuario_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/busqueda_texto.dart';
import '../../../domain/models/catalogos.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';
import '../../../l10n/idioma_app.dart';

class ListadoUsuariosView extends StatefulWidget {
  const ListadoUsuariosView({
    super.key,
    this.usuarios,
    this.repositorio,
    this.sesion,
  });

  final List<Usuario>? usuarios;
  final UsuarioRepository? repositorio;
  final SesionActual? sesion;

  @override
  State<ListadoUsuariosView> createState() => _ListadoUsuariosViewState();
}

class _ListadoUsuariosViewState extends State<ListadoUsuariosView> {
  static const _sinGenero = 'sin-genero';

  UsuarioRepository? _repositorio;
  UsuarioRepository get _repo => _repositorio ??=
      widget.repositorio ?? crearUsuarioRepository(sesion: widget.sesion);

  final _busquedaNombreController = TextEditingController();
  final _busquedaCedulaController = TextEditingController();
  final _busquedaCorreoController = TextEditingController();
  List<Usuario> _usuarios = const [];
  final _bajasEnCurso = <int>{};
  String? _mensaje;
  String _busquedaNombre = '';
  String _busquedaCedula = '';
  String _busquedaCorreo = '';
  String? _genero;
  Perfil? _perfil;
  String _ordenCampo = 'apellido';
  bool _ordenAscendente = true;
  bool _cargando = true;
  String? _error;

  bool _esUsuarioActual(Usuario usuario) =>
      int.tryParse(widget.sesion?.sesion?.usuarioId ?? '') == usuario.id;

  @override
  void initState() {
    super.initState();
    _usuarios = widget.usuarios ?? const [];
    _cargando = widget.usuarios == null;
    if (_cargando) _cargarUsuarios(mostrarCarga: false);
  }

  @override
  void dispose() {
    _busquedaNombreController.dispose();
    _busquedaCedulaController.dispose();
    _busquedaCorreoController.dispose();
    super.dispose();
  }

  Future<void> _cargarUsuarios({bool mostrarCarga = true}) async {
    if (mostrarCarga) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final usuarios = await _repo.listar();
      if (!mounted) return;
      setState(() => _usuarios = usuarios);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _limpiarFiltros() {
    _busquedaNombreController.clear();
    _busquedaCedulaController.clear();
    _busquedaCorreoController.clear();
    setState(() {
      _busquedaNombre = '';
      _busquedaCedula = '';
      _busquedaCorreo = '';
      _genero = null;
      _perfil = null;
    });
  }

  String _nombreCompleto(Usuario usuario) =>
      '${usuario.nombre} ${usuario.apellido}'.trim();

  String _etiquetaGenero(String? genero) => switch (genero?.toUpperCase()) {
    'MASCULINO' => textosActuales.generoMasculino,
    'FEMENINO' => textosActuales.generoFemenino,
    'OTRO' => textosActuales.generoOtro,
    _ => textosActuales.admNoEspecificado,
  };

  Future<void> _confirmarBaja(Usuario usuario) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(textosActuales.admConfirmarBaja),
        content: Text(
          textosActuales.admConfirmarBajaTexto(_nombreCompleto(usuario)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(textosActuales.comunCancelar),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(textosActuales.admDarDeBaja),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() {
      _bajasEnCurso.add(usuario.id);
      _error = null;
      _mensaje = null;
    });
    try {
      await _repo.darDeBaja(usuario.id);
      if (!mounted) return;
      setState(() {
        _usuarios = _usuarios
            .where((item) => item.id != usuario.id)
            .toList(growable: false);
        _mensaje =
            textosActuales.admUsuarioDadoDeBaja(_nombreCompleto(usuario));
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } finally {
      if (mounted) {
        setState(() => _bajasEnCurso.remove(usuario.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultados =
        _usuarios
            .where(
              (usuario) =>
                  contieneBusqueda(_nombreCompleto(usuario), _busquedaNombre) &&
                  contieneBusqueda(usuario.cedula, _busquedaCedula) &&
                  contieneBusqueda(usuario.email, _busquedaCorreo) &&
                  (_genero == null ||
                      (_genero == _sinGenero
                          ? usuario.genero == null || usuario.genero!.isEmpty
                          : usuario.genero?.toUpperCase() == _genero)) &&
                  (_perfil == null || usuario.perfil == _perfil),
            )
            .toList()
          ..sort((a, b) {
            final comparacion = switch (_ordenCampo) {
              'nombre' => compararSinTildes(a.nombre, b.nombre),
              'cedula' => a.cedula.compareTo(b.cedula),
              'correo' => compararSinTildes(a.email, b.email),
              'genero' => _etiquetaGenero(
                a.genero,
              ).compareTo(_etiquetaGenero(b.genero)),
              'perfil' => a.perfil.texto.compareTo(b.perfil.texto),
              _ => compararSinTildes(a.apellido, b.apellido),
            };
            if (comparacion != 0) {
              return _ordenAscendente ? comparacion : -comparacion;
            }
            final porNombre = compararSinTildes(
              _nombreCompleto(a),
              _nombreCompleto(b),
            );
            if (porNombre != 0) return porNombre;
            return a.id.compareTo(b.id);
          });

    return SeccionAdminView(
      seccion: SeccionAdmin.listadoUsuarios,
      mostrarEncabezado: false,
      contenido: Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              textosActuales.admListadoUsuarios,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTheme.espacioXs),
            Text(
              textosActuales.admListadoUsuariosExplicacion,
              style: AppTheme.descripcionPagina,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            LayoutBuilder(
              builder: (context, constraints) {
                final filtroNombre = TextField(
                  key: const ValueKey('filtro-usuario-nombre'),
                  controller: _busquedaNombreController,
                  decoration: InputDecoration(
                    labelText: textosActuales.admBuscarPorNombre,
                    hintText: textosActuales.admNombreOApellido,
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (valor) => setState(() => _busquedaNombre = valor),
                );
                final filtroCedula = TextField(
                  key: const ValueKey('filtro-usuario-cedula'),
                  controller: _busquedaCedulaController,
                  decoration: InputDecoration(
                    labelText: textosActuales.admBuscarPorCedula,
                    hintText: textosActuales.comunCedula,
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (valor) => setState(() => _busquedaCedula = valor),
                );
                final filtroGenero = DropdownButtonFormField<String>(
                  key: const ValueKey('filtro-usuario-genero'),
                  isExpanded: true,
                  initialValue: _genero ?? 'todos',
                  decoration: InputDecoration(labelText: textosActuales.comunGenero),
                  items: [
                    DropdownMenuItem(value: 'todos', child: Text(textosActuales.admTodos)),
                    DropdownMenuItem(
                      value: 'MASCULINO',
                      child: Text(textosActuales.generoMasculino),
                    ),
                    DropdownMenuItem(
                      value: 'FEMENINO',
                      child: Text(textosActuales.generoFemenino),
                    ),
                    DropdownMenuItem(value: 'OTRO', child: Text(textosActuales.generoOtro)),
                    DropdownMenuItem(
                      value: _sinGenero,
                      child: Text(textosActuales.admNoEspecificado),
                    ),
                  ],
                  onChanged: (valor) => setState(
                    () => _genero = valor == null || valor == 'todos'
                        ? null
                        : valor,
                  ),
                );
                if (constraints.maxWidth < 760) {
                  return Column(
                    children: [
                      filtroNombre,
                      const SizedBox(height: AppTheme.espacioMd),
                      filtroCedula,
                      const SizedBox(height: AppTheme.espacioMd),
                      filtroGenero,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: filtroNombre),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(flex: 3, child: filtroCedula),
                    const SizedBox(width: AppTheme.espacioMd),
                    Expanded(flex: 3, child: filtroGenero),
                  ],
                );
              },
            ),
            const SizedBox(height: AppTheme.espacioMd),
            TextField(
              key: const ValueKey('filtro-usuario-correo'),
              controller: _busquedaCorreoController,
              decoration: InputDecoration(
                labelText: textosActuales.admBuscarPorCorreo,
                hintText: textosActuales.comunCorreoElectronico,
                prefixIcon: Icon(Icons.alternate_email),
              ),
              keyboardType: TextInputType.emailAddress,
              onChanged: (valor) => setState(() => _busquedaCorreo = valor),
            ),
            const SizedBox(height: AppTheme.espacioMd),
            DropdownButtonFormField<String>(
              key: const ValueKey('filtro-usuario-perfil'),
              isExpanded: true,
              initialValue: _perfil?.name ?? 'todos',
              decoration: InputDecoration(labelText: textosActuales.pacTipoUsuario),
              items: [
                DropdownMenuItem(
                  value: 'todos',
                  child: Text(textosActuales.admTodosLosTipos),
                ),
                for (final perfil in Perfil.values)
                  DropdownMenuItem(
                    value: perfil.name,
                    child: Text(perfil.texto),
                  ),
              ],
              onChanged: (valor) => setState(
                () => _perfil = valor == null || valor == 'todos'
                    ? null
                    : Perfil.values.byName(valor),
              ),
            ),
            const SizedBox(height: AppTheme.espacioMd),
            LayoutBuilder(
              builder: (context, constraints) {
                final ordenarPor = DropdownButtonFormField<String>(
                  key: const ValueKey('orden-usuario-campo'),
                  isExpanded: true,
                  initialValue: _ordenCampo,
                  decoration: InputDecoration(labelText: textosActuales.admOrdenarPor),
                  items: [
                    DropdownMenuItem(
                      value: 'apellido',
                      child: Text(textosActuales.comunApellido),
                    ),
                    DropdownMenuItem(value: 'nombre', child: Text(textosActuales.comunNombre)),
                    DropdownMenuItem(value: 'cedula', child: Text(textosActuales.pacCedula)),
                    DropdownMenuItem(value: 'correo', child: Text(textosActuales.admCorreo)),
                    DropdownMenuItem(value: 'genero', child: Text(textosActuales.comunGenero)),
                    DropdownMenuItem(value: 'perfil', child: Text(textosActuales.admTipo)),
                  ],
                  onChanged: (valor) {
                    if (valor != null) setState(() => _ordenCampo = valor);
                  },
                );
                final direccion = DropdownButtonFormField<String>(
                  key: const ValueKey('orden-usuario-direccion'),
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
                    _busquedaNombre.isEmpty &&
                        _busquedaCedula.isEmpty &&
                        _busquedaCorreo.isEmpty &&
                        _genero == null &&
                        _perfil == null
                    ? null
                    : _limpiarFiltros,
                child: Text(textosActuales.pacLimpiarFiltros),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _AvisoUsuarios(texto: _error!),
            ],
            if (_mensaje != null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _AvisoUsuarios(texto: _mensaje!, esError: false),
            ],
            if (_cargando) ...[
              const SizedBox(height: AppTheme.espacioMd),
              const LinearProgressIndicator(),
            ],
            if (_error != null && _usuarios.isEmpty) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _cargando ? null : _cargarUsuarios,
                  icon: const Icon(Icons.refresh),
                  label: Text(textosActuales.comunReintentar),
                ),
              ),
            ],
            if (!_cargando && (_error == null || _usuarios.isNotEmpty)) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Text(
                textosActuales.admUsuariosEncontrados(resultados.length),
                style: AppTheme.textoAyudaCampo,
              ),
              const SizedBox(height: AppTheme.espacioSm),
              if (resultados.isEmpty)
                Tarjeta(
                  padding: const EdgeInsets.all(AppTheme.espacioMd),
                  child: Text(
                    _usuarios.isEmpty
                        ? textosActuales.admSinUsuariosDisponibles
                        : textosActuales.admSinUsuariosFiltros,
                  ),
                ),
              for (final usuario in resultados) ...[
                const SizedBox(height: AppTheme.espacioSm),
                Tarjeta(
                  padding: const EdgeInsets.all(AppTheme.espacioMd),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AvatarPersona(
                        key: ValueKey('avatar-usuario-${usuario.id}'),
                        url: usuario.urlFotoPerfil,
                        nombre: _nombreCompleto(usuario),
                        radio: AppTheme.radioAvatarLista,
                      ),
                      const SizedBox(width: AppTheme.espacioMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nombreCompleto(usuario),
                              style: AppTheme.etiquetaCampo,
                            ),
                            const SizedBox(height: AppTheme.espacioXs),
                            Text(textosActuales.admIdCi(usuario.id, usuario.cedula)),
                            Text(
                              usuario.email,
                              key: ValueKey('correo-usuario-${usuario.id}'),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${usuario.perfil.texto} · ${_etiquetaGenero(usuario.genero)}',
                            ),
                            if (usuario.estado != null) ...[
                              const SizedBox(height: AppTheme.espacioXs),
                              Text(
                                textosActuales.funEstadoDato('${usuario.estado}'),
                                style: AppTheme.textoAyudaCampo,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTheme.espacioSm),
                      Tooltip(
                        message: _esUsuarioActual(usuario)
                            ? textosActuales.admNoPuedesDarteDeBaja
                            : textosActuales.admDarDeBajaA(_nombreCompleto(usuario)),
                        child: IconButton(
                          key: ValueKey('dar-baja-usuario-${usuario.id}'),
                          onPressed:
                              _esUsuarioActual(usuario) ||
                                  _bajasEnCurso.contains(usuario.id)
                              ? null
                              : () => _confirmarBaja(usuario),
                          color: AppTheme.colorConPaleta(
                            context,
                            AppTheme.peligro,
                          ),
                          icon: _bajasEnCurso.contains(usuario.id)
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.person_remove_outlined),
                          tooltip: textosActuales.admDarDeBaja,
                        ),
                      ),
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

class _AvisoUsuarios extends StatelessWidget {
  const _AvisoUsuarios({required this.texto, this.esError = true});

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
