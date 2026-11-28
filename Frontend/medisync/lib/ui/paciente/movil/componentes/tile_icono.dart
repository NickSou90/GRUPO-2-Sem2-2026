import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';

/// Tile de ícono del shell móvil (`.shortcut-icon`): cuadrado redondeado con
/// fondo `AppTheme.fondoIcono` e ícono de Material en `primario`.
///
/// - Grande (52×52): atajo principal y tiles destacados.
/// - Compacto (44×44): accesos del grid de 2 columnas.
class TileIcono extends StatelessWidget {
  const TileIcono({super.key, required this.icono, this.compacto = false});

  final IconData icono;

  /// true usa el tile chico del grid de accesos (44×44).
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final tamano = compacto
        ? AppTheme.tamanoTileIconoChico
        : AppTheme.tamanoTileIcono;
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? paleta.primarioSuave
            : AppTheme.fondoIcono,
        borderRadius: BorderRadius.circular(AppTheme.radioIcono),
      ),
      alignment: Alignment.center,
      child: Icon(
        icono,
        size: compacto
            ? AppTheme.iconoTamanoTileChico
            : AppTheme.iconoTamanoTile,
        color: paleta.primario,
      ),
    );
  }
}
