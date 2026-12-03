import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import 'dialogo_cancelar_reserva.dart';
import '../../../l10n/idioma_app.dart';

/// Botón «Cancelar» de una reserva (RF-09). Si la evaluación lo permite,
/// es un botón ACTIVO (secundario-peligro: borde y texto `peligro`) y
/// delega en [onCancelar]. Si NO lo permite, se ve GRIS (estilo
/// deshabilitado) pero NO deja de responder: al presionarlo abre el
/// diálogo de motivo `DialogoMotivoNoCancelable.mostrar` con [motivo].
/// (Un botón Flutter deshabilitado se traga el tap: por eso el gris es
/// presentacional, el widget SIEMPRE responde).
class BotonCancelarReserva extends StatelessWidget {
  const BotonCancelarReserva({
    super.key,
    required this.permitida,
    required this.motivo,
    this.onCancelar,
  });

  final bool permitida;
  final String motivo;
  final VoidCallback? onCancelar;

  /// Copy congelada del botón por fila (§5.7).
  static String get _etiqueta => textosActuales.comunCancelar;

  @override
  Widget build(BuildContext context) {
    // Secundario-peligro cuando la evaluación PERMITE (borde y texto
    // `peligro`); look deshabilitado (gris textoDeshabilitado /
    // bordeDeshabilitado de `AppTheme`) cuando NO — en ambos casos el
    // botón RESPONDE (activo → [onCancelar]; gris → diálogo de motivo).
    return OutlinedButton(
      onPressed: () {
        if (permitida) {
          onCancelar?.call();
          return;
        }
        DialogoMotivoNoCancelable.mostrar(context, motivo: motivo);
      },
      style: OutlinedButton.styleFrom(
        foregroundColor:
            permitida ? AppTheme.peligro : AppTheme.textoDeshabilitado,
        side: BorderSide(
          color: permitida ? AppTheme.peligro : AppTheme.bordeDeshabilitado,
        ),
      ),
      child: Text(_etiqueta),
    );
  }
}
