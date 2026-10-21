import 'package:flutter/material.dart';

import '../../../domain/models/anuncio.dart';
import '../../componentes/pagina_contenido.dart';
import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../estilos/app_theme.dart';

class NovedadesFuncionarioView extends StatelessWidget {
  const NovedadesFuncionarioView({super.key, required this.modelo});

  final NovedadesViewModel modelo;

  Future<void> _abrirFormulario(
    BuildContext context, [
    Anuncio? novedad,
  ]) async {
    final resultado = await showDialog<(String, String)>(
      context: context,
      builder: (context) => _FormularioNovedad(novedad: novedad),
    );
    if (resultado == null) return;
    if (novedad == null) {
      modelo.crear(resultado.$1, resultado.$2);
    } else {
      modelo.editar(novedad, resultado.$1, resultado.$2);
    }
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: 'Gestión de novedades institucionales',
    descripcion: 'Los cambios se comparten durante esta ejecución y se pierden al recargar la aplicación.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _abrirFormulario(context),
            icon: const Icon(Icons.add),
            label: const Text('Crear novedad'),
          ),
        ),
        const SizedBox(height: AppTheme.espacioMd),
        ListaNovedades(
          modelo: modelo,
          acciones: (novedad) => Wrap(
            spacing: AppTheme.espacioSm,
            children: [
              TextButton(
                onPressed: () => _abrirFormulario(context, novedad),
                child: const Text('Editar'),
              ),
              TextButton(
                onPressed: () => modelo.eliminar(novedad),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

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

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  String? _requerido(String? valor) =>
      valor == null || valor.trim().isEmpty ? 'Completá este campo.' : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.novedad == null ? 'Crear novedad' : 'Editar novedad'),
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
            ),
            const SizedBox(height: AppTheme.espacioMd),
            TextFormField(
              controller: _texto,
              decoration: const InputDecoration(labelText: 'Texto'),
              minLines: 3,
              maxLines: 8,
              validator: _requerido,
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
            Navigator.pop(context, (_titulo.text.trim(), _texto.text.trim()));
          }
        },
        child: const Text('Guardar en memoria'),
      ),
    ],
  );
}
