import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/reserva_paciente.dart';
import '../../../../routing/ruta_app.dart';
import '../../../estilos/app_theme.dart';
import 'inicio_paciente_movil_view.dart';

/// Abre la hoja inferior "Mis reservas" (M5.2, equivalente del modal
/// `#agenda` del mockup): lista de consultas confirmadas a futuro (asc por
/// fecha, ya filtrada por el repo), estado vacío y botón "Reservar orden"
/// en el pie → ruta de reserva. Ancho máx. `AppTheme.anchoTarjetaAuthMovil`
/// (414px), igual que la tarjeta auth del shell.
void mostrarHojaReservas(
  BuildContext context, {
  required List<ReservaPaciente> reservas,
}) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (_) => HojaReservas(reservas: reservas),
  );
}

/// Contenido de la hoja "Mis reservas".
class HojaReservas extends StatelessWidget {
  const HojaReservas({super.key, required this.reservas});

  final List<ReservaPaciente> reservas;

  void _irAReservar(BuildContext context) {
    // El router se captura antes de cerrar: tras el pop el contexto de la
    // hoja deja de estar montado.
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.goNamed(RutaApp.pacienteReservarOrden.name);
  }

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
              Flexible(
                fit: FlexFit.loose,
                child: reservas.isEmpty
                    ? estadoVacioConsultas()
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
                              child: tarjetaConsultaDe(reserva: reserva),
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
}
