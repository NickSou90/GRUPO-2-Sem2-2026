import 'package:flutter/material.dart';
import '../../l10n/idioma_app.dart';

class BotonPrincipal extends StatelessWidget {
  const BotonPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cargando = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final contenido = Text(texto, textAlign: TextAlign.center);
    final Widget? indicador;
    if (cargando) {
      indicador = SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Theme.of(context).colorScheme.primary,
          semanticsLabel: context.textos.comunCargando,
        ),
      );
    } else {
      indicador = icono == null ? null : Icon(icono);
    }

    if (indicador != null) {
      return FilledButton.icon(
        onPressed: cargando ? null : onPressed,
        icon: indicador,
        label: contenido,
      );
    }
    return FilledButton(onPressed: onPressed, child: contenido);
  }
}
