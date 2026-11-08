import 'package:flutter/material.dart';

import '../../../estilos/app_theme.dart';
import '../../movil/presentacion_reserva.dart';
import '../../movil/reservar_orden/componentes/fechas_es.dart';
import 'insignia_estado_reserva.dart';

/// «consulta-card» del mockup de Historia Clínica (RF-10 web, plan M2):
/// tarjeta blanca con borde de página, radio estándar y HUD de hover
/// (borde primario, transición del mockup), encabezado con fecha larga
/// es-UY (+ hora cuando el transporte la trae) y badge del estado, y grid
/// de detalles con items de fondo de página: **Médico, Especialidad,
/// Consultorio, Código `MS-<id>` y Número en turno**. SOLO estilos de
/// `AppTheme` (regla 2 de AGENTS.md); los nombres salen del contexto de
/// `VistaReserva` (turnos/catálogo — nada hardcodeado, regla 1).
class TarjetaReserva extends StatefulWidget {
  const TarjetaReserva({super.key, required this.vista});

  /// Presentación ya mapeada por el VM con el contexto del repo.
  final VistaReserva vista;

  @override
  State<TarjetaReserva> createState() => _TarjetaReservaState();
}

class _TarjetaReservaState extends State<TarjetaReserva> {
  bool _hover = false;

  /// «Miércoles 5 de noviembre de 2026, 09:30» (`fechas_es`) — la hora solo
  /// se agrega cuando el transporte la trae (HTTP la compone en `fecha`;
  /// en un shape degradado a medianoche queda la fecha sola, como el
  /// listado del demo).
  String _heading(DateTime fecha) {
    final conHora = fecha.hour != 0 || fecha.minute != 0;
    return conHora
        ? diaYHora(fecha)
        : '${nombreDiaSemana(fecha)} ${fechaLarga(fecha)}';
  }

  @override
  Widget build(BuildContext context) {
    final vista = widget.vista;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        decoration: BoxDecoration(
          color: AppTheme.superficie,
          borderRadius: BorderRadius.circular(AppTheme.radio),
          border: Border.all(
            color: _hover ? AppTheme.primario : AppTheme.borde,
          ),
          boxShadow: AppTheme.sombraPestanaActiva,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Encabezado (`.consulta-heading`): fecha + hora a la izquierda,
            // badge del estado a la derecha; con Expanded (fecha) y
            // Flexible+FittedBox (badge) NINGUNO desborda a 320px — bajo el
            // ancho del item del grid, el badge ESCALA y no corta (AGENTS
            // regla 5).
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _heading(vista.reserva.fecha),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.textoEspecialidadConsulta,
                  ),
                ),
                const SizedBox(width: AppTheme.espacioSm),
                Flexible(
                  fit: FlexFit.loose,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: InsigniaEstadoReserva(estado: vista.reserva.estado),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.espacioMd),
            // Grid de detalles (`.consulta-detalles-grid`): dos columnas en
            // ancho (col-sm-6 del mockup), una en angosto; el último item
            // (impares) ocupa toda la fila por el Wrap.
            LayoutBuilder(
              builder: (context, constraints) {
                final ancho = constraints.maxWidth;
                final dosColumnas = ancho >= 480;
                final itemAncho = dosColumnas
                    ? (ancho - AppTheme.espacioDetallesReserva) / 2.0
                    : ancho;
                return Wrap(
                  spacing: AppTheme.espacioDetallesReserva,
                  runSpacing: AppTheme.espacioDetallesReserva,
                  children: [
                    _itemDetalle('MÉDICO', vista.medico, itemAncho),
                    _itemDetalle('ESPECIALIDAD', vista.especialidad, itemAncho),
                    _itemDetalle('CONSULTORIO', vista.consultorio, itemAncho),
                    _itemDetalle('CÓDIGO', vista.codigo, itemAncho),
                    _itemDetalle(
                      'NÚMERO EN TURNO',
                      '${vista.reserva.numeroEnTurno}',
                      itemAncho,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Item del grid (`.consulta-detalle-item`): caja fondo de página, badge
  /// de borde, label uppercase chico en primario y valor en texto normal.
  Widget _itemDetalle(String etiqueta, String valor, double ancho) {
    return Container(
      width: ancho,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm + 4,
      ),
      decoration: BoxDecoration(
        color: AppTheme.fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioItemDetalleReserva),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.textoDetalleClinicoEtiqueta,
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(
            valor,
            style: AppTheme.textoDetalleClinicoValor,
          ),
        ],
      ),
    );
  }
}
