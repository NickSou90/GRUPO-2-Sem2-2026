import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/anuncio_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/sesion.dart';
import '../../componentes/pagina_contenido.dart';
import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../estilos/app_theme.dart';

class NovedadesFuncionarioView extends StatelessWidget {
  const NovedadesFuncionarioView({
    super.key,
    required this.modelo,
    this.sesion,
  });

  final NovedadesViewModel modelo;
  final SesionActual? sesion;

  Future<void> _abrirFormulario(BuildContext context) async {
    final resultado =
        await showDialog<
          ({String titulo, String? texto, List<ImagenAnuncioAdjunta> imagenes})
        >(context: context, builder: (context) => const _FormularioNovedad());
    if (resultado == null) return;

    try {
      await modelo.publicar(
        titulo: resultado.titulo,
        texto: resultado.texto,
        imagenes: resultado.imagenes,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('La novedad se publicó correctamente.')),
        );
      }
    } on ApiError catch (error) {
      if (context.mounted) _mostrarError(context, error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (context.mounted) _mostrarError(context, error.message);
    }
  }

  void _mostrarError(BuildContext context, String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: 'Gestión de novedades institucionales',
    descripcion:
        'Publicá anuncios de texto e imágenes en la cartelera institucional.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sesion != null)
          ListenableBuilder(
            listenable: sesion!,
            builder: (context, _) {
              if (sesion!.sesion?.perfil != Perfil.FUNCIONARIO) {
                return const SizedBox.shrink();
              }
              return ListenableBuilder(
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
                    label: Text(
                      modelo.publicando ? 'Publicando…' : 'Crear novedad',
                    ),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: AppTheme.espacioMd),
        ListaNovedades(modelo: modelo),
      ],
    ),
  );
}

class _FormularioNovedad extends StatefulWidget {
  const _FormularioNovedad();

  @override
  State<_FormularioNovedad> createState() => _FormularioNovedadState();
}

class _FormularioNovedadState extends State<_FormularioNovedad> {
  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _texto = TextEditingController();
  final _imagenes = <ImagenAnuncioAdjunta>[];
  bool _seleccionandoImagenes = false;
  String? _errorImagenes;

  static const _cantidadMaximaImagenes = 5;
  static const _tamanoMaximoImagen = 5 * 1024 * 1024;
  static const _extensionesPermitidas = {'jpg', 'jpeg', 'png', 'webp'};

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  String? _requerido(String? valor) =>
      valor == null || valor.trim().isEmpty ? 'Completá este campo.' : null;

  String? _validarTexto(String? valor) {
    if ((valor == null || valor.trim().isEmpty) && _imagenes.isEmpty) {
      return 'Escribí un texto o adjuntá al menos una imagen.';
    }
    return null;
  }

  Future<void> _seleccionarImagenes() async {
    setState(() {
      _seleccionandoImagenes = true;
      _errorImagenes = null;
    });
    try {
      final resultado = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _extensionesPermitidas.toList(),
      );
      if (!mounted || resultado.isEmpty) return;
      if (_imagenes.length + resultado.length > _cantidadMaximaImagenes) {
        setState(
          () => _errorImagenes =
              'Podés adjuntar hasta $_cantidadMaximaImagenes imágenes.',
        );
        return;
      }

      final seleccionadas = <ImagenAnuncioAdjunta>[];
      for (final archivo in resultado) {
        final extension = archivo.extension?.toLowerCase();
        if (extension == null || !_extensionesPermitidas.contains(extension)) {
          setState(
            () => _errorImagenes = 'Seleccioná imágenes JPG, PNG o WEBP.',
          );
          return;
        }
        final tamano = await archivo.length();
        if (tamano == null) {
          setState(
            () => _errorImagenes = 'No se pudo leer una de las imágenes.',
          );
          return;
        }
        if (tamano > _tamanoMaximoImagen) {
          setState(
            () => _errorImagenes = 'Cada imagen puede pesar hasta 5 MB.',
          );
          return;
        }
        final bytes = await archivo.readAsBytes();
        seleccionadas.add((nombreArchivo: archivo.name, bytes: bytes));
      }
      setState(() => _imagenes.addAll(seleccionadas));
      _formulario.currentState?.validate();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _errorImagenes =
              'No se pudieron seleccionar las imágenes: ${error.message}',
        );
      }
    } finally {
      if (mounted) setState(() => _seleccionandoImagenes = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Crear novedad'),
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
              decoration: const InputDecoration(labelText: 'Título'),
              validator: _requerido,
              maxLength: 200,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            TextFormField(
              controller: _texto,
              decoration: const InputDecoration(labelText: 'Texto'),
              minLines: 3,
              maxLines: 8,
              validator: _validarTexto,
            ),
            const SizedBox(height: AppTheme.espacioMd),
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
                    : const Icon(Icons.image_outlined),
                label: const Text('Agregar imágenes'),
              ),
            ),
            if (_imagenes.isNotEmpty)
              for (var indice = 0; indice < _imagenes.length; indice++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Image.memory(
                    _imagenes[indice].bytes,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image_outlined),
                  ),
                  title: Text(
                    _imagenes[indice].nombreArchivo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: 'Quitar imagen',
                    onPressed: () {
                      setState(() => _imagenes.removeAt(indice));
                      _formulario.currentState?.validate();
                    },
                    icon: const Icon(Icons.close),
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
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Hasta 5 imágenes JPG, PNG o WEBP (máximo 5 MB cada una).',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (_formulario.currentState!.validate()) {
            Navigator.pop(context, (
              titulo: _titulo.text.trim(),
              texto: _texto.text.trim().isEmpty ? null : _texto.text.trim(),
              imagenes: List<ImagenAnuncioAdjunta>.unmodifiable(_imagenes),
            ));
          }
        },
        child: const Text('Publicar'),
      ),
    ],
  );
}
