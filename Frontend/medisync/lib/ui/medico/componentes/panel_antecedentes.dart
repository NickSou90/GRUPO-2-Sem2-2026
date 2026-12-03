import 'package:flutter/material.dart';

import '../../../domain/models/antecedentes_paciente.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

/// Enfermedades y alergias del paciente, una tarjeta por lista. Va a la
/// izquierda de la historia clínica (solo lectura) y del formulario de la
/// consulta, donde el médico puede agregar y quitar (con confirmación). Esos
/// cambios no se guardan acá: quedan en [cambios] y se aplican al confirmar
/// la consulta.
class PanelAntecedentes extends StatelessWidget {
  const PanelAntecedentes({
    super.key,
    required this.guardados,
    this.cargando = false,
    this.error,
    this.onReintentar,
    this.cambios,
    this.habilitado = true,
    this.onCambiar,
  });

  /// Lo que está guardado; null mientras carga o si falló.
  final AntecedentesPaciente? guardados;
  final bool cargando;
  final String? error;
  final VoidCallback? onReintentar;

  /// Cambios pendientes de cada lista; null → solo lectura.
  final CambiosAntecedentes Function(TipoAntecedente tipo)? cambios;

  /// Con [cambios]: false bloquea la edición (p. ej. mientras se guarda).
  final bool habilitado;

  /// Se llama después de cada cambio en [cambios].
  final VoidCallback? onCambiar;

  static String get textoCambiosPendientes => textosActuales.medCambiosAlConfirmar;

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Tarjeta(
        padding: EdgeInsets.all(AppTheme.espacioMd),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final guardados = this.guardados;
    if (guardados == null) {
      return Tarjeta(
        padding: const EdgeInsets.all(AppTheme.espacioMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error ?? textosActuales.medErrorAntecedentes,
              style: AppTheme.textoErrorCampo,
            ),
            if (onReintentar != null)
              TextButton.icon(
                key: const Key('antecedentes-reintentar'),
                onPressed: onReintentar,
                icon: const Icon(Icons.refresh),
                label: Text(textosActuales.comunReintentar),
              ),
          ],
        ),
      );
    }
    final cambios = this.cambios;
    final hayCambios =
        cambios != null &&
        TipoAntecedente.values.any((tipo) => !cambios(tipo).vacio);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        for (final tipo in TipoAntecedente.values)
          _SeccionAntecedentes(
            key: ValueKey('antecedentes-${tipo.singular}'),
            tipo: tipo,
            guardados: guardados.de(tipo),
            cambios: cambios?.call(tipo),
            editable: cambios != null && habilitado,
            onCambiar: onCambiar,
          ),
        if (hayCambios)
          Text(textoCambiosPendientes, style: AppTheme.textoAyudaCampo),
      ],
    );
  }
}

class _SeccionAntecedentes extends StatefulWidget {
  const _SeccionAntecedentes({
    super.key,
    required this.tipo,
    required this.guardados,
    required this.cambios,
    required this.editable,
    required this.onCambiar,
  });

  final TipoAntecedente tipo;
  final List<String> guardados;
  final CambiosAntecedentes? cambios;
  final bool editable;
  final VoidCallback? onCambiar;

  @override
  State<_SeccionAntecedentes> createState() => _SeccionAntecedentesState();
}

/// Estado de una fila de la lista.
enum _Estado { guardado, agregado, quitado }

class _SeccionAntecedentesState extends State<_SeccionAntecedentes> {
  static const _largoMaximo = 200;

  final _campo = TextEditingController();
  String? _errorCampo;

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  String get _singular => widget.tipo.singular;

  List<(String, _Estado)> get _filas {
    final cambios = widget.cambios;
    return [
      for (final nombre in widget.guardados)
        (
          nombre,
          cambios != null && cambios.estaQuitado(nombre)
              ? _Estado.quitado
              : _Estado.guardado,
        ),
      if (cambios != null)
        for (final nombre in cambios.agregar) (nombre, _Estado.agregado),
    ]..sort((a, b) => a.$1.toLowerCase().compareTo(b.$1.toLowerCase()));
  }

