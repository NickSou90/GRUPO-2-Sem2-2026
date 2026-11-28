import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';
import 'tile_icono.dart';

/// Acceso táctil del shell móvil (`.msmov-action`, F2): tarjeta clicable con
/// tile de ícono, título y descripción. Variante "principal" (`.msmov-action-
/// principal`): altura 72px, borde y tile azul primario sobre `primarioSuave`
/// con título 1.05rem.
///
/// Todos los accesos cumplen el target táctil mínimo de `AppTheme.altoTapMinimo`.
class TarjetaAccionMovil extends StatelessWidget {
  const TarjetaAccionMovil({
    super.key,
    required this.titulo,
    required this.icono,
    this.descripcion,
    this.principal = false,
    this.onTap,
  });

  /// Atajo destacado (variante "principal" del mockup).
  const TarjetaAccionMovil.principal({
    super.key,
    required this.titulo,
    required this.icono,
    this.descripcion,
    this.onTap,
  }) : principal = true;

  final String titulo;
  final IconData icono;
  final String? descripcion;

  /// true activa la variante principal (72px, borde primario).
  final bool principal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Material(
      color: principal ? paleta.primarioSuave : paleta.superficie,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: principal ? paleta.primario : paleta.borde),
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radio),
        ),
        child: Container(
          constraints: BoxConstraints(
            minHeight: principal
                ? AppTheme.altoAccionPrincipal
                : AppTheme.altoTapMinimo,
          ),
          padding: principal
              ? const EdgeInsets.all(AppTheme.espacioMd)
              : const EdgeInsets.symmetric(
                  horizontal: AppTheme.paddingAccesoHorizontal,
                  vertical: AppTheme.paddingAccesoVertical,
                ),
          child: Row(
            children: [
              TileIcono(icono: icono, compacto: !principal),
              const SizedBox(width: AppTheme.espacioAcceso),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: principal
                          ? AppTheme.textoAccionPrincipalMovil.copyWith(
                              color: paleta.texto,
                            )
                          : AppTheme.textoAccionMovil.copyWith(
                              color: paleta.texto,
                            ),
                    ),
                    if (descripcion != null)
                      Text(
                        descripcion!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.textoDescripcionAccionMovil.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
