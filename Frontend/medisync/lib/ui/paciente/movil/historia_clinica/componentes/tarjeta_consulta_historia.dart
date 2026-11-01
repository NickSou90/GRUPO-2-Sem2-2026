import 'package:flutter/material.dart';

import '../../../../../domain/models/consulta_clinica.dart';
import '../../../../../ui/estilos/app_theme.dart';
import '../../componentes/tarjeta_consulta.dart';
import 'item_detalle_clinico.dart';

/// Mapeo de ícono por especialidad (F1, `iconoPorEspecialidad` del
/// script.js, con Material Icons): oftalm → ojo (visibility);
/// psico/psiqui → corazón-diálogo (volunteer_activism, el ícono más
/// próximo del set de Material); pediat → globo-corazón (child_care,
/// equivalente por significado); uro → monitor_heart (corazón con pulso,
/// lo más cercano al "activity" del mock); cardio → corazón (favorite);
/// default → clipboard (assignment).
IconData iconoPorEspecialidad(String especialidad) {
  final esp = especialidad.toLowerCase();
  if (esp.contains('oftalm')) return Icons.visibility;
  if (esp.contains('psico') || esp.contains('psiqui')) {
    return Icons.volunteer_activism;
  }
  if (esp.contains('pediat')) return Icons.child_care;
  if (esp.contains('uro')) return Icons.monitor_heart;
  if (esp.contains('cardio')) return Icons.favorite;
  // bi-clipboard2-pulse: el ícono de la propia tab "Historia".
  return Icons.assignment;
}

/// Insignia verde del estado "Realizada" (bg-success-subtle del mockup;
/// el texto usa el token verde `textoInsigniaConsulta` del plan móvil 0).
Widget insigniaRealizada() => Container(
  padding: const EdgeInsets.symmetric(
    horizontal: AppTheme.espacioMd,
    vertical: AppTheme.espacioXs + 2,
  ),
  decoration: BoxDecoration(
    color: AppTheme.fondoInsigniaExito,
    borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
  ),
  child: const Text(
    'Realizada',
    maxLines: 1,
    style: AppTheme.textoInsigniaConsulta,
  ),
);

/// true si el texto de un campo clínico es presentable (no null ni blancos).
bool conTexto(String? texto) => texto != null && texto.trim().isNotEmpty;

/// Los detalles clínicos PRESENTES de una consulta, con sus etiquetas e
/// íconos (hasta 4, mockup): se muestran solo los campos con contenido.
List<Widget> itemsDetallesClinicos(ConsultaClinica consulta) {
  final presentes = [
    for (final detalle in detallesClinicosDe(consulta))
      if (conTexto(detalle.texto)) detalle,
  ];
  return [
    for (final (indice, detalle) in presentes.indexed)
      Padding(
        // Último ítem sin separación (el tile ya separa con su padding).
        padding: EdgeInsets.only(
          bottom: indice == presentes.length - 1
              ? 0
              : AppTheme.espacioEntreDatos,
        ),
        child: ItemDetalleClinico(
          etiqueta: detalle.etiqueta,
          texto: detalle.texto!,
          icono: detalle.icono,
        ),
      ),
  ];
}

/// Tarjeta de consulta realizada de la Historia Clínica (`.consulta-card`,
/// F1): encabezado con ícono por especialidad + badge verde "Realizada",
/// datos en dos columnas (Fecha y Hora / Médico) y colapsable expandable
/// "Ver detalles clínicos" con hasta 4 ítems condicionales. Se apoya en
/// `TarjetaConsulta.formatearFechaLarga` (mismo formato de fecha larga del
/// plan móvil 0: "jueves 24 de septiembre, 10:30 h").
///
/// Es StatefulWidget solo para el chevron propio: la rotación de ~0.2s usa
/// el token `AppTheme.duracionChevronDetalle` (ExpansionTile no expone la
/// duración de su animación; con `trailing` la contralomos nosotros).
class TarjetaConsultaHistoria extends StatefulWidget {
  const TarjetaConsultaHistoria({super.key, required this.consulta});

  final ConsultaClinica consulta;

  @override
  State<TarjetaConsultaHistoria> createState() =>
      _TarjetaConsultaHistoriaState();
}

class _TarjetaConsultaHistoriaState extends State<TarjetaConsultaHistoria> {
  /// Estado del colapsable para rotar el chevron propio.
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final consulta = widget.consulta;
    return Container(
      padding: const EdgeInsets.only(bottom: AppTheme.espacioXs + 2),
      decoration: BoxDecoration(
        color: AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Encabezado (".consulta-heading": ícono + especialidad + badge).
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioMd,
              AppTheme.espacioSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      iconoPorEspecialidad(consulta.especialidad),
                      size: AppTheme.iconoTamanoTileChico,
                      color: AppTheme.primario,
                    ),
                    const SizedBox(width: AppTheme.espacioAcceso),
                    Expanded(
                      child: Text(
                        consulta.especialidad,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.textoEspecialidadConsulta,
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioAcceso),
                    insigniaRealizada(),
                  ],
                ),
                // Datos esenciales en 2 columnas ("Fecha y Hora" / "Médico");
                // ambas se reparten el ancho a mitades fijas como en el
                // mockup. El médico corta a 2 líneas para no desbordar.
                const SizedBox(height: AppTheme.espacioSm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fecha y Hora',
                            style: AppTheme.textoEtiquetaInformacion,
                          ),
                          Text(
                            TarjetaConsulta.formatearFechaLarga(consulta.fecha),
                            style: AppTheme.textoValorInformacion,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTheme.espacioEntreDatos),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Médico',
                            style: AppTheme.textoEtiquetaInformacion,
                          ),
                          Text(
                            consulta.medico,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.textoValorInformacion,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Colapsable estilado (plan §5): borde, radio 10 y chevron
          // rotante de 0.2s (token `duracionChevronDetalle`) — sin
          // sombras, como en el mockup. El `trailing` propio reemplaza el
          // del tile porque su rotación no es configurable de fábrica.
          if (consulta.tieneDetallesClinicos)
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppTheme.espacioMd,
                0,
                AppTheme.espacioMd,
                AppTheme.espacioMd,
              ),
              title: const Text(
                'Ver detalles clínicos',
                style: AppTheme.textoSwitchDetalles,
              ),
              onExpansionChanged: (expandido) =>
                  setState(() => _expandido = expandido),
              trailing: AnimatedRotation(
                turns: _expandido ? 0.5 : 0.0,
                duration: AppTheme.duracionChevronDetalle,
                child: const Icon(
                  Icons.expand_more,
                  color: AppTheme.primario,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radio),
                side: const BorderSide(color: AppTheme.borde),
              ),
              collapsedShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radio),
                side: const BorderSide(color: AppTheme.borde),
              ),
              backgroundColor: AppTheme.superficie,
              collapsedBackgroundColor: AppTheme.superficie,
              children: itemsDetallesClinicos(consulta),
            ),
        ],
      ),
    );
  }
}
