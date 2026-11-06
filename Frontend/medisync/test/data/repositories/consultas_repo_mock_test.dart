import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/repositories/datos_demo_consultas.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';

void main() {
  // Reloj fijo: domingo 1/11/2026 a las 08:00 (el "hoy" de la demo).
  final ahoraFija = DateTime(2026, 11, 1, 8);

  // La bandera de la notificación ahora es de SESIÓN (estática del mock):
  // cada test arranca con la notificación pendiente para ser determinista
  // e independiente del orden de ejecución.
  setUp(() {
    ConsultasRepoMock.restablecerNotificacionParaTest();
  });

  ConsultaClinica consulta(
    String id, {
    String pacienteId = 'pac-01',
    DateTime? fecha,
    String? motivo,
    String? diagnostico,
    String? tratamiento,
    String? instrucciones,
  }) => ConsultaClinica(
    id: id,
    pacienteId: pacienteId,
    medico: 'Médico de $id',
    especialidad: 'Terapia',
    fecha:
        fecha ??
        DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
          10,
        ),
    motivo: motivo,
    diagnostico: diagnostico,
    tratamiento: tratamiento,
    instrucciones: instrucciones,
  );

  group('ConsultasRepoMock · semillas demo (F2)', () {
    test(
      'Entrega las 3 consultas demo, desc por fecha y remapeadas a pasadas',
      () async {
        final repo = ConsultasRepoMock(ahora: () => ahoraFija);

        final consultas = await repo.obtenerConsultasPaciente('pac-01');

        expect(consultas, hasLength(3));
        // Desc: cons-01 (7 días atrás) → cons-02 (21) → cons-03 (35).
        expect(consultas.map((c) => c.id), ['cons-01', 'cons-02', 'cons-03']);
        expect(consultas[0].fecha, DateTime(2026, 10, 25, 10, 30));
        expect(consultas[1].fecha, DateTime(2026, 10, 11, 9, 0));
        expect(consultas[2].fecha, DateTime(2026, 9, 27, 16, 0));
        // Todas son pasadas respecto al reloj del mock.
        expect(
          consultas.every((consulta) => consulta.fecha.isBefore(ahoraFija)),
          isTrue,
        );
        // Los 4 campos clínicos presentan texto para los colapsables.
        expect(consultas[0].tieneDetallesClinicos, isTrue);
        expect(consultas[0].motivo, isNotEmpty);
        expect(consultas[0].medico, 'Dr. Orlando Fernández');
        expect(consultas[1].especialidad, 'Oftalmología');
        expect(consultas[2].medico, 'Lic. Sofía Castro');
      },
    );

    test('Devuelve una lista inmutable', () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);

      final consultas = await repo.obtenerConsultasPaciente('pac-01');

      expect(() => consultas.clear(), throwsA(isA<UnsupportedError>()));
    });
  });

  test('Filtra por paciente: otro paciente no ve consultas ajenas', () async {
    final repo = ConsultasRepoMock(
      ahora: () => ahoraFija,
      semillas: [
        consulta('cons-vigente'),
        consulta('cons-ajena', pacienteId: 'otro'),
      ],
    );

    final deOtro = await repo.obtenerConsultasPaciente('otro');
    final delDemo = await repo.obtenerConsultasPaciente('pac-01');

    expect(deOtro.map((c) => c.id), ['cons-ajena']);
    expect(delDemo.map((c) => c.id), ['cons-vigente']);
    // Desconocido: vacío.
    expect(await repo.obtenerConsultasPaciente('nadie'), isEmpty);
  });

  test('Ordena desc por fecha aunque las semillas vengan desordenadas',
      () async {
    final repo = ConsultasRepoMock(
      ahora: () => ahoraFija,
      semillas: [
        consulta('segunda', fecha: DateTime(2026, 10, 5, 10)),
        consulta('tercera', fecha: DateTime(2026, 9, 5, 10)),
        consulta('primera', fecha: DateTime(2026, 10, 20, 10)),
      ],
    );

    final consultas = await repo.obtenerConsultasPaciente('pac-01');

    expect(consultas.map((c) => c.id), ['primera', 'segunda', 'tercera']);
  });

  group('ConsultasRepoMock · ítems condicionales (campos clínicos parciales)', () {
    test('Mantiene null los campos que la semilla no trae', () async {
      final repo = ConsultasRepoMock(
        ahora: () => ahoraFija,
        semillas: [
          consulta(
            'cons-parcial',
            fecha: DateTime(2026, 10, 20, 10),
            motivo: 'Solo motivo',
          ),
        ],
      );

      final consultas = await repo.obtenerConsultasPaciente('pac-01');

      expect(consultas.single.id, 'cons-parcial');
      expect(consultas.single.motivo, 'Solo motivo');
      expect(consultas.single.diagnostico, isNull);
      expect(consultas.single.tratamiento, isNull);
      expect(consultas.single.instrucciones, isNull);
    });

    test(
      'Una consulta sin ningún campo clínico queda con todos en null',
      () async {
        final repo = ConsultasRepoMock(
          ahora: () => ahoraFija,
          semillas: [consulta('cons-basica', fecha: DateTime(2026, 10, 20, 10))],
        );

        final consultas = await repo.obtenerConsultasPaciente('pac-01');

        expect(consultas.single.tieneDetallesClinicos, isFalse);
      },
    );
  });

  group('ConsultasRepoMock · notificación de nueva consulta (una sola vez)', () {
    test('Primera lectura devuelve el mensaje; la segunda ya es null',
        () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);

      final mensaje = await repo.marcarNotificacionLeida('pac-01');
      final segundaVez = await repo.marcarNotificacionLeida('pac-01');

      expect(mensaje, mensajeNotificacionDemo);
      expect(segundaVez, isNull);
    });

    test(
      'La bandera es de SESIÓN: una instancia NUEVA del mock ya no repone '
      'la alerta (I-1, camino de producción al remontar la tab)',
      () async {
        final primerRepo = ConsultasRepoMock(ahora: () => ahoraFija);
        expect(
          await primerRepo.marcarNotificacionLeida('pac-01'),
          mensajeNotificacionDemo,
        );

        // Cada re-entrada a la tab crea otra instancia: la bandera estática
        // de la clase sigue consumida.
        final segundoRepo = ConsultasRepoMock(ahora: () => ahoraFija);
        expect(
          await segundoRepo.marcarNotificacionLeida('pac-01'),
          isNull,
        );
        expect(
          await segundoRepo.marcarNotificacionLeida('pac-01'),
          isNull,
        );
      },
    );

    test('El reset para tests vuelve a habilitar la notificación', () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);
      expect(
        await repo.marcarNotificacionLeida('pac-01'),
        mensajeNotificacionDemo,
      );

      ConsultasRepoMock.restablecerNotificacionParaTest();

      expect(
        await repo.marcarNotificacionLeida('pac-01'),
        mensajeNotificacionDemo,
      );
    });

    test('El resto del mock no cambia: consultas siguen disponibles', () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);

      await repo.marcarNotificacionLeida('pac-01');

      expect(await repo.obtenerConsultasPaciente('pac-01'), hasLength(3));
    });

    test('Paciente sin consultas no dispara la alerta (estado vacío)',
        () async {
      final repo = ConsultasRepoMock(
        ahora: () => ahoraFija,
        semillas: [consulta('cons-ajena', pacienteId: 'otro')],
      );

      final mensaje = await repo.marcarNotificacionLeida('pac-01');
      final mensajesOtro = await repo.marcarNotificacionLeida('otro');

      // pac-01 no tiene consultas → sin alerta; 'otro' sí tiene (cons-ajena)
      // → su notificación es válida y solo se muestra una vez.
      expect(mensaje, isNull);
      expect(mensajesOtro, mensajeNotificacionDemo);
      expect(await repo.marcarNotificacionLeida('otro'), isNull);
    });

    test('Paciente demo con semillas vacías tampoco dispara la alerta',
        () async {
      final repo = ConsultasRepoMock(
        ahora: () => ahoraFija,
        semillas: const [],
      );

      final mensaje = await repo.marcarNotificacionLeida('pac-01');

      expect(mensaje, isNull);
    });
  });

  group('ConsultasRepoMock · detalleConsulta (RF-13 on-demand, plan '
      'Móvil 7 M1)', () {
    test('Lookup sobre la demo: el seed cons-01 con SUS datos y con HORA '
        '(traeHora true — como sus seeds, instantáneo)', () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);

      final detalle = await repo.detalleConsulta('cons-01');

      expect(detalle.id, 'cons-01');
      // La FECHA del seed demo remapeado (7 días atrás del reloj fijo),
      // con la hora del seed (10:30) — modo demo intacto (§5.2).
      expect(detalle.fecha, DateTime(2026, 10, 25, 10, 30));
      expect(detalle.traeHora, isTrue); // TAL COMO SUS SEEDS (default true)
      expect(detalle.medico, 'Dr. Orlando Fernández');
      expect(detalle.motivo, isNotEmpty);
      expect(detalle.tieneDetallesClinicos, isTrue);
    });

    test('Lookup en las SEMILLAS inyectadas (mismo criterio del listado), '
        'independiente del filtro por paciente', () async {
      final repo = ConsultasRepoMock(
        ahora: () => ahoraFija,
        semillas: [
          consulta('cons-propia', fecha: DateTime(2026, 10, 20, 10)),
          consulta('cons-ajena', pacienteId: 'otro'),
        ],
      );

      // El detalle consulta por ID A SOLAS (el listado filtra por
      // paciente; el detalle no — es la misma fuente, campo id).
      final propia = await repo.detalleConsulta('cons-propia');
      final ajena = await repo.detalleConsulta('cons-ajena');

      expect(propia.id, 'cons-propia');
      expect(propia.fecha, DateTime(2026, 10, 20, 10));
      expect(ajena.id, 'cons-ajena');
    });

    test('Not found en la fuente → ArgumentError (decisión del M1: la demo '
        'solo conoce sus seeds)', () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);

      expect(
        () => repo.detalleConsulta('id-imposible'),
        throwsArgumentError,
      );
    });

    test('Instantáneo y determinista: consultas seguidas (N) sin estado '
        '(la bandera de la alerta no lo toca y viceversa)', () async {
      final repo = ConsultasRepoMock(ahora: () => ahoraFija);

      final primero = await repo.detalleConsulta('cons-02');
      final repetido = await repo.detalleConsulta('cons-02');

      expect(repetido.id, primero.id);
      expect(repetido.fecha, primero.fecha);
      // Del otro lado: notificación y listado siguen operando igual.
      expect(
        await repo.marcarNotificacionLeida('pac-01'),
        mensajeNotificacionDemo,
      );
      expect(await repo.obtenerConsultasPaciente('pac-01'), hasLength(3));
    });
  });
}
