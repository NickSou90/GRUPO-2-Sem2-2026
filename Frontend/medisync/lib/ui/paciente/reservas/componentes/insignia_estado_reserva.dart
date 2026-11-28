import 'package:flutter/material.dart';

import '../../../../domain/models/reserva.dart';
import '../../../estilos/app_theme.dart';

/// Badge del estado de una reserva («Confirmada»/«Cancelada»/«Emitida»,
/// `EstadoReserva.etiqueta`), 1:1 con el mockup (`bg-*-subtle`):
/// Confirmada = verde (Realizada), Cancelada = rojo, Emitida = azul de
/// marca. SOLO tokens de `AppTheme`; el pill
/// reusa `paddingInsigniaContador`, `radioInsignia` y `textoEtiquetaEstado`.
class InsigniaEstadoReserva extends StatelessWidget {
  const InsigniaEstadoReserva({super.key, required this.estado});

  final EstadoReserva estado;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final (fondo, texto) = switch (estado) {
      EstadoReserva.RESERVADO => (
        esquema.tertiaryContainer,
        esquema.onTertiaryContainer,
      ),
      EstadoReserva.CANCELADO => (
        esquema.errorContainer,
        esquema.onErrorContainer,
      ),
      EstadoReserva.EMITIDO => (
        esquema.secondaryContainer,
        esquema.onSecondaryContainer,
      ),
      EstadoReserva.EXPIRADO => (AppTheme.paleta(context).fondoControl, AppTheme.paleta(context).textoSecundario),
    };
    return Container(
      padding: AppTheme.paddingInsigniaContador,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        estado.etiqueta,
        style: AppTheme.textoEtiquetaEstado.copyWith(color: texto),
      ),
    );
  }
}
