import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

AgendaMedica agendaDePrueba() => AgendaMedica(
  medicoId: 1,
  seleccion: SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26)),
  turnos: const [
    TurnoSemanal(
      id: 10,
      medicoId: 1,
      diaSemana: 'LUNES',
      horaInicio: '09:00',
      horaFin: '10:00',
      estado: EstadoTurno.habilitado,
    ),
    TurnoSemanal(
      id: 20,
      medicoId: 2,
      diaSemana: 'MARTES',
      horaInicio: '11:00',
      horaFin: '12:00',
      estado: EstadoTurno.habilitado,
    ),
  ],
  reservas: [
    ReservaOrden(
      id: 101,
      turnoId: 10,
      fecha: DateTime(2026, 10, 26),
      numero: 1,
      paciente: 'Paciente de prueba A',
      cedulaPaciente: '12345678',
    ),
    ReservaOrden(
      id: 102,
      turnoId: 10,
      fecha: DateTime(2026, 10, 26),
      numero: 2,
      paciente: 'Paciente de prueba B',
      cedulaPaciente: '87654321',
    ),
    ReservaOrden(
      id: 201,
      turnoId: 20,
      fecha: DateTime(2026, 10, 27),
      numero: 1,
    ),
  ],
  especialidades: const [
    Especialidad(
      id: 3,
      nombre: 'Especialidad de prueba',
      descripcion: '',
      requierePase: true,
    ),
  ],
);

Future<void> pulsar(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
