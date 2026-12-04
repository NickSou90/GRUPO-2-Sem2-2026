import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/anuncio_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/anuncio.dart';
import '../../../domain/models/sesion.dart';
import '../../componentes/pagina_contenido.dart';
import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../estilos/app_theme.dart';
import 'reglas_archivos_novedad.dart';
import '../../../l10n/idioma_app.dart';

/// Lo que devuelve el formulario: en alta [rutasAEliminar] siempre está vacía.
typedef DatosFormularioNovedad = ({
  String titulo,
  String? texto,
  List<ImagenAnuncioAdjunta> imagenes,
  List<String> rutasAEliminar,
});

class NovedadesFuncionarioView extends StatelessWidget {
  const NovedadesFuncionarioView({
    super.key,
    required this.modelo,
    this.sesion,
  });

  final NovedadesViewModel modelo;
  final SesionActual? sesion;

  bool get _esFuncionario => sesion?.sesion?.perfil == Perfil.FUNCIONARIO;

  Future<void> _abrirFormulario(BuildContext context) async {
    final resultado = await showDialog<DatosFormularioNovedad>(
      context: context,
      builder: (context) => const _FormularioNovedad(),
    );
    if (resultado == null || !context.mounted) return;

    await _ejecutar(
      context,
      () => modelo.publicar(
        titulo: resultado.titulo,
        texto: resultado.texto,
        imagenes: resultado.imagenes,
      ),
      textosActuales.funNovedadPublicada,
    );
  }

  Future<void> _editar(BuildContext context, Anuncio novedad) async {
    final resultado = await showDialog<DatosFormularioNovedad>(
      context: context,
      builder: (context) => _FormularioNovedad(novedad: novedad),
    );
    if (resultado == null || !context.mounted) return;

    await _ejecutar(
      context,
      () => modelo.editar(
        id: novedad.id,
        titulo: resultado.titulo,
        texto: resultado.texto,
        rutasAEliminar: resultado.rutasAEliminar,
        imagenesNuevas: resultado.imagenes,
      ),
      textosActuales.funNovedadActualizada,
    );
  }

  Future<void> _eliminar(BuildContext context, Anuncio novedad) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(textosActuales.funEliminarNovedad),
        content: Text(
          textosActuales.funConfirmarEliminarNovedad(novedad.titulo),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(textosActuales.comunCancelar),
          ),
          FilledButton.icon(
            key: const ValueKey('confirmar-eliminar-novedad'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.peligro),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: Text(textosActuales.comunEliminar),
          ),
        ],
      ),
    );
    if (confirmado != true || !context.mounted) return;

    await _ejecutar(
      context,
      () => modelo.eliminar(novedad.id),
      textosActuales.funNovedadEliminada,
    );
  }

  Future<void> _ejecutar(
    BuildContext context,
    Future<void> Function() operacion,
    String mensajeExito,
  ) async {
    try {
      await operacion();
      if (context.mounted) _mostrarMensaje(context, mensajeExito);
    } on ApiError catch (error) {
      if (context.mounted) _mostrarMensaje(context, error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (context.mounted) _mostrarMensaje(context, error.message);
    }
  }

  void _mostrarMensaje(BuildContext context, String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Widget _acciones(BuildContext context, Anuncio novedad) => ListenableBuilder(
    listenable: modelo,
    builder: (context, _) {
      final ocupado = modelo.estaProcesando(novedad.id);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _BotonAccion(
            key: ValueKey('eliminar-novedad-${novedad.id}'),
            tooltip: textosActuales.funEliminarNovedad,
            icono: Icons.delete_outline,
            color: AppTheme.peligro,
            ocupado: ocupado,
            onPressed: () => _eliminar(context, novedad),
          ),
          const SizedBox(width: AppTheme.espacioXs),
          _BotonAccion(
            key: ValueKey('editar-novedad-${novedad.id}'),
            tooltip: textosActuales.funEditarNovedad,
            icono: Icons.edit_outlined,
            color: AppTheme.paleta(context).primario,
            ocupado: ocupado,
            onPressed: () => _editar(context, novedad),
          ),
        ],
      );
    },
  );

  Widget _contenido(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_esFuncionario)
        ListenableBuilder(
          listenable: modelo,
          builder: (context, _) => Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: modelo.publicando
                  ? null
                  : () => _abrirFormulario(context),
              icon: modelo.publicando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              label: Text(modelo.publicando ? textosActuales.funPublicando : textosActuales.funCrearNovedad),
            ),
          ),
        ),
      const SizedBox(height: AppTheme.espacioMd),
      ListaNovedades(
        modelo: modelo,
        acciones: _esFuncionario
            ? (novedad) => _acciones(context, novedad)
            : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: textosActuales.funGestionNovedades,
    descripcion:
        textosActuales.funGestionNovedadesExplicacion,
    child: sesion == null
        ? _contenido(context)
        : ListenableBuilder(
            listenable: sesion!,
            builder: (context, _) => _contenido(context),
          ),
  );
}

