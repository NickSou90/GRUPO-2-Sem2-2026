import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';
import '../../l10n/idioma_app.dart';

/// Campo de contraseña con etiqueta obligatoria (asterisco), texto de ayuda
/// opcional y botón para mostrar u ocultar el texto. Lo comparten el cambio
/// de contraseña (RF-03) y el restablecimiento (RF-04).
class CampoClave extends StatefulWidget {
  const CampoClave({
    super.key,
    required this.etiqueta,
    required this.placeholder,
    required this.controller,
    this.habilitado = true,
    this.onChanged,
    this.ayuda,
    this.autofillHints,
    this.onSubmitted,
  });

  final String etiqueta;
  final String placeholder;
  final String? ayuda;
  final TextEditingController controller;
  final bool habilitado;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;

  /// Con valor, el campo es el último del formulario (acción «done»).
  final ValueChanged<String>? onSubmitted;

  @override
  State<CampoClave> createState() => _CampoClaveState();
}

class _CampoClaveState extends State<CampoClave> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: widget.etiqueta,
            style: AppTheme.etiquetaCampo,
            children: const [
              TextSpan(text: ' *', style: AppTheme.indicadorObligatorio),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.espacioXs),
        TextField(
          controller: widget.controller,
          enabled: widget.habilitado,
          obscureText: _oculta,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: widget.autofillHints,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          textInputAction: widget.onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          decoration: InputDecoration(
            hintText: widget.placeholder,
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              tooltip: _oculta
                  ? context.textos.comunMostrarContrasena
                  : context.textos.comunOcultarContrasena,
              icon: Icon(
                _oculta
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _oculta = !_oculta),
            ),
          ),
        ),
        if (widget.ayuda != null) ...[
          const SizedBox(height: AppTheme.espacioXs),
          Text(widget.ayuda!, style: AppTheme.textoAyudaCampo),
        ],
      ],
    );
  }
}

/// Botón secundario «Cancelar/Volver» del mock-up (borde gris, texto oscuro).
class BotonSecundario extends StatelessWidget {
  const BotonSecundario({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final estilo = OutlinedButton.styleFrom(
      foregroundColor: AppTheme.colorConPaleta(
        context,
        AppTheme.textoBotonSecundario,
      ),
      side: const BorderSide(color: AppTheme.bordeBotonSecundario),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      ),
    );
    final etiqueta = Text(texto, overflow: TextOverflow.ellipsis);
    if (icono == null) {
      return OutlinedButton(
        onPressed: onPressed,
        style: estilo,
        child: etiqueta,
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: estilo,
      icon: Icon(icono),
      label: etiqueta,
    );
  }
}

/// Fila de acciones de formulario: en pantallas angostas (< 420px) se apila
/// en columna con la acción principal arriba.
class AccionesFormulario extends StatelessWidget {
  const AccionesFormulario({
    super.key,
    required this.secundaria,
    required this.principal,
  });

  final Widget secundaria;
  final Widget principal;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              principal,
              const SizedBox(height: AppTheme.espacioSm),
              secundaria,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: secundaria),
            const SizedBox(width: AppTheme.espacioMd),
            Expanded(child: principal),
          ],
        );
      },
    );
  }
}
