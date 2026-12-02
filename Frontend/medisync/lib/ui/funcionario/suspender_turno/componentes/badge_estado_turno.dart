import 'package:flutter/material.dart';

import '../../../../domain/models/turno.dart';
import '../../../estilos/app_theme.dart';

/// Píldora del estado del turno (`.estado-turno` del mock-up, borde
/// redondeado `--medisync-radius-sm`).
///
/// El texto siempre es `etiqueta` del enum de transporte: «Disponible»
/// (verde de éxito sobre el fondo suave del mock) o «Suspendido
/// temporalmente» / «Suspendido permanentemente» (ámbar `#80520B` sobre
/// `#FFF5E5`, `.estado-suspension` del mock-up).
///
/// El badge «Suspensión programada» del mock NO se representa: el contrato
/// `TurnoDTO` solo trae tres estados (divergencia §7.4 del plan).
class BadgeEstadoTurno extends StatelessWidget {
  const BadgeEstadoTurno({super.key, required this.estado});

  final EstadoTurno estado;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final (fondo, frente) = switch (estado) {
      EstadoTurno.HABILITADO => (
        esquema.tertiaryContainer,
        esquema.onTertiaryContainer,
      ),
      EstadoTurno.SUSPENDIDO_TEMPORAL || EstadoTurno.SUSPENDIDO_PERMANENTE => (
        esquema.secondaryContainer,
        esquema.onSecondaryContainer,
      ),
    };

    return Container(
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm,
        vertical: AppTheme.espacioXs,
      ),
      child: Text(
        estado.etiqueta,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(fontWeight: FontWeight.w600, color: frente),
      ),
    );
  }
}
