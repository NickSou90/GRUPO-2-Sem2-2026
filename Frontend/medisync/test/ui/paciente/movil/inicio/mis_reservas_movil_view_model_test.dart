// Tests del VM móvil RF-10 (plan Móvil 5 §6 M2, firma §5.3): semilla del
// portal sin filtros (cero HTTP), consulta única con los parámetros
// pedidos, duplicado reconsulta, error F5 (banner + lista previa intacta),
// limpiar sin consulta, reintento con filtros vigentes, segmentación
// exacta a F4, opciones del dropdown por contexto del catálogo, guard de
// ÉPOCA contra consultas en vuelo y record vacío ⇒ `filtros` null (H3).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:medisync/ui/paciente/movil/inicio/mis_reservas_movil_view_model.dart';

/// Fechas lejanas al reloj real del test (202x): las «vencidas» y las
/// «próximas» no cambian con la fecha de corrida.
final pasadaLejana = DateTime(2020, 5, 10);
final pasadaCercana = DateTime(2021, 3, 2);
final pasadaMedia = DateTime(2020, 9, 18);
final fechaFutura = DateTime(2030, 2, 20);

const especialidadDemo = 3;

/// Repo falso con CONTADOR (§6 M2): solo `historialReservasPaciente` tiene
/// lógica — anota cada llamada (paciente + filtros), devuelve la lista
/// armada o lanza el `ApiError` fijado. Las demás firmas D-5 jamás las
/// toca el modo SEMILLA del VM (acá no hay catálogo/turnos/wizard); el
/// modo AUTÓNOMO (ETA 2) SÍ usa las tres de lectura, con contadores y
/// fijaciones propias (resultado/catálogo/turnos).
class _RepoFalso implements ReservaRepo {
  _RepoFalso({
    this.resultado = const <Reserva>[],
    this.pendiente,
    this.resultadoObtener = const <Reserva>[],
    this.pendienteObtener,
    this.turnos = const <TurnoReservable>[],
  });

  /// Lista a devolver (armada a mano por cada caso).
  List<Reserva> resultado;

  /// Si no es null, la PRÓXIMA consulta lanza tal cual (RNF-09).
  ApiError? rechazo;

  /// Si no es null, la consulta devuelve este futuro (para probar el
  /// `cargando` en pleno vuelo).
  Completer<List<Reserva>>? pendiente;

  // ---- Modo autónomo (ETA 2): lectura inicial del repo ----

  /// Lista del `obtenerReservasPaciente` (la ÚNICA consulta del montaje).
  List<Reserva> resultadoObtener;

  /// Si no es null, el montaje lanza tal cual (banner + reintentar).
  ApiError? rechazoObtener;

  /// Si no es null, el `obtenerReservasPaciente` del montaje devuelve este
  /// futuro (guard de época del montaje en pleno vuelo).
  Completer<List<Reserva>>? pendienteObtener;

  /// Catálogo de contexto de nombres (accesorio del montaje).
  CatalogoReserva catalogo = catalogoDemo;

  /// Turnos de contexto de nombres (accesorio del montaje).
  List<TurnoReservable> turnos;

  int llamadas = 0;
  int llamadasObtener = 0;
  int llamadasCatalogo = 0;
  int llamadasTurnos = 0;
  String? ultimoPacienteId;
  FiltroHistorialReservas? ultimosFiltros;

  /// RF-09 (contrato actualizado): estos fakes NO ejercitan la
  /// cancelación; una llamada real rompe el test a propósito.
  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) async {
    throw UnimplementedError('RF-09 no se ejercita en estos tests');
  }

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) {
    llamadas++;
    ultimoPacienteId = pacienteId;
    ultimosFiltros = filtros;
    final rechazoFijado = rechazo;
    if (rechazoFijado != null) throw rechazoFijado;
    final futuro = pendiente;
    if (futuro != null) return futuro.future;
    return Future.value(resultado);
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() {
    llamadasCatalogo++;
    final rechazoFijado = rechazoObtener;
    if (rechazoFijado != null) throw rechazoFijado;
    return Future.value(catalogo);
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() {
    llamadasTurnos++;
    return Future.value(turnos);
  }

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) {
    llamadasObtener++;
    ultimoPacienteId = pacienteId;
    final rechazoFijado = rechazoObtener;
    if (rechazoFijado != null) throw rechazoFijado;
    final futuro = pendienteObtener;
    if (futuro != null) return futuro.future;
    return Future.value(resultadoObtener);
  }

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) async => {
    for (final turno in turnos) turno.id: await horariosDeTurno(turno),
  };

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) =>
      throw UnimplementedError('el VM RF-10 no toca la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      throw UnimplementedError('el VM RF-10 no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('el VM RF-10 no pide datos del paciente');
}

