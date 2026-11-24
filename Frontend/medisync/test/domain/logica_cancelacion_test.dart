import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/logica_cancelacion.dart';
import 'package:medisync/domain/models/reserva.dart';

void main() {
  final ahora = DateTime(2026, 11, 2, 10);

  Reserva reservaEn(DateTime fecha, EstadoReserva estado) => Reserva(
        id: 1,
        turnoId: 1,
        fecha: fecha,
        numeroEnTurno: 1,
        estado: estado,
      );

  test('una reserva EXPIRADO no se puede cancelar (motivo del backend)', () {
    final resultado = evaluarCancelacion(
      reservaEn(DateTime(2026, 11, 1), EstadoReserva.EXPIRADO),
      ahora: ahora,
    );

    expect(resultado.permitida, isFalse);
    expect(resultado.motivo, motivoCancelarExpirada);
  });

  test('una reserva RESERVADO con 48 h o más de antelación se puede cancelar',
      () {
    final resultado = evaluarCancelacion(
      reservaEn(DateTime(2026, 11, 5), EstadoReserva.RESERVADO),
      ahora: ahora,
    );

    expect(resultado.permitida, isTrue);
  });
}
