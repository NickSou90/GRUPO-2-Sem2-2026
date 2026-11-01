import 'package:flutter/material.dart';

import '../../../../../../domain/models/disponibilidad.dart';
import '../../../../estilos/app_theme.dart';

/// Bloque de horas de UN consultorio dentro de la fecha (`grupo-horas` del
/// mockup): los chips «.btn-hora» de 48px de altura táctil, con el activo
/// marcado en estilo + `Semantics.selected` (equivalente del
/// `aria-pressed` del mockup). La selección única la gobierna el wizard.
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final horario in horarios)
          _ChipHora(
            horario: horario,
            activo: _mismoSlot(horario, seleccionado),
            onClick: seleccionar,
          ),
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
        color: activo ? AppTheme.primario : AppTheme.superficie,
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
                color: activo ? AppTheme.primario : AppTheme.borde,
              ),
            ),
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: activo ? AppTheme.superficie : AppTheme.texto,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