/// `Reserva` de prueba: id + fecha + estado (turno/especialidad fijos).
Reserva reserva(int id, DateTime fecha, EstadoReserva estado) => Reserva(
      id: id,
      turnoId: 1,
      fecha: fecha,
      numeroEnTurno: 1,
      estado: estado,
      especialidadId: especialidadDemo,
    );

/// El historial COMPLETO de la prueba (mezcla de todos los casos de la
/// segmentación F4): un RESERVADO a futuro (es «próxima» — sale), dos
/// RESERVADO vencidas, dos CANCELADAS futuras, una CANCELADA vencida y
/// una EMITIDA pasada — tal como lo ENTREGA el repo (orden irrelevante).
final historialCompleto = [
  reserva(11, fechaFutura, EstadoReserva.RESERVADO),
  reserva(10, pasadaCercana, EstadoReserva.RESERVADO),
  reserva(9, fechaFutura, EstadoReserva.CANCELADO),
  reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
  reserva(7, fechaFutura, EstadoReserva.CANCELADO),
  reserva(6, pasadaMedia, EstadoReserva.RESERVADO),
  reserva(5, pasadaLejana, EstadoReserva.CANCELADO),
];

/// Ids de la lista de vistas (comparaciones de estado/orden sin depender
/// de la igualdad de objetos `VistaReserva`).
List<int> ids(List<VistaReserva> lista) =>
    lista.map((vista) => vista.reserva.id).toList();

/// Catálogo de contexto (dropdown + nombres, regla 1 AGENTS.md).
const catalogoDemo = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(id: especialidadDemo, nombre: 'Cardiología', requierePase: false),
    ReferenciaEspecialidad(id: 9, nombre: 'Oftalmología', requierePase: true),
  ],
  consultorios: [],
);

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

MisReservasMovilViewModel _vm(
  _RepoFalso repo, {
  List<VistaReserva>? semilla,
  CatalogoReserva? catalogo,
}) =>
    MisReservasMovilViewModel(
      repositorio: repo,
      pacienteId: 'pac-01',
      semillaPasadas: semilla ?? const [],
      contextoTurnos: const [],
      contextoCatalogo: catalogo,
    );

