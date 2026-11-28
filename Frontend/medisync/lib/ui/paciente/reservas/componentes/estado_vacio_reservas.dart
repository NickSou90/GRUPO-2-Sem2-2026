import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';

/// Estado vacío del historial de reservas web (RF-10, plan M2 — mockup de
/// Historia Clínica `#sinConsultas`): caja con borde (surface-card del
/// mockup sobre la tarjeta blanca), ícono grande en primario, título
/// seminegrita y hint acorde. SOLO estilos de `AppTheme` (regla 2).
class EstadoVacioReservas extends StatelessWidget {
  const EstadoVacioReservas({
    super.key,
    required this.titulo,
    required this.hint,
  });

  /// «Todavía no tiene reservas próximas.» / «No hay reservas pasadas
  /// todavía.» / «No hay reservas en el rango seleccionado.» — los textos
  /// los arma ReservasView según pestaña/filtros.
  final String titulo;

  /// Hint acorde del mockup (`.hint-text`).
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioLg),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.event_note_outlined,
            size: AppTheme.tamanoIconoEstadoVacio,
            color: AppTheme.paleta(context).primario,
          ),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoEstadoVacioFuerte,
            ),
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: AppTheme.estiloConPaleta(context, AppTheme.textoHintMovil),
          ),
        ],
      ),
    );
  }
}
