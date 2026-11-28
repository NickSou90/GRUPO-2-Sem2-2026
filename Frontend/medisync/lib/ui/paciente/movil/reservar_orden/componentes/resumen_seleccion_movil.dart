import 'package:flutter/material.dart';

import '../../../../estilos/app_theme.dart';
import 'fechas_es.dart';
import '../textos_reserva_orden.dart';

/// Resumen de la elección del paso 4.1 del mockup («Fecha y horario elegidos»,
/// seccionResumen): aparece al elegir un horario, encima del botón Confirmar,
/// con el mismo formato de texto del badge de selección.
class ResumenSeleccionMovil extends StatelessWidget {
  const ResumenSeleccionMovil({
    super.key,
    required this.fecha,
  });

  /// Franja elegida (fecha + hora completa).
  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          TextosReservaOrden.etiquetaResumen,
          style: AppTheme.etiquetaCampo,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd,
            vertical: AppTheme.espacioMd,
          ),
          decoration: BoxDecoration(
            color: AppTheme.paleta(context).fondoCaja,
            borderRadius: BorderRadius.circular(AppTheme.radio),
            border: Border.all(color: AppTheme.paleta(context).borde),
          ),
          child: Row(
            children: [
               Icon(
                Icons.event_available,
                color: AppTheme.paleta(context).primario,
                size: 22,
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Expanded(
                child: Text(
                  diaYHora(fecha),
                  style: AppTheme.textoValorInformacion,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