  Future<bool> _confirmar(String titulo, String accion) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(PanelAntecedentes.textoCambiosPendientes),
        actions: [
          TextButton(
            key: const Key('antecedente-cancelar'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(textosActuales.comunCancelar),
          ),
          FilledButton(
            key: const Key('antecedente-confirmar'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(accion),
          ),
        ],
      ),
    );
    return confirmado == true && mounted;
  }

  Future<void> _agregar() async {
    final cambios = widget.cambios;
    if (cambios == null || !widget.editable) return;
    final nombre = _campo.text.trim();
    if (nombre.isEmpty) {
      setState(() => _errorCampo = textosActuales.medEscribeAAgregar(_singular));
      return;
    }
    if (nombre.length > _largoMaximo) {
      setState(
        () => _errorCampo = textosActuales.medMaximoCaracteres(_largoMaximo),
      );
      return;
    }
    final clave = CambiosAntecedentes.clave(nombre);
    final guardado = widget.guardados
        .where((otro) => CambiosAntecedentes.clave(otro) == clave)
        .firstOrNull;
    if (cambios.estaAgregado(nombre) ||
        (guardado != null && !cambios.estaQuitado(guardado))) {
      setState(() => _errorCampo = textosActuales.medYaEnLista);
      return;
    }
    setState(() => _errorCampo = null);
    if (!await _confirmar(
      textosActuales.medAgregarALas(nombre, widget.tipo.titulo.toLowerCase()),
      textosActuales.comunAgregar,
    )) {
      return;
    }
    setState(() {
      if (guardado != null) {
        // Estaba por quitarse: agregarla de nuevo deshace la baja.
        cambios.quitar.removeWhere(
          (otro) => CambiosAntecedentes.clave(otro) == clave,
        );
      } else {
        cambios.agregar.add(nombre);
      }
      _campo.clear();
    });
    widget.onCambiar?.call();
  }

  Future<void> _quitar(String nombre, _Estado estado) async {
    final cambios = widget.cambios;
    if (cambios == null || !widget.editable) return;
    if (!await _confirmar(
      textosActuales.medQuitarDeLas(nombre, widget.tipo.titulo.toLowerCase()),
      textosActuales.comunQuitar,
    )) {
      return;
    }
    setState(() {
      if (estado == _Estado.agregado) {
        cambios.agregar.remove(nombre);
      } else {
        cambios.quitar.add(nombre);
      }
    });
    widget.onCambiar?.call();
  }

  void _deshacer(String nombre) {
    final cambios = widget.cambios;
    if (cambios == null || !widget.editable) return;
    setState(() => cambios.quitar.remove(nombre));
    widget.onCambiar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final filas = _filas;
    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.espacioSm,
        children: [
          Row(
            spacing: AppTheme.espacioSm,
            children: [
              Icon(
                widget.tipo == TipoAntecedente.enfermedad
                    ? Icons.medical_information_outlined
                    : Icons.warning_amber_rounded,
                color: AppTheme.paleta(context).primario,
              ),
              Expanded(
                child: Text(widget.tipo.titulo, style: AppTheme.tituloSeccion),
              ),
            ],
          ),
          if (filas.isEmpty)
            Text(widget.tipo.textoVacio, style: AppTheme.textoAyudaCampo)
          else
            for (final (nombre, estado) in filas) _fila(nombre, estado),
          if (widget.editable) _campoAgregar(),
        ],
      ),
    );
  }

  Widget _fila(String nombre, _Estado estado) {
    final aviso = switch (estado) {
      _Estado.guardado => null,
      _Estado.agregado => textosActuales.medSeAgregaAlConfirmar,
      _Estado.quitado => textosActuales.medSeQuitaAlConfirmar,
    };
    return Row(
      key: ValueKey('antecedente-$_singular-$nombre'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombre,
                style: switch (estado) {
                  _Estado.guardado => AppTheme.etiquetaCampo,
                  _Estado.agregado => AppTheme.textoAntecedentePendiente,
                  _Estado.quitado => AppTheme.textoAntecedenteQuitado,
                },
              ),
              if (aviso != null) Text(aviso, style: AppTheme.textoAyudaCampo),
            ],
          ),
        ),
        if (widget.editable)
          estado == _Estado.quitado
              ? IconButton(
                  tooltip: textosActuales.comunDeshacer,
                  onPressed: () => _deshacer(nombre),
                  icon: const Icon(Icons.undo),
                )
              : IconButton(
                  tooltip: textosActuales.comunQuitar,
                  onPressed: () => _quitar(nombre, estado),
                  icon: Icon(
                    Icons.close,
                    color: AppTheme.colorConPaleta(context, AppTheme.peligro),
                  ),
                ),
      ],
    );
  }

  Widget _campoAgregar() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppTheme.espacioXs,
    children: [
      Expanded(
        child: TextField(
          key: ValueKey('antecedente-campo-$_singular'),
          controller: _campo,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            isDense: true,
            hintText: textosActuales.medAgregarSingular(_singular),
            errorText: _errorCampo,
            errorMaxLines: 2,
          ),
          onChanged: (_) {
            if (_errorCampo != null) setState(() => _errorCampo = null);
          },
          onSubmitted: (_) => _agregar(),
        ),
      ),
      IconButton.filledTonal(
        key: ValueKey('antecedente-agregar-$_singular'),
        tooltip: textosActuales.medAgregarSingular(_singular),
        onPressed: _agregar,
        icon: const Icon(Icons.add),
      ),
    ],
  );
}
