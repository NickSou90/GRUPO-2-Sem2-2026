import 'package:flutter/material.dart';

import '../../componentes/tarjeta_informacion.dart';
import '../../../../estilos/app_theme.dart';

/// Bloque de datos de la confirmación móvil (`.info-section` +
/// `.datos-grilla` del mockup `Confirmacion_Reserva`): título con ícono, el
/// par etiqueta/valor REUSADO de `TarjetaInformacion`/`ItemInformacion`
/// (plan 0) en una grilla de dos columnas (una sola en el ancho angosto de
/// 320px, sin overflow) y la celda opcional del estado con badge verde.
///
/// Si [badgeEtiqueta]/[badgeTexto] vienen, se agregan al final de la grilla
/// (mockup: «Estado → Confirmada» con el badge bg-success).
class TarjetaDatosMovil extends StatelessWidget {
  const TarjetaDatosMovil({
    super.key,
    required this.icono,
    required this.titulo,
    required this.items,
    this.badgeEtiqueta,
    this.badgeTexto,
  });

  /// Ícono junto al título (persona / calendario del mockup).
  final IconData icono;

  final String titulo;

  /// Pares etiqueta/valor de la grilla (modelo de `TarjetaInformacion`).
  final List<ItemInformacion> items;

  /// Etiqueta de la celda de estado (p. ej. «Estado»).
  final String? badgeEtiqueta;

  /// Texto del badge del estado (p. ej. «Confirmada»).
  final String? badgeTexto;

  @override
  Widget build(BuildContext context) {
    final celdaBadge =
        badgeEtiqueta == null || badgeTexto == null
            ? null
            : ItemInformacion(badgeEtiqueta!, badgeTexto!);
    final celdas = [...items, ?celdaBadge];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icono, size: 20, color: AppTheme.primario),
              const SizedBox(width: AppTheme.espacioSm),
              Expanded(child: Text(titulo, style: AppTheme.tituloSeccion)),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
          LayoutBuilder(
            builder: (context, constraints) => _CeldasGrilla(
              celdas: celdas,
              celdaBadge: celdaBadge,
              dosColumnas: constraints.maxWidth >= 360,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grilla del mockup (2 columnas ≥360px, 1 columna en angostos) con filas
/// `datos-grilla` de dos pares y los valores con quiebre de línea.
class _CeldasGrilla extends StatelessWidget {
  const _CeldasGrilla({
    required this.celdas,
    required this.celdaBadge,
    required this.dosColumnas,
  });

  final List<ItemInformacion> celdas;

  /// La celda del badge de estado (comparada por identidad) o null.
  final ItemInformacion? celdaBadge;
  final bool dosColumnas;

  @override
  Widget build(BuildContext context) {
    final filas =
        dosColumnas
            ? [
              for (var i = 0; i < celdas.length; i += 2)
                [
                  celdas[i],
                  if (i + 1 < celdas.length) celdas[i + 1],
                ],
            ]
            : [celdas];
    // Comparación por IDENTIDAD con the badge (la celda del estado es
    // creada acá en el build y pasada como objeto, sin contadores frágiles).
    Widget filaDe(List<ItemInformacion> fila) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (posicion, celda) in fila.indexed) ...[
              if (posicion > 0) const SizedBox(width: AppTheme.espacioMd),
              Expanded(
                child: _celda(
                  celda: celda,
                  esBadge: identical(celda, celdaBadge),
                ),
              ),
            ],
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (indice, fila) in filas.indexed) ...[
          if (indice > 0) const SizedBox(height: AppTheme.espacioMd - 4),
          filaDe(fila),
        ],
      ],
    );
  }

  Widget _celda({required ItemInformacion celda, required bool esBadge}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(celda.etiqueta, style: AppTheme.textoEtiquetaInformacion),
          const SizedBox(height: 2),
          if (esBadge)
            _EstadoReservaBadge(texto: celda.valor)
          else
            Text(celda.valor, style: AppTheme.textoValorInformacion),
        ],
      );
}

/// Badge verde del estado del mockup («Confirmada», badge bg-success).
class _EstadoReservaBadge extends StatelessWidget {
  const _EstadoReservaBadge({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm + 4,
        vertical: AppTheme.espacioXs,
      ),
      decoration: BoxDecoration(
        color: AppTheme.exitoSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
        border: Border.all(color: AppTheme.exito),
      ),
      child: Text(texto, style: AppTheme.textoInsigniaConsulta),
    );
  }
}
