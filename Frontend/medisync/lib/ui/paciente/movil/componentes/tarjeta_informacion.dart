import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';

/// Ítem etiqueta/valor de [TarjetaInformacion] (`info-label`/`info-value`).
class ItemInformacion {
  const ItemInformacion(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;
}

/// Bloque de datos (`.info-section` del mockup): caja con fondo `fondo`,
/// borde `borde` y una lista de pares etiqueta/valor, para datos tipo
/// consultorio, orden y número.
class TarjetaInformacion extends StatelessWidget {
  const TarjetaInformacion({super.key, required this.items});

  final List<ItemInformacion> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioLg - 4, // 1.25rem del mockup
        vertical: AppTheme.espacioMd,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondo,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (indice, item) in items.indexed) ...[
            if (indice > 0) const SizedBox(height: AppTheme.espacioSm),
            Text(
              item.etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.textoEtiquetaInformacion,
            ),
            Text(
              item.valor,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.textoValorInformacion,
            ),
          ],
        ],
      ),
    );
  }
}