void main() {
  group('construcción sin filtros (§6 M2: semilla del portal, cero HTTP)', () {
    test('cero llamadas al repo y pasadas = semilla desc sin consultar', () {
      final repo = _RepoFalso();
      // Semilla DESORDENADA a propósito: la presentación desc es del VM,
      // idéntica a la del portal (F4) — y NO es una lectura del repo.
      final sut = _vm(
        repo,
        semilla: [
          VistaReserva(reserva(10, pasadaCercana, EstadoReserva.CANCELADO)),
          VistaReserva(reserva(6, pasadaMedia, EstadoReserva.RESERVADO)),
          VistaReserva(reserva(8, pasadaLejana, EstadoReserva.EMITIDO)),
        ],
      );

      expect(repo.llamadas, 0); // abrir la hoja es GRATUITO (§7.2)
      expect(ids(sut.pasadas), [10, 6, 8]); // desc por fecha
      expect(sut.filtros, isNull);
      expect(sut.hayFiltrosActivos, isFalse);
      expect(sut.cargando, isFalse);
      expect(sut.error, isNull);
    });
  });

  group('aplicarFiltros ⇒ ÚNICA consulta con ESOS parámetros', () {
    test(
      'especialidad/fechas/orden viajan tal cual; el orden es el que '
      'ENTREGA el repo (SIN re-sort)',
      () async {
        final filtrosPedidos = filtros(
          especialidadId: especialidadDemo,
          desde: DateTime(2020, 1, 1),
          hasta: DateTime(2021, 12, 31),
          orden: OrdenHistorial.ascendente,
        );
        // El repo ENTREGA asc (antiguas primero, como pidió la query):
        // el VM debe PRESERVAR ese orden — segmentar no reordena.
        final repo = _RepoFalso(
          resultado: [
            reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
            reserva(6, pasadaMedia, EstadoReserva.RESERVADO),
            reserva(10, pasadaCercana, EstadoReserva.CANCELADO),
          ],
        );
        final sut = _vm(repo, catalogo: catalogoDemo);

        await sut.aplicarFiltros(filtrosPedidos);

        expect(repo.llamadas, 1);
        expect(repo.ultimoPacienteId, 'pac-01');
        expect(repo.ultimosFiltros, filtrosPedidos); // igualdad estructural
        expect(sut.filtros, filtrosPedidos);
        expect(sut.hayFiltrosActivos, isTrue);
        expect(sut.cargando, isFalse);
        // «Más antiguas primero» tal como LLEGÓ del repo (asc, sin re-sort).
        expect(ids(sut.pasadas), [8, 6, 10]);
      },
    );

    test('cargando solo mientras vuela la consulta (Completer pendiente)',
        () async {
      final marcaCuandoLlega = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        resultado: historialCompleto,
        pendiente: marcaCuandoLlega,
      );
      final sut = _vm(repo);

      final consulta = sut.aplicarFiltros(
        filtros(especialidadId: especialidadDemo),
      );
      expect(sut.cargando, isTrue, reason: 'en pleno vuelo');
      expect(sut.error, isNull);

      marcaCuandoLlega.complete(historialCompleto);
      await consulta;
      expect(sut.cargando, isFalse);
    });
  });

  group('aplicarFiltros duplicado ⇒ vuelve a consultar', () {
    test('mismos filtros re-consultan; filtros nuevos van con SU query',
        () async {
      final mismos = filtros(orden: OrdenHistorial.descendente);
      final otros = filtros(especialidadId: 9);
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);

      await sut.aplicarFiltros(mismos);
      await sut.aplicarFiltros(mismos); // duplicado: NO se cachea
      expect(repo.llamadas, 2);
      expect(repo.ultimosFiltros, mismos);

      await sut.aplicarFiltros(otros); // los filtros pueden cambiar
      expect(repo.llamadas, 3);
      expect(repo.ultimosFiltros, otros);
      expect(sut.filtros, otros);
    });
  });

  group('error al consultar (F5: banner + lista previa INTACTA)', () {
    test('error = mensajeDeBackend tal cual; la lista NO se descarta',
        () async {
      final buenosPasados = [
        reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
        reserva(10, pasadaCercana, EstadoReserva.CANCELADO),
      ];
      final repo = _RepoFalso(resultado: buenosPasados);
      final sut = _vm(repo);

      // Primera consulta exitosa: hay una lista vigente que mostrar.
      await sut.aplicarFiltros(filtros(orden: OrdenHistorial.descendente));
      expect(ids(sut.pasadas), [8, 10]);

      // Segunda consulta que FALLA (401, como de sesión expirada).
      const expirada = ErrorSesion('Tu sesión expiró. Ingresá de nuevo.', 401);
      repo
        ..rechazo = expirada
        ..resultado = [reserva(99, fechaFutura, EstadoReserva.RESERVADO)];
      await sut.aplicarFiltros(filtros(especialidadId: 9));

      expect(sut.error, 'Tu sesión expiró. Ingresá de nuevo.');
      // La lista previa queda COMO estaba (no el resultado nuevo).
      expect(ids(sut.pasadas), [8, 10]);
      // Los filtros quedan vigentes (el reintento los reusa).
      expect(sut.hayFiltrosActivos, isTrue);
      expect(repo.llamadas, 2);
      expect(sut.cargando, isFalse);
    });

    test('reintento tras error exitoso: banner a null y lista nueva', () async {
      final repo = _RepoFalso(resultado: historialCompleto)
        ..rechazo = const ErrorServidor();
      final sut = _vm(repo);
      final pedidos = filtros(orden: OrdenHistorial.ascendente);

      await sut.aplicarFiltros(pedidos);
      expect(repo.llamadas, 1);
      expect(sut.error, 'Ocurrió un problema del servidor.');

      repo
        ..rechazo = null
        ..resultado = [reserva(8, pasadaLejana, EstadoReserva.EMITIDO)];
      await sut.reintentar(); // MISMA query que falló

      expect(repo.llamadas, 2);
      expect(repo.ultimosFiltros, pedidos);
      expect(sut.error, isNull);
      expect(ids(sut.pasadas), [8]);
    });
  });

  group('limpiarFiltros ⇒ semilla SIN consulta', () {
    test('regresa a la semilla desc, filtros null, cero HTTP extra', () async {
      final semilla = [
        VistaReserva(reserva(10, pasadaCercana, EstadoReserva.CANCELADO)),
        VistaReserva(reserva(8, pasadaLejana, EstadoReserva.EMITIDO)),
      ];
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo, semilla: semilla, catalogo: catalogoDemo);

      await sut.aplicarFiltros(
        filtros(
          especialidadId: especialidadDemo,
          orden: OrdenHistorial.descendente,
        ),
      );
      expect(repo.llamadas, 1);
      // El resultado filtrado NO es la semilla (probarlo hace que «limpiar»
      // devolviendo la semilla sea una afirmación con dientes).
      expect(ids(sut.pasadas), isNot([10, 8]));

      await sut.limpiarFiltros();

      expect(repo.llamadas, 1); // NINGUNA consulta extra
      expect(sut.filtros, isNull);
      expect(sut.hayFiltrosActivos, isFalse);
      expect(ids(sut.pasadas), [10, 8]); // semilla desc devuelta
      expect(sut.cargando, isFalse);
      expect(sut.error, isNull);
    });
  });

  group('guard de ÉPOCA (H1): consultas en vuelo huérfanas se descartan', () {
    test(
      'dos aplicarFiltros consecutivos: la respuesta LENTA de la primera '
      'llega después ⇒ el estado final es el de la SEGUNDA consulta',
      () async {
        final lenta1 = Completer<List<Reserva>>();
        final rapida2 = Completer<List<Reserva>>();
        // La consulta 1 captura `pendiente` al ser invocada; reasignarlo
        // ANTES de la segunda llamada le entrega SU completer exclusivo.
        final repo = _RepoFalso(pendiente: lenta1);
        final sut = _vm(repo, catalogo: catalogoDemo);
        final filtros1 = filtros(especialidadId: especialidadDemo);
        final filtros2 = filtros(especialidadId: 9);

        final consulta1 = sut.aplicarFiltros(filtros1);
        expect(sut.cargando, isTrue, reason: 'la primera está en vuelo');

        repo.pendiente = rapida2;
        final consulta2 = sut.aplicarFiltros(filtros2);
        expect(sut.cargando, isTrue, reason: 'la segunda también');

        // La SEGUNDA resuelve primero con SU resultado.
        final resultado2 = [
          reserva(5, pasadaLejana, EstadoReserva.CANCELADO),
          reserva(9, fechaFutura, EstadoReserva.CANCELADO),
        ];
        rapida2.complete(resultado2);
        await consulta2;
        expect(ids(sut.pasadas), [5, 9]);
        expect(sut.filtros, filtros2);
        expect(repo.ultimosFiltros, filtros2);
        expect(sut.cargando, isFalse);

        // La PRIMERA (epoch abandonada) resuelve TARDE con otro resultado:
        // hay que descartarla ENTERA — sin resultado, sin estado fantasma.
        final resultadoTardio1 = [
          reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
          reserva(10, pasadaCercana, EstadoReserva.RESERVADO),
          reserva(6, pasadaMedia, EstadoReserva.RESERVADO),
        ];
        lenta1.complete(resultadoTardio1);
        await consulta1;

        expect(ids(sut.pasadas), [5, 9], reason: 'gana la SEGUNDA consulta');
        expect(sut.filtros, filtros2);
        expect(sut.hayFiltrosActivos, isTrue);
        expect(repo.ultimosFiltros, filtros2); // la última fue la 2ª
        expect(sut.cargando, isFalse, reason: 'ningún spinner fantasma');
        expect(sut.error, isNull);
      },
    );

    test(
      'limpiarFiltros DURANTE la consulta en vuelo: al resolver la '
      'respuesta NO pisa la semilla',
      () async {
        final lenta = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendiente: lenta);
        final semilla = [
          VistaReserva(reserva(10, pasadaCercana, EstadoReserva.CANCELADO)),
          VistaReserva(reserva(8, pasadaLejana, EstadoReserva.EMITIDO)),
        ];
        final sut = _vm(repo, semilla: semilla);

        final consulta = sut.aplicarFiltros(
          filtros(especialidadId: especialidadDemo),
        );
        expect(sut.cargando, isTrue);

        await sut.limpiarFiltros();
        expect(sut.filtros, isNull);
        expect(sut.hayFiltrosActivos, isFalse);
        expect(sut.cargando, isFalse);
        expect(ids(sut.pasadas), [10, 8]); // semilla restaurada YA

        // La consulta huérfana resuelve TARDE con otro resultado: no debe
        // pisar la semilla ni activar estados (cargando desde finally).
        lenta.complete([reserva(6, pasadaMedia, EstadoReserva.RESERVADO)]);
        await consulta;

        expect(ids(sut.pasadas), [10, 8], reason: 'semilla intacta');
        expect(sut.filtros, isNull);
        expect(sut.hayFiltrosActivos, isFalse);
        expect(sut.cargando, isFalse);
        expect(sut.error, isNull);
      },
    );

    test(
      'limpiarFiltros DURANTE consulta que FALLA en vuelo: ni banner '
      '(error hueco de una query abandonada)',
      () async {
        final lenta = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendiente: lenta);
        final sut = _vm(repo);

        final consulta = sut.aplicarFiltros(
          filtros(orden: OrdenHistorial.descendente),
        );
        expect(sut.cargando, isTrue);

        await sut.limpiarFiltros();

        // La huérfana FALLA tarde (RNF-09): con la guard NO se asimila —
        // sin banner sobre un estado limpio que ya no le corresponde.
        lenta.completeError(const ErrorServidor());
        await consulta;

        expect(sut.error, isNull);
        expect(sut.filtros, isNull);
        expect(sut.cargando, isFalse);
        expect(sut.hayFiltrosActivos, isFalse);
      },
    );
  });

  group('record vacío ⇒ sin filtros (invariante §5.3: null ⇒ semilla)', () {
    test('aplicar record sin campos: filtros null, semilla, cero HTTP',
        () async {
      final semilla = [
        VistaReserva(reserva(10, pasadaCercana, EstadoReserva.CANCELADO)),
        VistaReserva(reserva(8, pasadaLejana, EstadoReserva.EMITIDO)),
      ];
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo, semilla: semilla, catalogo: catalogoDemo);

      await sut.aplicarFiltros(filtros());

      expect(repo.llamadas, 0); // sin activos: NINGUNA consulta
      // Invariante §5.3: el getter expone `null`, NO un record vacío.
      expect(sut.filtros, isNull);
      expect(sut.hayFiltrosActivos, isFalse);
      expect(ids(sut.pasadas), [10, 8]); // semilla desc
      expect(sut.cargando, isFalse);
      expect(sut.error, isNull);
    });

    test('tras filtros activos, aplicar record vacío vuelve a null+semilla',
        () async {
      final semilla = [
        VistaReserva(reserva(8, pasadaLejana, EstadoReserva.EMITIDO)),
        VistaReserva(reserva(10, pasadaCercana, EstadoReserva.CANCELADO)),
      ];
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo, semilla: semilla, catalogo: catalogoDemo);

      await sut.aplicarFiltros(filtros(especialidadId: especialidadDemo));
      expect(repo.llamadas, 1);
      expect(ids(sut.pasadas), isNot(ids(semilla)));

      // Record «vacío» (todo null): el usuario apagó cada campo de a uno.
      await sut.aplicarFiltros(filtros());

      expect(repo.llamadas, 1); // como limpiar: SIN consulta extra
      // Invariante §5.3: null — el record vacío NO queda filtrado vigente.
      expect(sut.filtros, isNull);
      expect(sut.hayFiltrosActivos, isFalse);
      expect(ids(sut.pasadas), [10, 8]); // semilla desc devuelta
      expect(sut.cargando, isFalse);
      expect(sut.error, isNull);
    });
  });

  group('reintentar sin error previo y con filtros', () {
    test('reconsulta con los filtros VIGENTES (misma query)', () async {
      final pedidos = filtros(
        especialidadId: especialidadDemo,
        orden: OrdenHistorial.ascendente,
      );
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);

      await sut.aplicarFiltros(pedidos);
      expect(repo.llamadas, 1);
      final idsTrasFiltros = ids(sut.pasadas);

      await sut.reintentar();
      expect(repo.llamadas, 2);
      expect(repo.ultimosFiltros, pedidos);
      expect(ids(sut.pasadas), idsTrasFiltros);
      expect(sut.cargando, isFalse);
    });
  });

  group('segmentación EXACTA a F4 (RESERVADO futuro NO es «pasada»)', () {
    test('solo cae lo que NO es (RESERVADO ∧ fecha ≥ hoy), sin reordenar',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo, catalogo: catalogoDemo);

      await sut.aplicarFiltros(
        filtros(orden: OrdenHistorial.ascendente), // orden irrelevante acá
      );

      // Del repo (en el orden ENTREGADO): quedan RESERVADO vencida (10),
      // CANCELADA futura (9), EMITIDA pasada (8), CANCELADA futura (7),
      // RESERVADO vencida (6) y CANCELADA vencida (5) — y SOLO sale el
      // RESERVADO a futuro (11), que es «próxima» (RF-11).
      expect(ids(sut.pasadas), [10, 9, 8, 7, 6, 5]);
      expect(ids(sut.pasadas), isNot(contains(11)));
    });

    test('nombres POR CONTEXTO y fallback «#<id>» (regla 1 AGENTS.md)',
        () async {
      final repo = _RepoFalso(
        resultado: [reserva(8, pasadaLejana, EstadoReserva.EMITIDO)],
      );
      final sut = _vm(repo, catalogo: catalogoDemo);
      await sut.aplicarFiltros(filtros(especialidadId: especialidadDemo));
      // Con catálogo: nombre de la especialidad (medico/consultorio caen a
      // su fallback, la Reserva de turno no trae contexto con nombres).
      expect(sut.pasadas.single.especialidad, 'Cardiología');
      expect(sut.pasadas.single.medico, 'Médico #?');

      final elOtro = _RepoFalso(
        resultado: [reserva(8, pasadaLejana, EstadoReserva.EMITIDO)],
      );
      final sut2 = _vm(elOtro); // SIN catálogo ni turnos
      await sut2.aplicarFiltros(filtros(especialidadId: especialidadDemo));
      expect(sut2.pasadas.single.especialidad, 'Especialidad #3');
      expect(sut2.pasadas.single.medico, 'Médico #?');
    });
  });

  group('opcionesEspecialidad desde el catálogo POR CONTEXTO', () {
    test('con catálogo: las referencias del propio contexto', () {
      final sut = _vm(_RepoFalso(), catalogo: catalogoDemo);
      expect(sut.opcionesEspecialidad, same(catalogoDemo.especialidades));
    });

    test('sin catálogo (null): vacío (la vista deshabilita el dropdown)',
        () {
      final sut = _vm(_RepoFalso(), catalogo: null);
      expect(sut.opcionesEspecialidad, isEmpty);
    });
  });

  group('modo AUTÓNOMO (ETA 2, plan móvil 10): montar con semilla propia', () {
    /// Historial PROPIO del grupo (fechas todas DISTINCTAS: el desc de
    /// presentación es determinista, sin depender del desempate del sort).
    final historialMontaje = [
      reserva(11, fechaFutura, EstadoReserva.RESERVADO), // → próxima (asc)
      reserva(10, pasadaCercana, EstadoReserva.RESERVADO), // vencida
      reserva(9, DateTime(2029, 6, 15), EstadoReserva.CANCELADO), // futura
      reserva(8, DateTime(2020, 5, 10), EstadoReserva.EMITIDO),
      reserva(7, DateTime(2030, 2, 21), EstadoReserva.CANCELADO), // futura
      reserva(6, DateTime(2020, 9, 18), EstadoReserva.RESERVADO), // vencida
      reserva(5, DateTime(2019, 8, 1), EstadoReserva.CANCELADO),
    ];

    MisReservasMovilViewModel vmAutonomo(_RepoFalso repo) =>
        MisReservasMovilViewModel.autonomo(
          repositorio: repo,
          pacienteId: 'pac-01',
        );

    test(
      'montar: UNA consulta obtenerReservasPaciente + contexto del MISMO '
      'repo (catálogo + turnos) — sin semillas del portal',
      () async {
        final repo = _RepoFalso(
          resultadoObtener: historialMontaje,
          turnos: const [],
        );
        final sut = vmAutonomo(repo);

        await sut.montar();

        // RN-08: la lectura viaja con el paciente del VM.
        expect(repo.ultimoPacienteId, 'pac-01');
        expect(repo.llamadasObtener, 1);
        expect(repo.llamadasCatalogo, 1);
        expect(repo.llamadasTurnos, 1);
        expect(repo.llamadas, 0); // el historial de FILTROS no se tocó
        // Estados del montaje: listo, sin banner ni spinner.
        expect(sut.cargandoInicial, isFalse);
        expect(sut.errorInicial, isNull);
        // Sin filtros: la semilla es la segmentación del propio montaje.
        expect(sut.filtros, isNull);
        expect(sut.hayFiltrosActivos, isFalse);
        expect(sut.opcionesEspecialidad, same(catalogoDemo.especialidades));
      },
    );

    test(
      'segmentación F4 del montaje: próximas ASC (RESERVADO ∧ fecha ≥ hoy) '
      'y pasadas DESC (el resto, como semilla de «Pasadas»)',
      () async {
        final repo = _RepoFalso(resultadoObtener: historialMontaje);
        final sut = vmAutonomo(repo);

        await sut.montar();

        // Próximas: SOLO el RESERVADO a futuro (11), asc.
        expect(ids(sut.proximas), [11]);
        // Pasadas: el resto (futuras canceladas, vencidas, emitidas),
        // desc por fecha — la más reciente primero.
        expect(ids(sut.pasadas), [7, 9, 10, 6, 8, 5]);
        // El montaje escribió la bandera del RF-09: el panel muestra
        // SIEMPRE las listas del VM (jamás una semilla stale).
        expect(sut.recargoProximas, isTrue);
      },
    );

    test('nombres POR CONTEXTO del catálogo que el montaje trajo', () async {
      final repo = _RepoFalso(
        resultadoObtener: [
          reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
          reserva(11, fechaFutura, EstadoReserva.RESERVADO),
        ],
      );
      final sut = vmAutonomo(repo);

      await sut.montar();

      // Con el catálogo del propio montaje: nombre real de la
      // especialidad (medico cae a su fallback — sin inventar datos).
      expect(sut.pasadas.single.especialidad, 'Cardiología');
      expect(sut.pasadas.single.medico, 'Médico #?');
    });

    test(
      'arranque en cargando y en vuelo (Completer): cargandoInicial true '
      'hasta resolver, sin error',
      () async {
        final marcaCuandoLlega = Completer<List<Reserva>>();
        final repo = _RepoFalso(
          resultadoObtener: historialMontaje,
          pendienteObtener: marcaCuandoLlega,
        );
        final sut = vmAutonomo(repo);

        // Nada más construir: el montaje está EN VUELO (vista con spinner).
        expect(sut.cargandoInicial, isTrue);
        expect(sut.errorInicial, isNull);
        expect(repo.llamadasObtener, 0); // aún no arrancó (lazy)

        final montaje = sut.montar();
        expect(repo.llamadasObtener, 1);
        expect(sut.cargandoInicial, isTrue, reason: 'en pleno vuelo');

        marcaCuandoLlega.complete(historialMontaje);
        await montaje;
        expect(sut.cargandoInicial, isFalse);
        expect(sut.errorInicial, isNull);
        expect(ids(sut.proximas), [11]);
      },
    );

    test(
      'montaje FALLIDO: errorInicial = mensajeDeBackend tal cual (RNF-09) '
      'y reintentar re-ejecuta el montaje',
      () async {
        final repo = _RepoFalso()
          ..rechazoObtener = const ErrorServidor();
        final sut = vmAutonomo(repo);

        await sut.montar();
        expect(sut.errorInicial, 'Ocurrió un problema del servidor.');
        expect(sut.cargandoInicial, isFalse);
        expect(ids(sut.proximas), isEmpty);

        // Reintento (el botón del banner): consulta nueva y banner fuera.
        repo
          ..rechazoObtener = null
          ..resultadoObtener = historialMontaje;
        await sut.reintentar();
        expect(repo.llamadasObtener, 2);
        expect(sut.errorInicial, isNull);
        expect(ids(sut.proximas), [11]);
        expect(ids(sut.pasadas), [7, 9, 10, 6, 8, 5]);
      },
    );

    test(
      'guard de ÉPOCA del montaje: dos montar en vuelo — gana el SEGUNDO y '
      'la respuesta lenta de la primera se descarta entera',
      () async {
        final lenta1 = Completer<List<Reserva>>();
        final rapida2 = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendienteObtener: lenta1);
        final sut = vmAutonomo(repo);

        final montaje1 = sut.montar();
        expect(sut.cargandoInicial, isTrue);

        repo.pendienteObtener = rapida2;
        final montaje2 = sut.montar();

        // El segundo resuelve primero con SU resultado.
        rapida2.complete(historialMontaje);
        await montaje2;
        expect(ids(sut.proximas), [11]);
        expect(sut.cargandoInicial, isFalse);
        expect(sut.errorInicial, isNull);

        // La PRIMERA (época abandonada) resuelve TARDE y FALLA: ni banner
        // ni estados fantasma sobre el resultado vigente.
        lenta1.completeError(const ErrorServidor());
        await montaje1;
        expect(ids(sut.proximas), [11], reason: 'gana el SEGUNDO montaje');
        expect(sut.errorInicial, isNull);
        expect(sut.cargandoInicial, isFalse);
      },
    );

    test(
      'recarga (didPopNext de la pestaña): reconsulta el historial PERO '
      'NO repite la carga del catálogo si el VM ya lo trae',
      () async {
        final repo = _RepoFalso(resultadoObtener: historialMontaje);
        final sut = vmAutonomo(repo);

        await sut.montar();
        expect(repo.llamadasCatalogo, 1);
        expect(repo.llamadasTurnos, 1);

        // Nueva reserva del wizard (misma instancia del repo en real):
        // la recarga trae datos frescos.
        repo.resultadoObtener = [
          ...historialMontaje,
          reserva(20, fechaFutura.add(const Duration(days: 1)),
              EstadoReserva.RESERVADO),
        ];
        await sut.montar();

        // El historial SÍ se reconsulta; el contexto NO (una sola carga).
        expect(repo.llamadasObtener, 2);
        expect(repo.llamadasCatalogo, 1);
        expect(repo.llamadasTurnos, 1);
        // Próximas frescas, asc.
        expect(ids(sut.proximas), [11, 20]);
      },
    );

    test('el constructor SEMILLA no entra en el estado del montaje', () {
      final sut = _vm(_RepoFalso());
      expect(sut.cargandoInicial, isFalse, reason: 'apertura gratuita §7.2');
      expect(sut.errorInicial, isNull);
    });
  });

  group('orden «Creadas recientemente» / «Por fecha» en «Pasadas»', () {
    test('creación ordena por id en la dirección vigente, SIN consultar', () async {
      // Semilla con ids que NO siguen el orden por fecha.
      final repo = _RepoFalso();
      final sut = _vm(
        repo,
        semilla: [
          VistaReserva(reserva(6, pasadaCercana, EstadoReserva.EMITIDO)),
          VistaReserva(reserva(10, pasadaMedia, EstadoReserva.EMITIDO)),
          VistaReserva(reserva(8, pasadaLejana, EstadoReserva.EMITIDO)),
        ],
      );
      expect(sut.criterioPasadas, CriterioOrdenReservas.fecha);
      expect(ids(sut.pasadas), [6, 10, 8]); // por fecha desc

      sut.cambiarCriterioPasadas(CriterioOrdenReservas.creacion);
      expect(repo.llamadas, 0, reason: 'el criterio es local');
      expect(sut.hayFiltrosActivos, isTrue);
      expect(ids(sut.pasadas), [10, 8, 6]); // id desc (default DESC)

      await sut.limpiarFiltros();
      expect(sut.criterioPasadas, CriterioOrdenReservas.fecha);
      expect(sut.hayFiltrosActivos, isFalse);
      expect(ids(sut.pasadas), [6, 10, 8]);
    });

    test('reintentar con SOLO el criterio elegido no consulta (sin filtros del repo)',
        () async {
      final repo = _RepoFalso();
      final sut = _vm(repo);
      sut.cambiarCriterioPasadas(CriterioOrdenReservas.creacion);

      await sut.reintentar();

      expect(repo.llamadas, 0);
    });
  });

  group('filtros LOCALES de «Próximas»', () {
    final hoy = DateTime(2030, 5, 10);
    VistaReserva futuraDe(int id, int dias, {int especialidad = especialidadDemo}) =>
        VistaReserva(
          Reserva(
            id: id,
            turnoId: 1,
            fecha: hoy.add(Duration(days: dias)),
            numeroEnTurno: 1,
            estado: EstadoReserva.RESERVADO,
            especialidadId: especialidad,
          ),
        );
    final base = [
      futuraDe(30, 1),
      futuraDe(10, 5, especialidad: 9),
      futuraDe(20, 9),
    ];

    test('sin filtros: «Por fecha» ascendente (la más próxima primero)', () {
      final sut = _vm(_RepoFalso());
      expect(sut.criterioProximas, CriterioOrdenReservas.fecha);
      expect(sut.direccionProximas, OrdenHistorial.ascendente);
      expect(sut.hayFiltrosProximasActivos, isFalse);
      expect(ids(sut.proximasVisibles(base)), [30, 10, 20]);
    });

    test('especialidad, rango y orden se aplican sin tocar el repo', () {
      final repo = _RepoFalso();
      final sut = _vm(repo);

      sut.aplicarFiltrosProximas(filtros(especialidadId: especialidadDemo));
      expect(ids(sut.proximasVisibles(base)), [30, 20]);

      sut.aplicarFiltrosProximas(
        filtros(desde: hoy.add(const Duration(days: 2)), hasta: hoy.add(const Duration(days: 9))),
      );
      expect(ids(sut.proximasVisibles(base)), [10, 20]); // rango INCLUSIVO

      sut.aplicarFiltrosProximas(filtros(orden: OrdenHistorial.descendente));
      expect(ids(sut.proximasVisibles(base)), [20, 10, 30]);

      sut.cambiarCriterioProximas(CriterioOrdenReservas.creacion);
      expect(ids(sut.proximasVisibles(base)), [30, 20, 10]); // id desc

      expect(repo.llamadas, 0);
      expect(sut.hayFiltrosProximasActivos, isTrue);
    });

    test('limpiarFiltrosProximas vuelve al default y no toca «Pasadas»', () {
      final sut = _vm(_RepoFalso());
      sut.cambiarCriterioPasadas(CriterioOrdenReservas.creacion);
      sut.aplicarFiltrosProximas(filtros(especialidadId: 9));
      sut.cambiarCriterioProximas(CriterioOrdenReservas.creacion);

      sut.limpiarFiltrosProximas();

      expect(sut.filtrosProximas, isNull);
      expect(sut.criterioProximas, CriterioOrdenReservas.fecha);
      expect(sut.hayFiltrosProximasActivos, isFalse);
      expect(ids(sut.proximasVisibles(base)), [30, 10, 20]);
      // Las solapas son independientes.
      expect(sut.criterioPasadas, CriterioOrdenReservas.creacion);
    });
  });
}
