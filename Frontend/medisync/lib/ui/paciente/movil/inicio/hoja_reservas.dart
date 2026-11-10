import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/reserva_repo.dart';
import '../../../../domain/models/catalogo_reserva.dart';
import '../../../../domain/models/disponibilidad.dart';
import '../../../../routing/navegacion_movil.dart';
import '../../../../routing/ruta_app.dart';
import '../../../estilos/app_theme.dart';
import '../presentacion_reserva.dart';
import '../reservas/panel_reservas.dart';

/// Abre la hoja inferior "Mis reservas" (M5.4 del plan móvil 0, evolucionada
/// por los planes móviles 3 y 5): versión completa con dos solapas —
/// "Próximas" (RF-11) y "Pasadas" (RF-10 con FILTROS, plan Móvil 5 §4.2) —,
/// botón "Reservar orden" en el pie y ancho máx.
/// `AppTheme.anchoTarjetaAuthMovil` (414px), igual que la tarjeta auth.
///
/// Desde la ETA 1 del plan móvil 10 la hoja es una CÁSCARA: todo el cuerpo
/// (solapas, listados, filtros, cancelación RF-09, banner, estados vacíos)
/// vive en `PanelReservas` (`../reservas/panel_reservas.dart`) — widget
/// reutilizable que mañana montará la pestaña «Reservas» — y la hoja se
/// comporta IDÉNTICA a hoy (misma cabecera, mismo pie, misma disposición).
///
/// Firma (RF-10, plan Móvil 5 §4.2) [reservas] (futuras) y
/// [reservasPasadas] (semilla del historial) PLUS [repositorio] +
/// [pacienteId] (RN-08) — la solapa "Pasadas" monta un
/// `MisReservasMovilViewModel` con esa semilla y ESE repo: abrir la hoja
/// sigue siendo GRATUITO (cero HTTP; §7.2) y solo aplicar filtros consulta
/// `historialReservasPaciente`. [contextoTurnos]/[contextoCatalogo] son el
/// contexto de nombres ya cargado por el portal (sin segunda carga del
/// catálogo); sin ellos los nombres caen a los fallbacks «`#<id>`» de
/// `VistaReserva` (regla 1 de AGENTS.md).
void mostrarHojaReservas(
  BuildContext context, {
  required List<VistaReserva> reservas,
  List<VistaReserva>? reservasPasadas,
  required ReservaRepo repositorio,
  required String pacienteId,
  List<TurnoReservable>? contextoTurnos,
  CatalogoReserva? contextoCatalogo,
}) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (_) => HojaReservas(
      reservas: reservas,
      reservasPasadas: reservasPasadas ?? const [],
      repositorio: repositorio,
      pacienteId: pacienteId,
      contextoTurnos: contextoTurnos ?? const [],
      contextoCatalogo: contextoCatalogo,
    ),
  );
}

/// Cáscara modal de la hoja "Mis reservas" (ETA 1, plan móvil 10):
/// cabecera ("Mis reservas" + cerrar) + `PanelReservas` (todo el cuerpo) +
/// pie "Reservar orden". La firma de [mostrarHojaReservas] y del
/// constructor NO cambia: mismas semillas, mismo VM y mismas keys de test
/// (viajan al panel sin renombrar).
class HojaReservas extends StatelessWidget {
  const HojaReservas({
    super.key,
    required this.reservas,
    required this.repositorio,
    required this.pacienteId,
    this.reservasPasadas = const [],
    this.contextoTurnos = const [],
    this.contextoCatalogo,
  });

  /// Reservas confirmadas a futuro (RF-11, asc por fecha).
  final List<VistaReserva> reservas;

  /// Semilla del historial del portal (RF-10, arranque gratuito).
  final List<VistaReserva> reservasPasadas;

  /// Repo compartido con el portal: consultas de filtros RF-10.
  final ReservaRepo repositorio;

  /// Paciente de la lectura (RN-08).
  final String pacienteId;

  /// Contexto de nombres del portal (turnos de la agenda del mismo repo).
  final List<TurnoReservable> contextoTurnos;

  /// Catálogo del mismo repo (null ⇒ fallbacks «`#<id>`»).
  final CatalogoReserva? contextoCatalogo;

  @override
  Widget build(BuildContext context) {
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
              // Cuerpo: TODO el contenido delega en el panel (misma
              // disposición `Flexible(loose)` de la hoja original — el
              // sheet sigue midiendo por su contenido).
              Flexible(
                fit: FlexFit.loose,
                child: PanelReservas(
                  reservas: reservas,
                  reservasPasadas: reservasPasadas,
                  repositorio: repositorio,
                  pacienteId: pacienteId,
                  contextoTurnos: contextoTurnos,
                  contextoCatalogo: contextoCatalogo,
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

  void _irAReservar(BuildContext context) {
    // El router se captura antes de cerrar: tras el pop el contexto de la
    // hoja deja de estar montado (por eso la variante `En` de la fachada,
    // que navega sobre el GoRouter directo). Secuencia observable: el pop
    // cierra el sheet ⇒ la fachada apila Reservar sobre Inicio (profundidad
    // 1 en ese momento ⇒ pushNamed) ⇒ el back desde Reservar vuelve a
    // Inicio con la hoja YA cerrada.
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    abrirPantallaMovilEn(router, RutaApp.pacienteReservarOrden);
  }
}
