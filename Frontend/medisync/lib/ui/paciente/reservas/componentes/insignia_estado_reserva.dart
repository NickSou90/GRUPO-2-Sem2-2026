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
    final (fondo, texto) = switch (estado) {
      EstadoReserva.RESERVADO => (AppTheme.fondoInsigniaExito, AppTheme.exito),
      EstadoReserva.CANCELADO => (AppTheme.peligroSuave, AppTheme.peligro),
      EstadoReserva.EMITIDO => (AppTheme.primarioSuave, AppTheme.primario),
      EstadoReserva.EXPIRADO => (AppTheme.fondoControl, AppTheme.textoSecundario),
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
