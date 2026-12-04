import 'package:flutter/material.dart';

import '../../../../../../domain/models/disponibilidad.dart';
import '../../../../estilos/app_theme.dart';
import 'chips_horas.dart';
import '../../../../../l10n/fechas.dart' show fechaConDiaSinAnio;
import '../textos_reserva_orden.dart';
import '../../../../../l10n/idioma_app.dart';

/// Horarios del día elegido en el calendario del wizard móvil: cabecera
/// «{día} {fecha} · N horarios» y las horas agrupadas por consultorio
/// (etiqueta visible solo cuando hay más de un grupo). Queda marcado
/// (borde y fondo suave del primario) cuando el horario elegido cae en él.
///
/// El día es el shape de dominio de la cascada (`DiaDisponible`): con HTTP
/// el grupo puede venir sin nombre (el repo no responde con catálogo) — el
/// texto cae a «Consultorio `<id>`» (§7.3 de la web), nunca se inventa.
class PanelHorariosDiaMovil extends StatelessWidget {
  const PanelHorariosDiaMovil({
    super.key,
    required this.dia,
    required this.horarioElegido,
    required this.seleccionar,
  });

  final DiaDisponible dia;

  /// Slot elegido del wizard (para el resaltado del panel/chip); su
  /// `fecha` es el día (medianoche local) que construye `HorarioDisponible`.
  final HorarioDisponible? horarioElegido;

  final ValueChanged<HorarioDisponible> seleccionar;

  /// «seleccionada» del mockup: el horario elegido es un slot de esta fecha.
  bool get _seleccionada {
    final fecha = horarioElegido?.fecha;
    return fecha != null &&
        fecha.year == dia.fecha.year &&
        fecha.month == dia.fecha.month &&
        fecha.day == dia.fecha.day;
  }

  /// Titular del panel: «Miércoles 4 de noviembre · 11 horarios».
  static String titulo(DiaDisponible dia) =>
      '${fechaConDiaSinAnio(dia.fecha)} · '
      '${dia.total}'
      '${dia.total == 1 ? TextosReservaOrden.sufijoDiaSingular : TextosReservaOrden.sufijoDiaPlural}';

  @override
  Widget build(BuildContext context) {
    final seleccionada = _seleccionada;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: seleccionada ? AppTheme.paleta(context).primarioSuave : AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(
          color: seleccionada ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
          width: seleccionada ? 1.2 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo(dia), style: AppTheme.textoAccionMovil),
          const SizedBox(height: AppTheme.espacioMd),
          for (final (indice, grupo) in dia.grupos.indexed) ...[
            if (indice > 0) ...[
              const SizedBox(height: AppTheme.espacioMd),
               Divider(color: AppTheme.paleta(context).borde, height: 1),
              const SizedBox(height: AppTheme.espacioMd),
            ],
            // La etiqueta del consultorio solo cuando hay más de un grupo
            // (mockup: `hint` condicional); con el grupo sin nombre (HTTP)
            // cae a «Consultorio <id>».
            if (dia.grupos.length > 1) ...[
              Text(
                grupo.consultorio ?? textosActuales.pacConsultorioNumero(grupo.consultorioId),
                style: AppTheme.textoLugarConsulta,
              ),
              const SizedBox(height: AppTheme.espacioXs + 4),
            ],
            ChipsHoras(
              horarios: grupo.horarios,
              seleccionado: horarioElegido,
              seleccionar: seleccionar,
            ),
          ],
        ],
      ),
    );
  }
}
