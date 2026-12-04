// Vista-modelo mínimo de «¡Reserva Confirmada!» (CU 2.2). Sostiene el
// paquete `DatosConfirmacionReserva` que viaja como `extra` desde la V2 y
// deriva los textos del ticket del mock-up. No confiere ninguna llamada de
// red ni de repositorio: el paquete ya trae nombres resueltos.
import '../reservar_orden/reservar_orden_view_model.dart';
import '../../../l10n/idioma_app.dart';
import '../../../l10n/fechas.dart' show fechaConDia;

class ConfirmacionReservaViewModel {
  const ConfirmacionReservaViewModel(this.datos);

  /// Null → apertura sin datos (deep-link directo): la vista muestra el
  /// aviso y el botón de volver, sin crash.
  final DatosConfirmacionReserva? datos;

  /// «Código: 74924» — el id del 201 es el código del ticket.
  String? get textoCodigo => datos == null ? null : textosActuales.pacCodigo(datos!.reserva.id);

  /// «Miércoles 11 de noviembre de 2026, 10:15» — el «Día y Hora» del bloque
  /// de detalles (formatos compartidos con la V2; misma trama del resumen).
  String? get textoDiaHora {
    final datos = this.datos;
    if (datos == null) return null;
    return textosActuales.pacFechaYHora(
      fechaConDia(datos.reserva.fecha),
      datos.horaInicioTurno,
    );
  }

  /// Etiqueta del estado del contrato (RESERVADO → «Confirmada»).
  String? get textoEstado => datos?.reserva.estado.etiqueta;

  /// «Número de atención» del ticket (número del turno asignado por el backend).
  String? get textoNumero => datos?.reserva.numeroEnTurno.toString();

  /// Placeholder de presentación cuando un nombre no viaja resuelto
  /// (fase lógica): «—» institucional, sin inventar datos.
  static const String textoNoResuelto = '—';
}
