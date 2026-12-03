import 'package:flutter/material.dart';

import '../estilos/app_theme.dart';
import '../../l10n/idioma_app.dart';

/// Botón principal en forma de píldora con fondo en fundido de colores
/// ([degradado]). Mientras [cargando], muestra un indicador y no se puede
/// pulsar.
class BotonDegradado extends StatelessWidget {
  const BotonDegradado({
    super.key,
    required this.texto,
    required this.onPressed,
    this.degradado = AppTheme.degradadoBotonPublico,
    this.cargando = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final Gradient degradado;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null && !cargando;
    return Opacity(
      opacity: onPressed == null ? 0.6 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: degradado,
          borderRadius: BorderRadius.circular(AppTheme.radioPildora),
        ),
        child: FilledButton(
          onPressed: habilitado ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.transparente,
            disabledBackgroundColor: AppTheme.transparente,
            foregroundColor: AppTheme.paleta(context).superficie,
            disabledForegroundColor: AppTheme.paleta(context).superficie,
            shadowColor: AppTheme.transparente,
            shape: const StadiumBorder(),
          ),
          child: cargando
              ?  SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.paleta(context).superficie,
                    semanticsLabel: context.textos.comunCargando,
                  ),
                )
              : Text(texto, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
