import 'package:flutter/material.dart';

import '../../componentes/tarjeta_informacion.dart';
import '../../../../estilos/app_theme.dart';

/// Bloque de datos de la confirmación móvil (`.info-section` del mockup
/// `Confirmacion_Reserva`): título con ícono y el par etiqueta/valor REUSADO
/// de `TarjetaInformacion`/`ItemInformacion` (plan 0) apilado en una ÚNICA
/// lista vertical (un par por fila) y la celda opcional del estado con
/// badge verde.
///
/// Si [badgeEtiqueta]/[badgeTexto] vienen, se agregan al final de la lista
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

  /// Pares etiqueta/valor de la lista (modelo de `TarjetaInformacion`).
  final List<ItemInformacion> items;

  /// Etiqueta de la celda de estado (p. ej. «Estado»).
  final String? badgeEtiqueta;

  /// Texto del badge del estado (p. ej. «Confirmada»).
  final String? badgeTexto;

  @override
  Widget build(BuildContext context) {
    final celdaBadge = badgeEtiqueta == null || badgeTexto == null
        ? null
        : ItemInformacion(badgeEtiqueta!, badgeTexto!);
    final celdas = [...items, ?celdaBadge];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icono, size: 20, color: AppTheme.paleta(context).primario),
              const SizedBox(width: AppTheme.espacioSm),
              Expanded(child: Text(titulo, style: AppTheme.tituloSeccion)),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
          _CeldasVertical(celdas: celdas, celdaBadge: celdaBadge),
        ],
      ),
    );
  }
}

/// Lista vertical de pares etiqueta/valor (un par por fila, como los
/// `info-label`/`info-value` apilados de `TarjetaInformacion`).
class _CeldasVertical extends StatelessWidget {
  const _CeldasVertical({required this.celdas, required this.celdaBadge});

  final List<ItemInformacion> celdas;

  /// La celda del badge de estado (comparada por identidad) o null.
  final ItemInformacion? celdaBadge;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (indice, celda) in celdas.indexed) ...[
          if (indice > 0) const SizedBox(height: AppTheme.espacioMd - 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(celda.etiqueta, style: AppTheme.textoEtiquetaInformacion),
              const SizedBox(height: 2),
              if (identical(celda, celdaBadge))
                _EstadoReservaBadge(texto: celda.valor)
              else
                Text(celda.valor, style: AppTheme.textoValorInformacion),
            ],
          ),
        ],
      ],
    );
  }
}

/// Badge verde del estado del mockup («Confirmada», badge bg-success).
class _EstadoReservaBadge extends StatelessWidget {
  const _EstadoReservaBadge({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm + 4,
        vertical: AppTheme.espacioXs,
      ),
      decoration: BoxDecoration(
        color: esquema.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
        border: Border.all(color: esquema.tertiary),
      ),
      child: Text(
        texto,
        style: AppTheme.textoInsigniaConsulta.copyWith(
          color: esquema.onTertiaryContainer,
        ),
      ),
    );
  }
}
