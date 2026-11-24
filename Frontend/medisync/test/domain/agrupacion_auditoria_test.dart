import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/agrupacion_auditoria.dart';
import 'package:medisync/domain/models/registro_auditoria.dart';

RegistroAuditoria registro(
  int id,
  DateTime fecha, {
  int? usuario,
  String? proceso,
}) => RegistroAuditoria(
  id: id,
  fecha: fecha,
  tabla: 'reserva_orden',
  operacion: OperacionAuditoria.alta,
  esSistema: usuario == null,
  usuarioId: usuario,
  procesoSistema: proceso,
);

void main() {
  test('agrupa por día (más reciente primero) y dentro por persona', () {
    final dias = agruparAuditoria([
      registro(1, DateTime(2026, 11, 19, 9), usuario: 7),
      registro(2, DateTime(2026, 11, 20, 8), usuario: 7),
      registro(3, DateTime(2026, 11, 20, 11), usuario: 8),
      registro(4, DateTime(2026, 11, 20, 10), usuario: 7),
      registro(5, DateTime(2026, 11, 20, 9), proceso: 'RECORDATORIOS'),
    ]);

    expect(dias.map((d) => d.dia), [DateTime(2026, 11, 20), DateTime(2026, 11, 19)]);
    final hoy = dias.first.personas;
    // autores por su acción más reciente del día: 8 (11:00), 7 (10:00), sistema
    expect(hoy.map((p) => p.clave), ['usuario:8', 'usuario:7', 'sistema:RECORDATORIOS']);
    // acciones de la persona de la más reciente a la más antigua
    expect(hoy[1].registros.map((r) => r.id), [4, 2]);
    expect(dias.last.personas.single.registros.single.id, 1);
  });

  test('sin registros no hay grupos', () {
    expect(agruparAuditoria(const []), isEmpty);
  });

  test('formatos del día y la hora', () {
    expect(tituloDiaAuditoria(DateTime(2026, 11, 20)), 'Viernes 20/11/2026');
    expect(horaAuditoria(DateTime(2026, 11, 20, 9, 5)), '09:05');
  });
}
