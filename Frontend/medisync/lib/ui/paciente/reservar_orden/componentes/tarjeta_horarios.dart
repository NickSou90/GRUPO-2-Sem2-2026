// Horarios del día elegido en el calendario de «Reservar Orden»: cabecera
// «día fecha · N horarios», los grupos de consultorio solo rotulan cuando hay
// varios y los chips `btn-hora` implementan la selección única del borrador.
import 'package:flutter/material.dart';

import '../../../../domain/models/disponibilidad.dart';
import '../../../estilos/app_theme.dart';
import '../reservar_orden_view_model.dart';
import '../../../../l10n/idioma_app.dart';

class PanelHorariosDia extends StatelessWidget {
  const PanelHorariosDia({
    super.key,
    required this.dia,
    required this.horarioElegido,
    required this.onElegirHorario,
  });

  final DiaDisponible dia;

  /// Selección única de la pantalla: el chip correspondiente queda activo.
  final HorarioDisponible? horarioElegido;
  final ValueChanged<HorarioDisponible> onElegirHorario;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoCaja,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ReservarOrdenViewModel.textoFechaTarjeta(dia),
            style: AppTheme.etiquetaCampo,
          ),
          const SizedBox(height: AppTheme.espacioSm),
          for (final grupo in dia.grupos) ...[
            if (dia.grupos.length > 1)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppTheme.espacioXs,
                  bottom: AppTheme.espacioXs,
                ),
                child: Text(
                  grupo.consultorio ?? textosActuales.pacConsultorioNumero(grupo.consultorioId),
                  style: AppTheme.textoAyudaCampo,
                ),
              ),
            ChipsHorarios(
              grupo: grupo,
              horarioElegido: horarioElegido,
              onElegirHorario: onElegirHorario,
            ),
          ],
        ],
      ),
    );
  }
}

/// Chips `btn-hora` de un grupo de consultorio envueltos en Wrap (las franjas
/// largas nunca desbordan en pantallas angostas).
class ChipsHorarios extends StatelessWidget {
  const ChipsHorarios({
    super.key,
    required this.grupo,
    required this.horarioElegido,
    required this.onElegirHorario,
  });

  final GrupoHorarios grupo;
  final HorarioDisponible? horarioElegido;
  final ValueChanged<HorarioDisponible> onElegirHorario;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTheme.espacioSm,
      runSpacing: AppTheme.espacioSm,
      children: [
        for (final horario in grupo.horarios)
          ChipHora(
            horario: horario,
            seleccionado: horarioElegido != null &&
                mismoHorario(horarioElegido!, horario),
            onElegirHorario: onElegirHorario,
          ),
      ],
    );
  }

  /// Igualdad de selección por turno + fecha + hora (los DateTime del demo
  /// son medianoche locales; se comparan campo a campo por robustez).
  static bool mismoHorario(HorarioDisponible a, HorarioDisponible b) =>
      a.turnoId == b.turnoId &&
      a.fecha.year == b.fecha.year &&
      a.fecha.month == b.fecha.month &&
      a.fecha.day == b.fecha.day &&
      a.hora == b.hora;
}

/// Botón de franja del mock-up: campo con radio `AppTheme.radioCampo` y
/// borde; al elegirlo queda con fondo primario y texto claro.
class ChipHora extends StatelessWidget {
  const ChipHora({
    super.key,
    required this.horario,
    required this.seleccionado,
    required this.onElegirHorario,
  });

  final HorarioDisponible horario;
  final bool seleccionado;
  final ValueChanged<HorarioDisponible> onElegirHorario;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: seleccionado ? AppTheme.paleta(context).primario : AppTheme.paleta(context).superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        side: BorderSide(
          color: seleccionado ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        onTap: () => onElegirHorario(horario),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.espacioMd,
            vertical: AppTheme.espacioSm,
          ),
          child: Text(
            horario.hora,
            style: AppTheme.textoBoton.copyWith(
              color: seleccionado ? AppTheme.paleta(context).superficie : AppTheme.paleta(context).texto,
            ),
          ),
        ),
      ),
    );
  }
}
