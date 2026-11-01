import 'package:flutter/material.dart';

import '../../../../../data/repositories/datos_demo_disponibilidad.dart';
import '../../../../estilos/app_theme.dart';
import 'fechas_es.dart';

/// Tarjeta de médico del wizard (`renderMedicos` del mockup móvil): botón de
/// ancho completo con el check visible solo en la seleccionada, la línea
/// «Próximo disponible: {día} {fecha} · {hora} h» (o la leyenda de sin
/// disponibilidad) y la meta con consultorios · N horarios libres.
class TarjetaMedicoMovil extends StatelessWidget {
  const TarjetaMedicoMovil({
    super.key,
    required this.medico,
    required this.seleccionado,
    required this.seleccionar,
  });

  final MedicoAgenda medico;

  /// true cuando el médico ya fué el elegido: check + tarjeta pálida.
  final bool seleccionado;

  final ValueChanged<MedicoAgenda> seleccionar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: seleccionado,
      label: medico.nombre,
      child: Material(
        color: seleccionado ? AppTheme.primarioSuave : AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        child: InkWell(
          onTap: () => seleccionar(medico),
          borderRadius: BorderRadius.circular(AppTheme.radio),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radio),
              border: Border.all(
                color: seleccionado ? AppTheme.primario : AppTheme.borde,
                width: seleccionado ? 1.2 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        medico.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.textoAccionMovil,
                      ),
                    ),
                    if (seleccionado) ...[
                      const SizedBox(width: AppTheme.espacioSm),
                      const Icon(
                        Icons.check_circle,
                        color: AppTheme.primario,
                        size: 22,
                        semanticLabel: 'Médico seleccionado',
                      ),
                    ],
                  ],
                ),
                if (medico.proximo case final proximo?) ...[
                  const SizedBox(height: AppTheme.espacioXs + 2),
                  Text(
                    'Próximo disponible: '
                    '${nombreDiaSemana(proximo.fecha)} '
                    '${fechaLargaSinAnio(proximo.fecha)} · '
                    '${horaCorta(proximo.fechaHora)} h',
                    style: const TextStyle(
                      color: AppTheme.primario,
                      fontWeight: FontWeight.w500,
                      fontSize: 13.3, // 0.83 rem del mockup
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: AppTheme.espacioXs + 2),
                  Text(
                    'Sin disponibilidad en las próximas cuatro semanas',
                    style: AppTheme.textoLugarConsulta,
                  ),
                ],
                const SizedBox(height: AppTheme.espacioXs),
                Text(
                  medico.proximo == null
                      ? medico.consultorios.join(' · ')
                      :
                      '${medico.consultorios.join(' · ')} · '
                          '${medico.totalHorarios} horarios libres',
                  style: AppTheme.textoLugarConsulta,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
