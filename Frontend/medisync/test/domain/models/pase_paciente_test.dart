import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/pase_paciente.dart';

PasePaciente _pase({
  int especialidadId = 3,
  String estado = PasePaciente.habilitado,
  bool vigente = true,
  required DateTime vence,
}) => PasePaciente(
  id: 1,
  especialidadId: especialidadId,
  especialidad: 'Cardiología',
  fechaVencimiento: vence,
  estado: estado,
  vigente: vigente,
);

void main() {
  final hoy = DateTime(2026, 11, 18);

  group('PasePaciente.fromJson', () {
    test('lee el DTO del backend', () {
      final pase = PasePaciente.fromJson({
        'id': 8,
        'especialidad': {
          'id': 3,
          'nombre': 'Cardiología',
          'descripcion': null,
          'requierePase': true,
        },
        'fechaVencimiento': '2026-12-31',
        'estado': 'HABILITADO',
        'vigente': true,
        'medico': 'Ana Pérez',
      });

      expect(pase.id, 8);
      expect(pase.especialidadId, 3);
      expect(pase.especialidad, 'Cardiología');
      expect(pase.fechaVencimiento, DateTime(2026, 12, 31));
      expect(pase.medico, 'Ana Pérez');
      expect(pase.situacion, SituacionPase.vigente);
    });

    test('sin médico queda null; datos rotos son FormatException', () {
      final pase = PasePaciente.fromJson({
        'id': 8,
        'especialidad': {'id': 3, 'nombre': 'Cardiología'},
        'fechaVencimiento': '2026-12-31',
        'estado': 'CONSUMIDO',
        'vigente': false,
        'medico': null,
      });
      expect(pase.medico, isNull);
      expect(pase.situacion, SituacionPase.consumido);

      expect(
        () => PasePaciente.fromJson({'id': 8, 'estado': 'HABILITADO'}),
        throwsFormatException,
      );
    });

    test(
      'situación: HABILITADO no vigente es «Vencido»; EN_USO es «En uso»',
      () {
        expect(
          _pase(vence: hoy, vigente: false).situacion,
          SituacionPase.vencido,
        );
        expect(
          _pase(
            vence: hoy,
            estado: PasePaciente.enUso,
            vigente: false,
          ).situacion,
          SituacionPase.enUso,
        );
      },
    );
  });

  group('evaluarPaseParaReserva', () {
    AvisoPase evaluar(
      List<PasePaciente>? pases, {
      bool requiere = true,
      DateTime? fecha,
    }) => evaluarPaseParaReserva(
      requierePase: requiere,
      especialidadId: 3,
      pases: pases,
      fecha: fecha ?? hoy,
    );

    test('sin requisito de pase no mira los pases', () {
      expect(
        evaluar(null, requiere: false).estado,
        EstadoPaseReserva.noRequiere,
      );
    });

    test('sin datos de pases no afirma nada', () {
      expect(evaluar(null).estado, EstadoPaseReserva.requiereSinDatos);
    });

    test('pase habilitado que vence el día de la reserva sirve', () {
      final pase = _pase(vence: DateTime(2026, 11, 25));
      final aviso = evaluar([pase], fecha: DateTime(2026, 11, 25));
      expect(aviso.estado, EstadoPaseReserva.tienePase);
      expect(aviso.pase, same(pase));
    });

    test('pase que vence antes del día elegido no sirve', () {
      final aviso = evaluar([
        _pase(vence: DateTime(2026, 11, 20)),
      ], fecha: DateTime(2026, 11, 25));
      expect(aviso.estado, EstadoPaseReserva.venceAntes);
      expect(aviso.pase!.fechaVencimiento, DateTime(2026, 11, 20));
    });

    test('pase en uso por otra reserva', () {
      expect(
        evaluar([
          _pase(
            vence: DateTime(2026, 12, 1),
            estado: PasePaciente.enUso,
            vigente: false,
          ),
        ]).estado,
        EstadoPaseReserva.enUso,
      );
    });

    test('pases vencidos, consumidos o de otra especialidad = sin pase', () {
      expect(
        evaluar([
          _pase(vence: DateTime(2026, 11, 1), vigente: false),
          _pase(
            vence: DateTime(2026, 12, 1),
            estado: PasePaciente.consumido,
            vigente: false,
          ),
          _pase(vence: DateTime(2026, 12, 1), especialidadId: 9),
        ]).estado,
        EstadoPaseReserva.sinPase,
      );
    });
  });
}
