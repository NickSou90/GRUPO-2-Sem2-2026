import 'package:flutter/material.dart';

import '../../../../../domain/models/consulta_clinica.dart';
import '../../../../../ui/estilos/app_theme.dart';
import '../../../../../l10n/idioma_app.dart';

/// Ítem del bloque de detalles clínicos (`.consulta-detalle-item` del
/// mockup): caja `fondo` con borde, etiqueta primaria en mayúsculas con su
/// ícono y el texto del campo (el `Text` respeta los saltos de línea, la
/// equivalencia de `white-space: pre-line` del mockup).
class ItemDetalleClinico extends StatelessWidget {
  const ItemDetalleClinico({
    super.key,
    required this.etiqueta,
    required this.texto,
    required this.icono,
  });

  final String etiqueta;
  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icono,
                size: AppTheme.iconoTamanoDetalleClinico,
                color: AppTheme.paleta(context).primario,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  etiqueta.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.estiloConPaleta(
                    context,
                    AppTheme.textoDetalleClinicoEtiqueta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            texto,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoDetalleClinicoValor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Los 4 ítems condicionales del mockup ("hasta 4"): se muestran solo los
/// campos clínicos que traen contenido.
class DetalleClinico {
  const DetalleClinico(this.etiqueta, this.icono, this.texto);

  final String etiqueta;
  final IconData icono;
  final String? texto;
}

/// Arma los ítems de la consulta con los textos del mockup, salteando los
/// campos null o vacíos. Define también qué íconos usan (Material Icons):
/// motivo (chat-left-text), diagnóstico (clipboard2-pulse), tratamiento
/// (capsule) e instrucciones (arrow-repeat).
List<DetalleClinico> detallesClinicosDe(ConsultaClinica consulta) => [
  DetalleClinico(textosActuales.pacMotivoConsulta, Icons.chat, consulta.motivo),
  DetalleClinico(textosActuales.pacDiagnostico, Icons.assignment, consulta.diagnostico),
  DetalleClinico(textosActuales.pacTratamientoIndicado, Icons.medication, consulta.tratamiento),
  DetalleClinico(
    textosActuales.pacInstruccionesSeguimiento,
    Icons.repeat,
    consulta.instrucciones,
  ),
  // Campo opcional del formulario: solo aparece si el médico lo completó.
  DetalleClinico(
    textosActuales.pacOtrosDatos,
    Icons.notes,
    consulta.otrosDatos,
  ),
];
