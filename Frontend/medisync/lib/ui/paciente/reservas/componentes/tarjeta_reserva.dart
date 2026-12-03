import 'package:flutter/material.dart';

import '../../../../domain/logica_cancelacion.dart';
import '../../../componentes/avatar_usuario.dart';
import '../../../estilos/app_theme.dart';
import '../../componentes/boton_cancelar_reserva.dart';
import '../../movil/presentacion_reserva.dart';
import '../../movil/reservar_orden/componentes/fechas_es.dart';
import 'insignia_estado_reserva.dart';
import '../../../../l10n/idioma_app.dart';
import '../../../../l10n/fechas.dart' show fechaConDia;

/// «consulta-card» del mockup de Historia Clínica (RF-10 web, plan M2):
/// tarjeta blanca con borde de página, radio estándar y HUD de hover
/// (borde primario, transición del mockup), encabezado con fecha larga
/// es-UY (+ hora cuando el transporte la trae) y badge del estado, y grid
/// de detalles con items de fondo de página: **Médico, Especialidad,
/// Consultorio, Código `MS-<id>` y Número en turno**. SOLO estilos de
/// `AppTheme`; los nombres salen del contexto de
/// `VistaReserva` (turnos/catálogo — nada hardcodeado, regla 1).
///
/// RF-09 (web): cuando la fila trae [ahora], al pie va el botón
/// «Cancelar» ([BotonCancelarReserva]) con el precheck de presentación
/// `evaluarCancelacion` (activo / gris con motivo). `ahora`/`onCancelar`
/// son OPCIONALES: las filas sin cancelación (p. ej. la hoja móvil, que
/// no pasa handlers ni reloj) renderizan EXACTAMENTE como antes.
class TarjetaReserva extends StatefulWidget {
  const TarjetaReserva({
    super.key,
    required this.vista,
    this.ahora,
    this.onCancelar,
  });

  /// Presentación ya mapeada por el VM con el contexto del repo.
  final VistaReserva vista;

  /// Reloj de presentación para el precheck del botón (el mismo del VM):
  /// null ⇒ la tarjeta no pinta pie de cancelación (comportamiento previo).
  final DateTime? ahora;

  /// Acción del HOST (RF-09, fila web): abre el diálogo de confirmación
  /// de cancelación. Con el botón activo maneja la fila; el gris NO lo
  /// usa (abre el diálogo de motivo internamente).
  final VoidCallback? onCancelar;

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
        : fechaConDia(fecha);
  }

  /// Precheck de presentación del botón «Cancelar» (RF-09 — SOLO filas con
  /// reloj: el pie no se pinta sin `ahora`, así que nadie evalúa de más).
  ({bool permitida, String motivo}) get _evaluacion =>
      evaluarCancelacion(widget.vista.reserva, ahora: widget.ahora!);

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
          color: AppTheme.paleta(context).superficie,
          borderRadius: BorderRadius.circular(AppTheme.radio),
          border: Border.all(
            color: _hover ? AppTheme.paleta(context).primario : AppTheme.paleta(context).borde,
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
            // ancho del item del grid, el badge ESCALA y no corta.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _heading(vista.reserva.fecha),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.estiloConPaleta(
                      context,
                      AppTheme.textoEspecialidadConsulta,
                    ),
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
                    _itemDetalle(
                      textosActuales.pacEtiquetaMedico,
                      vista.medico,
                      itemAncho,
                      avatar: AvatarPersona(
                        key: ValueKey('avatar-medico-reserva-${vista.reserva.id}'),
                        url: vista.urlFotoMedico,
                        nombre: vista.medico,
                        radio: AppTheme.radioAvatarListaChico,
                      ),
                    ),
                    _itemDetalle(textosActuales.pacEtiquetaEspecialidad, vista.especialidad, itemAncho),
                    _itemDetalle(textosActuales.pacEtiquetaConsultorio, vista.consultorio, itemAncho),
                    _itemDetalle(textosActuales.pacEtiquetaCodigo, vista.codigo, itemAncho),
                    _itemDetalle(
                      textosActuales.pacEtiquetaNumeroTurno,
                      '${vista.reserva.numeroEnTurno}',
                      itemAncho,
                    ),
                  ],
                );
              },
            ),
            // Pie de acción (RF-09, solo filas web con reloj): botón
            // «Cancelar» según el precheck de presentación — key de test
            // congelada con el código de la fila (`reservas-boton-
            // cancelar-MS<id>`, formato del código «MS-<id>»).
            if (widget.ahora != null) ...[
              const SizedBox(height: AppTheme.espacioMd),
              BotonCancelarReserva(
                key: ValueKey('reservas-boton-cancelar-MS${vista.reserva.id}'),
                permitida: _evaluacion.permitida,
                motivo: _evaluacion.motivo,
                onCancelar: widget.onCancelar,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Item del grid (`.consulta-detalle-item`): caja fondo de página, badge
  /// de borde, label uppercase chico en primario y valor en texto normal.
  Widget _itemDetalle(
    String etiqueta,
    String valor,
    double ancho, {
    Widget? avatar,
  }) {
    return Container(
      width: ancho,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioMd,
        vertical: AppTheme.espacioSm + 4,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioItemDetalleReserva),
        border: Border.all(color: AppTheme.paleta(context).borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoDetalleClinicoEtiqueta,
            ),
          ),
          const SizedBox(height: AppTheme.espacioXs),
          if (avatar == null)
            Text(
              valor,
              style: AppTheme.estiloConPaleta(
                context,
                AppTheme.textoDetalleClinicoValor,
              ),
            )
          else
            Row(
              children: [
                avatar,
                const SizedBox(width: AppTheme.espacioSm),
                Expanded(
                  child: Text(
                    valor,
                    style: AppTheme.estiloConPaleta(
                      context,
                      AppTheme.textoDetalleClinicoValor,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
