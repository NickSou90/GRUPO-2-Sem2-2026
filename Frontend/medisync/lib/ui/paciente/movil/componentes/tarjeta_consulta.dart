import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';

/// Tarjeta "próxima consulta" del portal móvil (`.inicio-consulta`, F1):
/// tile de fecha (mes abreviado ES + día), insignia verde del estado,
/// especialidad, fecha larga formateada y línea de lugar con pin.
class TarjetaConsulta extends StatelessWidget {
  const TarjetaConsulta({
    super.key,
    required this.fecha,
    required this.especialidad,
    required this.lugar,
    this.etiquetaEstado = 'Consulta agendada',
    this.pie,
  });

  /// Fecha y hora de la consulta (se usa para el tile y formato largo).
  final DateTime fecha;
  final String especialidad;
  final String lugar;

  /// Insignia del estado, en verde (mock: "Consulta agendada").
  final String etiquetaEstado;

  /// Slot opcional del pie (RF-09, plan móvil 9 §4.2): la hoja «Mis
  /// reservas» y la sección «Historial de reservas» lo llenan con el
  /// `BotonCancelarReserva` de la fila (full-width debajo del tile, con
  /// target ≥ 48 px y cero overflow a 320 px). Es param OPCIONAL: los
  /// usos actuales no se rompen.
  final Widget? pie;

  static const _mesesAbreviados = [
    'ENE',
    'FEB',
    'MAR',
    'ABR',
    'MAY',
    'JUN',
    'JUL',
    'AGO',
    'SEP',
    'OCT',
    'NOV',
    'DIC',
  ];

  static const _mesesLargos = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static const _diasSemana = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];

  /// "viernes 6 de noviembre, 10:30 h" (formato corto del mockup en es).
  static String formatearFechaLarga(DateTime fecha) =>
      '${_diasSemana[fecha.weekday - 1]} ${fecha.day} de '
      '${_mesesLargos[fecha.month - 1]}, '
      '${fecha.hour.toString().padLeft(2, '0')}:'
      '${fecha.minute.toString().padLeft(2, '0')} h';

  /// "3 de octubre" (fecha de novedad del mockup: día + mes largo).
  static String formatearDiaMes(DateTime fecha) =>
      '${fecha.day} de ${_mesesLargos[fecha.month - 1]}';

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final fechaLarga = formatearFechaLarga(fecha);
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        border: Border.all(color: paleta.borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            // Con altura no acotada (Column del portal/hoja) el stretch del Row
            // no puede estimar la altura; IntrinsicHeight la fija por intrínsecos.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tile de fecha, igual que .inicio-date-tile del mockup.
                Container(
                  width: AppTheme.anchoTileFecha,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppTheme.espacioSm,
                  ),
                  decoration: BoxDecoration(
                    color: paleta.primarioSuave,
                    borderRadius: BorderRadius.circular(AppTheme.radioCampo),
                    border: Border.all(color: paleta.borde),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _mesesAbreviados[fecha.month - 1],
                        style: AppTheme.textoMesTileFecha.copyWith(
                          color: paleta.primario,
                        ),
                      ),
                      Text(
                        fecha.day.toString(),
                        style: AppTheme.textoDiaTileFecha.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.espacioAcceso + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        etiquetaEstado.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.textoInsigniaConsulta,
                      ),
                      Text(
                        especialidad,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.textoEspecialidadConsulta.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                      Text(
                        fechaLarga,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.textoFechaLargaConsulta.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.place,
                            size: AppTheme.iconoTamanoLugar,
                            color: paleta.textoSecundario,
                          ),
                          const SizedBox(width: AppTheme.espacioXs),
                          Expanded(
                            child: Text(
                              lugar,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.textoLugarConsulta.copyWith(
                                color: paleta.textoSecundario,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Pie opcional (RF-09): debajo del tile, full-width (el Column
          // estira) y con target ≥ 48 px — nunca desborda a 320 px.
          if (pie != null) ...[
            const SizedBox(height: AppTheme.espacioSm + 2),
            pie!,
          ],
        ],
      ),
    );
  }
}
