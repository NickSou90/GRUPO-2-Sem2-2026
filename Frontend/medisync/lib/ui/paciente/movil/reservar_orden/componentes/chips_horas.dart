import 'package:flutter/material.dart';

import '../../../../../../domain/models/disponibilidad.dart';
import '../../../../estilos/app_theme.dart';

/// Bloque de horas de UN consultorio dentro de la fecha (`grupo-horas` del
/// mockup): los chips «.btn-hora» de 48px de altura táctil, GRILLADA DE DOS
/// POR FILA (par + par; el sobrante de una fila impar queda a la izquierda
/// a media anchura), con el activo marcado en estilo + `Semantics.selected`
/// (equivalente del `aria-pressed` del mockup). La selección única la
/// gobierna el wizard.
class ChipsHoras extends StatelessWidget {
  const ChipsHoras({
    super.key,
    required this.horarios,
    required this.seleccionado,
    required this.seleccionar,
  });

  /// Slots libres del consultorio, asc (del `DiaAgenda`).
  final List<HorarioDisponible> horarios;

  /// Slot elegido en todo el wizard o null si no hay uno.
  final HorarioDisponible? seleccionado;

  final ValueChanged<HorarioDisponible> seleccionar;

  @override
  Widget build(BuildContext context) {
    // Filas fijas de dos chips (ante una cantidad impar, el último queda
    // solo a la izquierda con la misma media anchura que sus pares).
    final filas = <List<HorarioDisponible?>>[
      for (var i = 0; i < horarios.length; i += 2)
        [horarios[i], if (i + 1 < horarios.length) horarios[i + 1]],
    ];
    return Column(
      children: [
        for (final (indice, fila) in filas.indexed) ...[
          if (indice > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (final (indice, horario) in fila.indexed)
                Expanded(
                  child: Padding(
                    // Espaciado de 8 entre columnas y filas, como el `Wrap`
                    // que antes armaba el mockup. La celda de la derecha en
                    // filas impares queda vacía (mismo ancho que sus pares).
                    padding: EdgeInsets.only(left: indice > 0 ? 8 : 0),
                    child: horario == null
                        ? null
                        : _ChipHora(
                            horario: horario,
                            activo: _mismoSlot(horario, seleccionado),
                            onClick: seleccionar,
                          ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// Identidad del slot de la grilla demo (número del turno o fecha-hora).
  static bool _mismoSlot(HorarioDisponible a, HorarioDisponible? b) =>
      b != null &&
      a.turnoId == b.turnoId &&
      a.numero == b.numero &&
      a.fecha == b.fecha;
}

class _ChipHora extends StatelessWidget {
  const _ChipHora({
    required this.horario,
    required this.activo,
    required this.onClick,
  });

  final HorarioDisponible horario;
  final bool activo;
  final ValueChanged<HorarioDisponible> onClick;

  @override
  Widget build(BuildContext context) {
    final texto = horario.hora;
    return Semantics(
      button: true,
      selected: activo,
      child: Material(
        color: activo ? AppTheme.paleta(context).primario : AppTheme.paleta(context).superficie,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        child: InkWell(
          onTap: () => onClick(horario),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppTheme.altoTapMinimo,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.espacioMd,
              vertical: 8,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
              border: Border.all(
                color: activo ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
              ),
            ),
            child: Text(
              texto,
              style: AppTheme.textoChipHora.copyWith(
                color: activo ? AppTheme.paleta(context).superficie : AppTheme.paleta(context).texto,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
