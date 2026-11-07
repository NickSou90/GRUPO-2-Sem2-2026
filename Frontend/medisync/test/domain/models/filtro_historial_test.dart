// Tests del contrato de filtros RF-10 (plan Móvil 5 §5.2): transporte
// UPPERCASE del `OrdenHistorial` y la regla `filtroHistorialActivo` de la
// hoja «Pasadas» (§6 M2: sin filtros ⇒ semilla del portal, cero HTTP).
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/filtro_historial.dart';

FiltroHistorialReservas filtros({
  int? especialidadId,
  DateTime? desde,
  DateTime? hasta,
  OrdenHistorial? orden,
}) =>
    (
      especialidadId: especialidadId,
      desde: desde,
      hasta: hasta,
      orden: orden,
    );

void main() {
  group('OrdenHistorial · transporte (F1: case-ins; enviamos UPPERCASE)', () {
    test('ascendente → ASC', () {
      expect(OrdenHistorial.ascendente.transporte, 'ASC');
    });

    test('descendente → DESC (recientes primero, default del backend)', () {
      expect(OrdenHistorial.descendente.transporte, 'DESC');
    });

    test('el transporte es SIEMPRE mayúsculas (determinista en la query)',
        () {
      for (final orden in OrdenHistorial.values) {
        expect(orden.transporte, orden.transporte.toUpperCase());
        expect(orden.transporte, isNot(orden.transporte.toLowerCase()));
      }
    });
  });

  group('filtroHistorialActivo (regla de la hoja §6 M2)', () {
    test('null ⇒ false (sin filtros ⇒ semilla del portal, cero HTTP)', () {
      expect(filtroHistorialActivo(null), isFalse);
    });

    test('record con TODOS los campos vacíos ⇒ false', () {
      expect(filtroHistorialActivo(filtros()), isFalse);
    });

    test('especialidadId seteada ⇒ true (aunque el resto esté vacío)', () {
      expect(filtroHistorialActivo(filtros(especialidadId: 3)), isTrue);
    });

    test('desde seteado ⇒ true', () {
      expect(
        filtroHistorialActivo(filtros(desde: DateTime(2026, 11, 1))),
        isTrue,
      );
    });

    test('hasta seteado ⇒ true', () {
      expect(
        filtroHistorialActivo(filtros(hasta: DateTime(2026, 11, 30))),
        isTrue,
      );
    });

    test('orden seteado ⇒ true', () {
      expect(
        filtroHistorialActivo(filtros(orden: OrdenHistorial.ascendente)),
        isTrue,
      );
    });

    test('TODOS los campos seteados ⇒ true', () {
      expect(
        filtroHistorialActivo(filtros(
          especialidadId: 3,
          desde: DateTime(2026, 11, 1),
          hasta: DateTime(2026, 11, 30),
          orden: OrdenHistorial.descendente,
        )),
        isTrue,
      );
    });
  });
}
