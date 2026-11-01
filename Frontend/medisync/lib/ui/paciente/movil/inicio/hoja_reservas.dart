import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/datos_demo_reservas_pasadas.dart';
import '../../../../domain/models/reserva_paciente.dart';
import '../../../../routing/ruta_app.dart';
import '../../../estilos/app_theme.dart';
import '../componentes/tarjeta_consulta.dart';
import 'inicio_paciente_movil_view.dart';

/// Índice de las solapas de la hoja (RF-10/11 completa, plan móvil 3).
enum _SolapaReservas { proximas, pasadas }

/// Abre la hoja inferior "Mis reservas" (M5.4 del plan móvil 0, evolucionada
/// por el plan móvil 3): ahora es la versión COMPLETA de "Mis reservas" con
/// dos solapas — "Próximas" (confirmadas a futuro, asc por fecha) y
/// "Pasadas" (historial RF-10, desc por fecha) — estado vacío por solapa y
/// botón "Reservar orden" en el pie → ruta de reserva. Ancho máx.
/// `AppTheme.anchoTarjetaAuthMovil` (414px), igual que la tarjeta auth.
///
/// Firma: mantiene [reservas] (futuras) y agrega [reservasPasadas]
/// (opcional; null → semillas demo de las pasadas) — el portal móvil sigue
/// llamándola igual que en el plan 0.
///
/// TODO(fase-conexion): la hoja solo REPARTE las dos listas que le provee
/// el caller (futuras / pasadas separadas) — no tiene defensa ante una
/// fuente única que las mezcle. Al conectar el `ReservaRepoHttp`,
/// segmentar acá (o en el VM que surja) por fecha respecto a "ahora" para
/// no mostrar una reserva vencida como próxima ni una futura como pasada.
void mostrarHojaReservas(
  BuildContext context, {
  required List<ReservaPaciente> reservas,
  List<ReservaPaciente>? reservasPasadas,
}) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (_) => HojaReservas(
      reservas: reservas,
      reservasPasadas:
          reservasPasadas ?? reservasDemoPasadas(),
    ),
  );
}

/// Contenido de la hoja "Mis reservas" (misma firma de estado de vista que
/// el plan móvil 0, con las dos solapas del RF-10/11).
class HojaReservas extends StatefulWidget {
  const HojaReservas({super.key, required this.reservas, this.reservasPasadas});

  /// Reservas confirmadas a futuro (asc por fecha, ya filtradas por el repo).
  final List<ReservaPaciente> reservas;

  /// Reservas pasadas del historial (opcional; default: seeds demo).
  final List<ReservaPaciente>? reservasPasadas;

  @override
  State<HojaReservas> createState() => _HojaReservasState();
}

class _HojaReservasState extends State<HojaReservas> {
  _SolapaReservas _solapa = _SolapaReservas.proximas;

  void _irAReservar(BuildContext context) {
    // El router se captura antes de cerrar: tras el pop el contexto de la
    // hoja deja de estar montado.
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.goNamed(RutaApp.pacienteReservarOrden.name);
  }

  /// Próximas asc por fecha (la lista del repo ya viene asc; se re-ordena
  /// por robustez para cualquier inyección de tests): RF-11.
  List<ReservaPaciente> get _proximas =>
      List.unmodifiable(
        [...widget.reservas]..sort((a, b) => a.fecha.compareTo(b.fecha)),
      );

  /// Pasadas desc por fecha (de la más reciente a la más antigua): RF-10.
  List<ReservaPaciente> get _pasadas =>
      List.unmodifiable(
        [...(widget.reservasPasadas ?? reservasDemoPasadas())]
          ..sort((a, b) => b.fecha.compareTo(a.fecha)),
      );

  @override
  Widget build(BuildContext context) {
    final reservas = _solapa == _SolapaReservas.proximas
        ? _proximas
        : _pasadas;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppTheme.anchoTarjetaAuthMovil,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.espacioMd,
            0,
            AppTheme.espacioMd,
            AppTheme.espacioMd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabecera del modal (modal-header): título + cerrar.
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Mis reservas',
                      style: AppTheme.tituloSeccionMovil,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Cerrar',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
              const SizedBox(height: AppTheme.espacioMd),
              // Solapas Próximas / Pasadas (RF-10/11 del plan móvil 3).
              _solapasReservas(),
              const SizedBox(height: AppTheme.espacioMd),
              Flexible(
                fit: FlexFit.loose,
                child: reservas.isEmpty
                    ? _estadoVacio()
                    : ListView(
                        shrinkWrap: true,
                        primary: false,
                        children: [
                          for (final (indice, reserva) in reservas.indexed)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom:
                                    indice == reservas.length - 1
                                        ? 0
                                        : AppTheme.espacioLg - 4,
                              ),
                               // RF-11 próximas = "agendada"; RF-10 pasadas
                               // = "realizada" (badge verde del token
                               // textoInsigniaConsulta, sin hardcodear).
                               child: TarjetaConsulta(
                                 key: ValueKey('hoja-${reserva.id}'),
                                 fecha: reserva.fecha,
                                 especialidad: reserva.especialidad,
                                 etiquetaEstado:
                                     _solapa == _SolapaReservas.pasadas
                                     ? 'Consulta realizada'
                                     : 'Consulta agendada',
                                 lugar: describirLugar(reserva),
                               ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: AppTheme.espacioMd),
              // Pie del modal (modal-footer): acceso a la reserva.
              FilledButton(
                onPressed: () => _irAReservar(context),
                child: const Text('Reservar orden'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Selector de solapas (segmented pill): contenedor `fondoControl` con
  /// dos botones de radio `radioCampo`; la activa lleva `superficie` +
  /// `textoPestanaActiva` (tokens de casa), la inactiva queda tenue.
  Widget _solapasReservas() {
    Widget solapa(String etiqueta, _SolapaReservas valor) {
      final activa = _solapa == valor;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _solapa = valor),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioSm + 2),
            decoration: BoxDecoration(
              color: activa ? AppTheme.superficie : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radioCampo),
            ),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: activa
                  ? AppTheme.textoPestanaActiva
                  : AppTheme.textoPestanaInactiva,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      decoration: BoxDecoration(
        color: AppTheme.fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        border: Border.all(color: AppTheme.borde),
      ),
      child: Row(
        children: [
          solapa('Próximas', _SolapaReservas.proximas),
          solapa('Pasadas', _SolapaReservas.pasadas),
        ],
      ),
    );
  }

  /// Estado vacío de la solapa activa (caja centrada del mockup con el
  /// texto correspondiente: futuras vs. historial).
  Widget _estadoVacio() => Container(
    padding: const EdgeInsets.all(AppTheme.espacioLg),
    decoration: BoxDecoration(
      color: AppTheme.superficie,
      borderRadius: BorderRadius.circular(AppTheme.radio),
      border: Border.all(color: AppTheme.borde),
    ),
    alignment: Alignment.center,
    child: Text(
      // Mismo patrón del estado vacío del plan 0, con el texto según la
      // solapa: futuras ("agendadas") vs. historial.
      _solapa == _SolapaReservas.proximas
          ? 'Todavía no tenés consultas agendadas.'
          : 'No tenés consultas pasadas todavía.',
      textAlign: TextAlign.center,
      style: AppTheme.textoEstadoVacioMovil,
    ),
  );
}