/// Botón cuadrado de color con un ícono (editar o eliminar una novedad).
class _BotonAccion extends StatelessWidget {
  const _BotonAccion({
    super.key,
    required this.tooltip,
    required this.icono,
    required this.color,
    required this.ocupado,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icono;
  final Color color;
  final bool ocupado;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tooltip,
    onPressed: ocupado ? null : onPressed,
    style: IconButton.styleFrom(
      backgroundColor: color,
      foregroundColor: AppTheme.paleta(context).superficie,
      disabledBackgroundColor: color.withValues(alpha: 0.5),
      fixedSize: const Size.square(AppTheme.ladoBotonAccionNovedad),
      minimumSize: const Size.square(AppTheme.ladoBotonAccionNovedad),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      ),
    ),
    icon: ocupado
        ?  SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.paleta(context).superficie,
            ),
          )
        : Icon(icono, size: 20),
  );
}

/// Formulario de alta o, si recibe [novedad], de edición.
class _FormularioNovedad extends StatefulWidget {
  const _FormularioNovedad({this.novedad});

  final Anuncio? novedad;

  @override
  State<_FormularioNovedad> createState() => _FormularioNovedadState();
}

class _FormularioNovedadState extends State<_FormularioNovedad> {
  final _formulario = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.novedad?.titulo);
  late final _texto = TextEditingController(text: widget.novedad?.texto);
  final _imagenes = <ImagenAnuncioAdjunta>[];

  /// Archivos que ya tiene la novedad y siguen en ella (solo en edición).
  late final _mediosActuales = List<MedioAnuncio>.of(
    widget.novedad?.medios ?? const [],
  );
  final _rutasAEliminar = <String>[];
  bool _seleccionandoImagenes = false;
  String? _errorImagenes;

  bool get _editando => widget.novedad != null;
  int get _cantidadArchivos => _mediosActuales.length + _imagenes.length;
  int get _bytesNuevos =>
      _imagenes.fold(0, (total, archivo) => total + archivo.bytes.length);

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  String? _requerido(String? valor) =>
      valor == null || valor.trim().isEmpty ? textosActuales.funCompletaCampo : null;

  String? _validarTexto(String? valor) {
    if ((valor == null || valor.trim().isEmpty) && _cantidadArchivos == 0) {
      return textosActuales.funTextoOArchivo;
    }
    return null;
  }

  void _quitarMedioActual(MedioAnuncio medio) {
    setState(() {
      _mediosActuales.remove(medio);
      _rutasAEliminar.add(medio.ruta!);
      _errorImagenes = null;
    });
    _formulario.currentState?.validate();
  }

  Future<void> _seleccionarImagenes() async {
    setState(() {
      _seleccionandoImagenes = true;
      _errorImagenes = null;
    });
    try {
      final resultado = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ReglasArchivosNovedad.extensionesPermitidas.toList(),
      );
      if (!mounted || resultado.isEmpty) return;

      // primero se miden y validan todos; recién después se leen los bytes,
      // para no cargar en memoria un video que igual se va a rechazar
      final tamanos = <({String nombreArchivo, int tamano})>[];
      for (final archivo in resultado) {
        final tamano = await archivo.length();
        if (tamano == null) {
          setState(() => _errorImagenes = textosActuales.funNoSeLeyoArchivo(archivo.name));
          return;
        }
        tamanos.add((nombreArchivo: archivo.name, tamano: tamano));
      }
      final error = ReglasArchivosNovedad.validarTanda(
        archivos: tamanos,
        cantidadActual: _cantidadArchivos,
        bytesNuevosActuales: _bytesNuevos,
      );
      if (error != null) {
        setState(() => _errorImagenes = error);
        return;
      }

      final seleccionados = <ImagenAnuncioAdjunta>[
        for (final archivo in resultado)
          (nombreArchivo: archivo.name, bytes: await archivo.readAsBytes()),
      ];
      if (!mounted) return;
      setState(() => _imagenes.addAll(seleccionados));
      _formulario.currentState?.validate();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _errorImagenes =
              textosActuales.funErrorSeleccionArchivos(error.message ?? error.code),
        );
      }
    } finally {
      if (mounted) setState(() => _seleccionandoImagenes = false);
    }
  }

  Widget _miniaturaActual(MedioAnuncio medio) => medio.esVideo
      ? const Icon(Icons.play_circle_outline)
      : Image.network(
          medio.url,
          width: AppTheme.ladoMiniaturaNovedad,
          height: AppTheme.ladoMiniaturaNovedad,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.broken_image_outlined),
        );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(_editando ? textosActuales.funEditarNovedad : textosActuales.funCrearNovedad),
    scrollable: true,
    content: SizedBox(
      width: AppTheme.anchoFormulario,
      child: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _titulo,
              decoration: InputDecoration(labelText: textosActuales.funTitulo),
              validator: _requerido,
              maxLength: 200,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            TextFormField(
              controller: _texto,
              decoration: InputDecoration(labelText: textosActuales.funTexto),
              minLines: 3,
              maxLines: 8,
              validator: _validarTexto,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            for (final medio in _mediosActuales)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SizedBox.square(
                  dimension: AppTheme.ladoMiniaturaNovedad,
                  child: _miniaturaActual(medio),
                ),
                title: Text(
                  medio.esVideo ? textosActuales.funVideoPublicado : textosActuales.funImagenPublicada,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // sin ruta (backend anterior a RF-19) no se puede quitar
                trailing: medio.ruta == null
                    ? null
                    : _BotonAccion(
                        tooltip: medio.esVideo
                            ? textosActuales.funQuitarVideo
                            : textosActuales.funQuitarImagen,
                        icono: Icons.delete_outline,
                        color: AppTheme.peligro,
                        ocupado: false,
                        onPressed: () => _quitarMedioActual(medio),
                      ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _seleccionandoImagenes ? null : _seleccionarImagenes,
                icon: _seleccionandoImagenes
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.perm_media_outlined),
                label: Text(textosActuales.funAgregarArchivos),
              ),
            ),
            for (var indice = 0; indice < _imagenes.length; indice++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SizedBox.square(
                  dimension: AppTheme.ladoMiniaturaNovedad,
                  child:
                      ReglasArchivosNovedad.esVideo(
                        _imagenes[indice].nombreArchivo,
                      )
                      ? const Icon(Icons.play_circle_outline)
                      : Image.memory(
                          _imagenes[indice].bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                ),
                title: Text(
                  _imagenes[indice].nombreArchivo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: _BotonAccion(
                  tooltip:
                      ReglasArchivosNovedad.esVideo(
                        _imagenes[indice].nombreArchivo,
                      )
                      ? textosActuales.funQuitarVideo
                      : textosActuales.funQuitarImagen,
                  icono: Icons.delete_outline,
                  color: AppTheme.peligro,
                  ocupado: false,
                  onPressed: () {
                    setState(() => _imagenes.removeAt(indice));
                    _formulario.currentState?.validate();
                  },
                ),
              ),
            if (_errorImagenes != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _errorImagenes!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(ReglasArchivosNovedad.ayuda),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(textosActuales.comunCancelar),
      ),
      FilledButton(
        onPressed: () {
          if (_formulario.currentState!.validate()) {
            Navigator.pop<DatosFormularioNovedad>(context, (
              titulo: _titulo.text.trim(),
              texto: _texto.text.trim().isEmpty ? null : _texto.text.trim(),
              imagenes: List<ImagenAnuncioAdjunta>.unmodifiable(_imagenes),
              rutasAEliminar: List<String>.unmodifiable(_rutasAEliminar),
            ));
          }
        },
        child: Text(_editando ? textosActuales.comunGuardarCambios : textosActuales.funPublicar),
      ),
    ],
  );
}
