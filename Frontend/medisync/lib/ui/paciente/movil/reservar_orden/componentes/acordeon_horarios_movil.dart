import 'package:flutter/material.dart';

import '../../../../../../domain/models/disponibilidad.dart';
import '../../../../estilos/app_theme.dart';
import 'chips_horas.dart';
import 'fechas_es.dart';
import '../textos_reserva_orden.dart';

/// Tarjeta por DÍA del bloque «Horarios disponibles» (`renderFechas` del
/// mockup móvil): disparador «{día} {fecha} · N horarios» con chevron que
/// rota al abrir, y la expansión con las horas agrupadas por consultorio
/// (etiqueta visible solo cuando hay más de un grupo). La tarjeta marcada
/// «seleccionada» (borde y fondo suave del primario) cuando el horario
/// elegido del wizard cae en ella.
///
/// El día es el shape de dominio de la cascada (`DiaDisponible`): con HTTP
/// el grupo puede venir sin nombre (el repo no responde con catálogo) — el
/// texto cae a «Consultorio `<id>`» (§7.3 de la web), nunca se inventa.
class AcordeonHorariosMovil extends StatefulWidget {
  const AcordeonHorariosMovil({
    super.key,
    required this.dia,
    required this.horarioElegido,
    required this.seleccionar,
  });

  final DiaDisponible dia;

  /// Slot elegido del wizard (para el resaltado de la tarjeta/chip); su
  /// `fecha` es el día (medianoche local) que construye `HorarioDisponible`.
  final HorarioDisponible? horarioElegido;

  final ValueChanged<HorarioDisponible> seleccionar;

  @override
  State<AcordeonHorariosMovil> createState() => _AcordeonHorariosMovilState();
}

class _AcordeonHorariosMovilState extends State<AcordeonHorariosMovil> {
  bool _abierto = false; // Acordeones del mockup inician cerrados.


  /// «seleccionada» del mockup: el horario elegido es un slot de esta fecha.
  bool get _seleccionada {
    final fecha = widget.horarioElegido?.fecha;
    return fecha != null &&
        fecha.year == widget.dia.fecha.year &&
        fecha.month == widget.dia.fecha.month &&
        fecha.day == widget.dia.fecha.day;
  }

  @override
  Widget build(BuildContext context) {
    final dia = widget.dia;
    final diaTexo =
        '${nombreDiaSemana(dia.fecha)} ${fechaLargaSinAnio(dia.fecha)} · '
        '${dia.total}'
        '${dia.total == 1 ? TextosReservaOrden.sufijoDiaSingular : TextosReservaOrden.sufijoDiaPlural}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: _seleccionada ? AppTheme.primarioSuave : AppTheme.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(
          color: _seleccionada ? AppTheme.primario : AppTheme.borde,
          width: _seleccionada ? 1.2 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _abierto,
            label: diaTexo,
            child: InkWell(
              onTap: () => setState(() => _abierto = !_abierto),
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppTheme.altoTapMinimo,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioSm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(diaTexo, style: AppTheme.textoAccionMovil),
                    ),
                    const SizedBox(width: AppTheme.espacioXs),
                    AnimatedRotation(
                      turns: _abierto ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.expand_more,
                        color: AppTheme.textoSecundario,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_abierto) ...[
            const SizedBox(height: AppTheme.espacioMd),
            for (final (indice, grupo) in dia.grupos.indexed) ...[
              if (indice > 0) ...[
                const SizedBox(height: AppTheme.espacioMd),
                const Divider(color: AppTheme.borde, height: 1),
                const SizedBox(height: AppTheme.espacioMd),
              ],
              // La etiqueta del consultorio solo cuando hay más de un
              // grupo (mockup: `hint` condicional); con el grupo sin
              // nombre (HTTP) cae a «Consultorio <id>».
              if (dia.grupos.length > 1) ...[
                Text(
                  grupo.consultorio ?? 'Consultorio ${grupo.consultorioId}',
                  style: AppTheme.textoLugarConsulta,
                ),
                const SizedBox(height: AppTheme.espacioXs + 4),
              ],
              ChipsHoras(
                horarios: grupo.horarios,
                seleccionado: widget.horarioElegido,
                seleccionar: widget.seleccionar,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
