// Tarjeta de fecha con desplegable de horarios del mock-up V2 (componente
// `tarjeta-horario`): cabecera con el titular «día fecha · N horarios», los
// grupos de consultorio solo rotulan cuando hay varios y los chips `btn-hora`
// implementan la selección única del borrador. El desplegable es nativo y
// PEREZOSO: los chips no se construyen hasta abrir (sin paneles ocultos).
import 'package:flutter/material.dart';

import '../../../../domain/models/disponibilidad.dart';
import '../../../estilos/app_theme.dart';
import '../reservar_orden_view_model.dart';

class TarjetaHorarios extends StatefulWidget {
  const TarjetaHorarios({
    super.key,
    required this.dia,
    required this.horarioElegido,
    required this.onElegirHorario,
  });

  final DiaDisponible dia;

  /// Selección única de la pantalla: si pertenece a esta fecha, la tarjeta
  /// queda resaltada y el chip correspondiente activo.
  final HorarioDisponible? horarioElegido;
  final ValueChanged<HorarioDisponible> onElegirHorario;

  @override
  State<TarjetaHorarios> createState() => _TarjetaHorariosState();
}

class _TarjetaHorariosState extends State<TarjetaHorarios> {
  bool _expandida = false; // el mock muestra todas las tarjetas cerradas

  bool get _seleccionada {
    final elegido = widget.horarioElegido;
    final fecha = widget.dia.fecha;
    return elegido != null &&
        elegido.fecha.year == fecha.year &&
        elegido.fecha.month == fecha.month &&
        elegido.fecha.day == fecha.day;
  }

  void _alternar() => setState(() => _expandida = !_expandida);

  @override
  Widget build(BuildContext context) {
    final resaltada = _seleccionada;
    final dia = widget.dia;
    return Container(
      decoration: BoxDecoration(
        color: resaltada ? AppTheme.primarioSuave : AppTheme.fondoCaja,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(
          color: resaltada ? AppTheme.primario : AppTheme.borde,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radio),
              onTap: _alternar,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioMd,
                  vertical: AppTheme.espacioMd,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        ReservarOrdenViewModel.textoFechaTarjeta(dia),
                        style: AppTheme.etiquetaCampo,
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expandida ? 0.5 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: const Icon(Icons.expand_more),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Desplegable perezoso: los grupos y chips SOLO existen abiertos.
          if (_expandida)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.espacioMd,
                0,
                AppTheme.espacioMd,
                AppTheme.espacioMd,
              ),
              child: Column(
                children: [
                  for (final grupo in dia.grupos) ...[
                    if (dia.grupos.length > 1)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTheme.espacioXs),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            grupo.consultorio ??
                                'Consultorio ${grupo.consultorioId}',
                            style: AppTheme.textoAyudaCampo,
                          ),
                        ),
                      ),
                    ChipsHorarios(
                      grupo: grupo,
                      horarioElegido: widget.horarioElegido,
                      onElegirHorario: widget.onElegirHorario,
                    ),
                  ],
                ],
              ),
            ),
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
      color: seleccionado ? AppTheme.primario : AppTheme.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        side: BorderSide(
          color: seleccionado ? AppTheme.primario : AppTheme.borde,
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
              color: seleccionado ? AppTheme.superficie : AppTheme.texto,
            ),
          ),
        ),
      ),
    );
  }
}
