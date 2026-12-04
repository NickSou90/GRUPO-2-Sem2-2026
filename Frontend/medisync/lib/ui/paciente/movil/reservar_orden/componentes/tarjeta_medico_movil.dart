import 'package:flutter/material.dart';

import '../../../../componentes/avatar_usuario.dart';
import '../../../../estilos/app_theme.dart';
import '../reservar_orden_movil_view_model.dart';
import 'fechas_es.dart';
import '../../../../../l10n/fechas.dart' show fechaConDiaSinAnio;
import '../textos_reserva_orden.dart';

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
        color: seleccionado ? AppTheme.paleta(context).primarioSuave : AppTheme.paleta(context).superficie,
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
                color: seleccionado ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
                width: seleccionado ? 1.2 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AvatarPersona(
                      key: ValueKey('avatar-medico-${medico.id}'),
                      url: medico.urlFoto,
                      nombre: medico.nombre,
                      radio: AppTheme.radioAvatarLista,
                    ),
                    const SizedBox(width: AppTheme.espacioSm),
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
                       Icon(
                        Icons.check_circle,
                        color: AppTheme.paleta(context).primario,
                        size: 22,
                        semanticLabel: TextosReservaOrden.semanticsMedicoSeleccionado,
                      ),
                    ],
                  ],
                ),
                if (medico.proximo case final proximo?) ...[
                  const SizedBox(height: AppTheme.espacioXs + 2),
                  Text(
                    '${TextosReservaOrden.prefijoProximoDisponible}'
                    '${fechaConDiaSinAnio(proximo.fecha)} · '
                    '${horaCorta(proximo.fechaHora)} h',
                    style: AppTheme.estiloConPaleta(
                      context,
                      AppTheme.textoProximoDisponible,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: AppTheme.espacioXs + 2),
                  Text(
                    TextosReservaOrden.sinDisponibilidadProximas,
                    style: AppTheme.textoLugarConsulta,
                  ),
                ],
                const SizedBox(height: AppTheme.espacioXs),
                Text(
                  medico.proximo == null
                      ? medico.consultorios.join(' · ')
                      :
                      '${medico.consultorios.join(' · ')} · '
                          '${medico.totalHorarios}'
                          '${TextosReservaOrden.sufijoHorariosLibres}',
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
