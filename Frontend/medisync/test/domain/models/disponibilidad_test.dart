import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/turno.dart';

/// Contrato de datos de la agenda del CU 2.2 (pantalla V2 del mock-up).
///
/// Las reglas de ARMADO de franjas (exclusión de `horaFin`, franjas pasadas,
/// RN-06 de hoy, suspensiones y cupos ocupados) viven en el algoritmo del
/// `ReservaRepoMock` — sus tests están en
/// `test/data/repositories/reserva_repo_mock_test.dart` (§6 del plan).
void main() {
  final miercoles = DateTime(2026, 10, 28); // Miércoles

  TurnoReservable turno({
    int? capacidadMaxima,
    String? nombreMedico,
    String? nombreEspecialidad,
    String? nombreConsultorio,
  }) =>
      TurnoReservable(
        id: 1,
        medicoId: 1,
        especialidadId: 1,
        consultorioId: 3,
        diaSemana: DiaSemana.MIERCOLES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
        estado: EstadoTurno.HABILITADO,
        capacidadMaxima: capacidadMaxima,
        nombreMedico: nombreMedico,
        nombreEspecialidad: nombreEspecialidad,
        nombreConsultorio: nombreConsultorio,
      );

  group('TurnoReservable', () {
    test('los nombres de presentación son opcionales (modo HTTP sin P4)', () {
      final anonimo = turno();

      expect(anonimo.nombreMedico, isNull);
      expect(anonimo.nombreEspecialidad, isNull);
      expect(anonimo.nombreConsultorio, isNull);
      expect(anonimo.capacidadMaxima, isNull);
    });

    test('trae los nombres resueltos cuando el repo los provee (modo demo)',
        () {
      final resuelto = turno(
        capacidadMaxima: 12,
        nombreMedico: 'Dr. Orlando Fernández',
        nombreEspecialidad: 'Terapia',
        nombreConsultorio: 'Consultorio 3',
      );

      expect(resuelto.nombreMedico, 'Dr. Orlando Fernández');
      expect(resuelto.nombreEspecialidad, 'Terapia');
      expect(resuelto.nombreConsultorio, 'Consultorio 3');
      expect(resuelto.capacidadMaxima, 12);
      expect(resuelto.estado, EstadoTurno.HABILITADO);
      expect(resuelto.diaSemana, DiaSemana.MIERCOLES);
    });

    test('horaInicioCorta deriva «09:00» de «09:00:00» (transporte)', () {
      expect(turno().horaInicioCorta, '09:00');

      final habilANOcho = TurnoReservable(
        id: 2,
        medicoId: 5,
        especialidadId: 2,
        consultorioId: 5,
        diaSemana: DiaSemana.JUEVES,
        horaInicio: '14:00',
        horaFin: '18:00',
        estado: EstadoTurno.HABILITADO,
      );

      expect(habilANOcho.horaInicioCorta, '14:00');
    });
  });

  group('HorarioDisponible', () {
    test('sostiene turnoId, fecha, hora «HH:mm» y número del mock', () {
      final horario = HorarioDisponible(
        turnoId: 1,
        fecha: miercoles,
        hora: '09:00',
        numero: 4,
      );

      expect(horario.turnoId, 1);
      expect(horario.fecha, miercoles);
      expect(horario.hora, '09:00');
      expect(horario.numero, 4);
    });

    test('horaTransporte traduce «HH:mm» del mock a «HH:mm:ss» del contrato '
        '(D-5/D-2: grilla con segundos en 00)', () {
      final horario = HorarioDisponible(
        turnoId: 1,
        fecha: miercoles,
        hora: '09:00',
        numero: 1,
      );

      expect(horario.horaTransporte, '09:00:00');

      // Slot a la media hora (la otra alineación de la grilla D-2).
      expect(
        HorarioDisponible(
          turnoId: 1,
          fecha: miercoles,
          hora: '10:30',
          numero: 4,
        ).horaTransporte,
        '10:30:00',
      );
    });
  });

  group('DiaDisponible + GrupoHorarios', () {
    test('agrupa horarios por consultorio y total = suma de grupos', () {
      HorarioDisponible horario(int numero) => HorarioDisponible(
            turnoId: 1,
            fecha: miercoles,
            hora: '09:00',
            numero: numero,
          );

      final dia = DiaDisponible(
        fecha: miercoles,
        grupos: [
          GrupoHorarios(
            consultorio: 'Consultorio 3',
            consultorioId: 3,
            horarios: [horario(1)],
          ),
          GrupoHorarios(
            consultorio: 'Consultorio 4',
            consultorioId: 4,
            horarios: [horario(2), horario(3)],
          ),
        ],
        total: 3,
      );

      expect(dia.grupos, hasLength(2));
      expect(dia.total, 3);
      expect(dia.grupos[0].horarios, hasLength(1));
      expect(dia.grupos[0].horarios.first.numero, 1);
      expect(dia.grupos[1].horarios.map((h) => h.numero), [2, 3]);
      expect(dia.grupos.first.consultorioId, 3);
    });

    test('el nombre de consultorio es opcional en el grupo', () {
      const grupo = GrupoHorarios(
        consultorio: null,
        consultorioId: 6,
        horarios: [],
      );

      expect(grupo.consultorio, isNull);
      expect(grupo.consultorioId, 6);
    });
  });
}
