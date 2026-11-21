// Tests del HELPER público de presentación `pasadasDelHistorial`
// (plan Móvil 6 §5.2/§6 M1): segmentación F4 EXACTA (pasadas = lo que NO
// es (RESERVADO ∧ fecha ≥ hoy), orden COMO LLEGA), borde «hoy» igual que
// el comparador vigente de los `_segmentar`, nombres por contexto con/
// sin turnos + catálogo (fallbacks «`#<id>`»/«?»),
// entrada NO mutada y determinismo.
//
// Los VMs (portal `InicioPacienteMovilViewModel` y VM RF-10
// `MisReservasMovilViewModel`) ya PROTEGEN el comportamiento vía sus
// suites (inicio / mis_reservas): acá se prueba el helper DIRECTO — el
// degrading de la dedup es call-through literal y no necesita tests
// duplicados a nivel VM.
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';

/// Fechas lejanas al reloj real del test (202x): las «vencidas» y las
/// «futuras» no cambian con la fecha de corrida.
final pasadaLejana = DateTime(2020, 5, 10, 9, 30);
final pasadaCercana = DateTime(2021, 3, 2, 14, 15);
final fechaFutura = DateTime(2030, 2, 20, 8, 0);

/// Reloj del test: el comparador vigente (el literal de ambos
/// `_segmentar`) usa la fecha LOCAL SIN HORA (medianoche) — los casos de
/// borde se arman RELATIVOS a ese reloj para no depender del día de
/// corrida.
final ahora = DateTime.now();
final hoyMedianoche = DateTime(ahora.year, ahora.month, ahora.day);

/// `Reserva` de prueba (shape D-5: solo ids + fecha + estado; los
/// NOMBRES no viajan — se resuelven POR CONTEXTO del turno/catálogo).
Reserva reserva(
  int id,
  DateTime fecha,
  EstadoReserva estado, {
  int turnoId = 1,
}) =>
    Reserva(
      id: id,
      turnoId: turnoId,
      fecha: fecha,
      numeroEnTurno: 1,
      estado: estado,
      especialidadId: 3,
    );

/// Turno de contexto demo-shaped (CON nombres — el wizard M1.4 los trae).
const turnoNombres = TurnoReservable(
  id: 1,
  medicoId: 1,
  especialidadId: 3,
  consultorioId: 5,
  diaSemana: DiaSemana.MIERCOLES,
  horaInicio: '09:00:00',
  horaFin: '12:00:00',
  estado: EstadoTurno.HABILITADO,
  capacidadMaxima: 12,
  nombreMedico: 'Dr. Orlando Fernández',
  nombreEspecialidad: 'Terapia',
  nombreConsultorio: 'Consultorio 5',
);

/// Catálogo de contexto (nombres por id — igual que el portal, F3).
const catalogoDemo = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(id: 3, nombre: 'Cardiología', requierePase: true),
  ],
  consultorios: [],
);

/// Ids (comparaciones de orden sin depender de la igualdad estructural de
/// `VistaReserva` — mismo criterio de las suites de los VMs).
List<int> ids(List<VistaReserva> lista) =>
    lista.map((vista) => vista.reserva.id).toList();

/// Ids de una lista de `Reserva` cruda (para comparar entradas).
List<int> idsDeReservas(List<Reserva> lista) =>
    lista.map((reserva) => reserva.id).toList();

void main() {
  group('segmentación F4 exacta: quién ES «pasada»', () {
    test('RESERVADO a futuro (fecha > hoy): FUERA (es «próxima», RF-11)',
        () {
      final h = pasadasDelHistorial(
        historial: [reserva(11, fechaFutura, EstadoReserva.RESERVADO)],
      );
      expect(ids(h), isEmpty);
    });

    test('RESERVADO VENCIDO (fecha < hoy): ADENTRO', () {
      final h = pasadasDelHistorial(
        historial: [reserva(10, pasadaCercana, EstadoReserva.RESERVADO)],
      );
      expect(ids(h), [10]);
    });

    test('CANCELADO: ADENTRO (haya pasado o sea a futuro — la regla la '
        'fija el comparador de los dos `_segmentar`)', () {
      final h = pasadasDelHistorial(historial: [
        reserva(9, fechaFutura, EstadoReserva.CANCELADO),
        reserva(5, pasadaLejana, EstadoReserva.CANCELADO),
      ]);
      expect(ids(h), [9, 5]);
    });

    test('EMITIDO: ADENTRO (haya pasado o sea a futuro)', () {
      final h = pasadasDelHistorial(historial: [
        reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
        reserva(4, fechaFutura, EstadoReserva.EMITIDO),
      ]);
      expect(ids(h), [8, 4]);
    });

    test('mezcla completa: SOLO sale el RESERVADO futuro; el resto queda',
        () {
      final h = pasadasDelHistorial(historial: [
        reserva(11, fechaFutura, EstadoReserva.RESERVADO),
        reserva(10, pasadaCercana, EstadoReserva.RESERVADO),
        reserva(9, fechaFutura, EstadoReserva.CANCELADO),
        reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
        reserva(5, pasadaLejana, EstadoReserva.CANCELADO),
      ]);
      expect(ids(h), [10, 9, 8, 5]);
    });

    test('lista VACÍA: salida vacía (sin inventar)', () {
      expect(pasadasDelHistorial(historial: const []), isEmpty);
    });
  });

  group('borde «hoy» (igual que el comparador vigente: fecha SIN hora)',
      () {
    test(
        'RESERVADO de HOY (fecha == medianoche, «sin hora»): FUERA — la '
        'regla la fija el `_segmentar` vigente (`isBefore(hoySolo)` es '
        'false ⇒ no es «vencida» ⇒ es «próxima»)',
        () {
      final h = pasadasDelHistorial(
        historial: [reserva(12, hoyMedianoche, EstadoReserva.RESERVADO)],
      );
      expect(ids(h), isEmpty);
    });

    test(
        'RESERVADO de HOY CON hora (medianoche + minutos): FUERA igual — '
        'al comparador SOLO le importa la FECHA (truncada a medianoche)',
        () {
      final hoyConHora = hoyMedianoche.add(const Duration(minutes: 47));
      final h = pasadasDelHistorial(
        historial: [reserva(13, hoyConHora, EstadoReserva.RESERVADO)],
      );
      expect(ids(h), isEmpty);
    });

    test('lo que cayó ANTES de hoyMedianoche (ayer, aunque 23:59): ADENTRO',
        () {
      final ayerTarde = hoyMedianoche.subtract(const Duration(minutes: 1));
      final h = pasadasDelHistorial(historial: [
        reserva(6, ayerTarde, EstadoReserva.RESERVADO),
        reserva(5, ayerTarde, EstadoReserva.CANCELADO),
      ]);
      expect(ids(h), [6, 5]);
    });

    test('el borde es SOLO del estado RESERVADO: CANCELADO/EMITIDO de hoy '
        'quedan', () {
      final h = pasadasDelHistorial(historial: [
        reserva(14, hoyMedianoche, EstadoReserva.CANCELADO),
        reserva(
          15,
          hoyMedianoche.add(const Duration(hours: 3)),
          EstadoReserva.EMITIDO,
        ),
      ]);
      expect(ids(h), [14, 15]);
    });
  });

  group('orden COMO LLEGA (sin re-sort — §5.2)', () {
    test('historial mezclado sale en el orden ENTREGADO (la segmentación '
        'no reordena: asc/desc ya lo aplicó el servidor/mock)', () {
      // Entregado deliberadamente MEZCLADO por fecha y estado.
      final h = pasadasDelHistorial(historial: [
        reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
        reserva(11, fechaFutura, EstadoReserva.RESERVADO), // sale
        reserva(6, pasadaCercana, EstadoReserva.RESERVADO),
        reserva(5, pasadaLejana, EstadoReserva.CANCELADO),
      ]);
      expect(ids(h), [8, 6, 5]);
    });
  });

  group('mapeo a `VistaReserva` por contexto', () {
    test('con turno CON nombres (demo-shaped): especialidad/médico/'
        'consultorio resueltos POR CONTEXTO — nada hardcodeado', () {
      final h = pasadasDelHistorial(
        historial: [reserva(8, pasadaLejana, EstadoReserva.EMITIDO)],
        turnos: const [turnoNombres],
        catalogo: catalogoDemo,
      );
      final vista = h.single;
      expect(vista.reserva.id, 8);
      expect(vista.turnoReservado, isNotNull); // por turnoId == 1
      expect(vista.especialidad, 'Terapia'); // nombre del turno
      expect(vista.medico, 'Dr. Orlando Fernández');
      expect(vista.consultorio, 'Consultorio 5');
      expect(vista.etiquetaEstado, 'Emitida');
    });

    test('turno HTTP-shaped (ids sin nombres): el catálogo da la única '
        'especialidad que TIENE; el resto cae a «`#<id>`»/«?»', () {
      const turnoSinNombres = TurnoReservable(
        id: 2,
        medicoId: 7,
        especialidadId: 9,
        consultorioId: 4,
        diaSemana: DiaSemana.MIERCOLES,
        horaInicio: '09:00:00',
        horaFin: '18:00:00',
        estado: EstadoTurno.HABILITADO,
      );
      final h = pasadasDelHistorial(
        historial: [
          Reserva(
            id: 8,
            turnoId: 2,
            fecha: pasadaLejana,
            numeroEnTurno: 4,
            estado: EstadoReserva.EMITIDO,
            medicoId: 7,
            especialidadId: 9,
          ),
        ],
        turnos: const [turnoSinNombres],
        catalogo: catalogoDemo,
      );
      final vista = h.single;
      // El turno resuelve IDS pero sin NOMBRES: en `especialidad` la
      // cadena sale del turno, así que el fallback usa SU id (9); el 9 no
      // está en el catálogo (solo tiene el 3) ⇒ «Especialidad #9».
      expect(vista.especialidad, 'Especialidad #9');
      // Consultorio: catálogo no trae consultorios ⇒ «Consultorio <id>».
      expect(vista.consultorio, 'Consultorio 4');
      // Médico: el catálogo jamás brinda médico ⇒ «Médico #<id>».
      expect(vista.medico, 'Médico #7');
    });

    test('sin contexto (turnos/catálogo default vacíos): fallbacks '
        '«`#<id>`» y «?» tal como los resuelve `VistaReserva`', () {
      final h = pasadasDelHistorial(
        historial: [
          Reserva(
            id: 8,
            turnoId: 99,
            fecha: pasadaLejana,
            numeroEnTurno: 2,
            estado: EstadoReserva.CANCELADO,
            especialidadId: 3,
          ),
        ],
      );
      final vista = h.single;
      expect(vista.especialidad, 'Especialidad #3');
      expect(vista.medico, 'Médico #?');
      expect(vista.consultorio, 'Consultorio ?');
      expect(vista.codigo, 'MS-8');
      expect(vista.etiquetaEstado, 'Cancelada'); // por ESTADO real
    });

    test('el contexto VIAJA en cada vista construida (turnos/catálogo)',
        () {
      const turnos = [turnoNombres];
      final h = pasadasDelHistorial(
        historial: [
          reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
          reserva(5, pasadaCercana, EstadoReserva.CANCELADO),
        ],
        turnos: turnos,
        catalogo: catalogoDemo,
      );
      expect(h, hasLength(2));
      for (final vista in h) {
        expect(vista.catalogo, same(catalogoDemo));
        expect(vista.turnos, same(turnos));
      }
    });
  });

  group('sin mutación de entradas + determinismo', () {
    test('NO muta el historial ni los turnos de entrada (orden y largo '
        'intactos)', () {
      final historial = [
        reserva(8, pasadaLejana, EstadoReserva.EMITIDO, turnoId: 99),
        reserva(11, fechaFutura, EstadoReserva.RESERVADO),
        reserva(5, pasadaCercana, EstadoReserva.CANCELADO),
      ];
      const turnos = [
        TurnoReservable(
          id: 99,
          medicoId: 9,
          especialidadId: 3,
          consultorioId: 5,
          diaSemana: DiaSemana.MIERCOLES,
          horaInicio: '14:00:00',
          horaFin: '17:00:00',
          estado: EstadoTurno.HABILITADO,
          nombreMedico: 'Dra. Elena Vignolo',
          nombreEspecialidad: 'Cardiología',
          nombreConsultorio: 'Consultorio 5',
        ),
      ];
      final idsAntes = idsDeReservas(historial);

      final h1 = pasadasDelHistorial(
        historial: historial,
        turnos: turnos,
        catalogo: catalogoDemo,
      );

      expect(idsDeReservas(historial), idsAntes, reason: 'historial intacto');
      expect(historial.length, 3);
      expect(turnos.length, 1);

      // La salida es consistente con la entrada SIN haberla tocado.
      expect(ids(h1), [8, 5]);
      expect(h1.first.especialidad, 'Cardiología'); // nombre del turno 99
    });

    test('determinismo: DOS llamadas con la misma entrada devuelven la '
        'MISMA salida (ids y nombres)', () {
      final historial = [
        reserva(11, fechaFutura, EstadoReserva.RESERVADO),
        reserva(10, pasadaCercana, EstadoReserva.RESERVADO),
        reserva(9, fechaFutura, EstadoReserva.CANCELADO),
        reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
      ];
      final h1 = pasadasDelHistorial(
        historial: historial,
        turnos: const [turnoNombres],
        catalogo: catalogoDemo,
      );
      final h2 = pasadasDelHistorial(
        historial: historial,
        turnos: const [turnoNombres],
        catalogo: catalogoDemo,
      );

      expect(ids(h2), ids(h1));
      for (var i = 0; i < h1.length; i++) {
        expect(h2[i].especialidad, h1[i].especialidad);
        expect(h2[i].medico, h1[i].medico);
        expect(h2[i].consultorio, h1[i].consultorio);
        expect(h2[i].etiquetaEstado, h1[i].etiquetaEstado);
      }
    });
  });

  test('Nombres del detalle de la reserva: sin turno de contexto no caen a '
      '«Consultorio ?» / «Especialidad #<id>»', () {
    final vista = VistaReserva(
      Reserva(
        id: 5,
        turnoId: 999, // turno ya no habilitado: no está en el contexto
        fecha: DateTime(2026, 10, 1, 9),
        numeroEnTurno: 2,
        estado: EstadoReserva.EMITIDO,
        especialidadId: 77,
        nombreEspecialidad: 'Dermatología',
        nombreConsultorio: 'Consultorio 4',
      ),
    );

    expect(vista.especialidad, 'Dermatología');
    expect(vista.consultorio, 'Consultorio 4');
  });
}
