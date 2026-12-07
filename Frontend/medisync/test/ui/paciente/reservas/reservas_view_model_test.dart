// Tests del VM de escritorio «Reservas» (RF-10 web, plan §6 M1): arranque
// con `desde = hoy` + orden ASC, cambio a «Pasadas» con `hasta = ayer` y
// orden DESC, filtros del usuario (especialidad/fechas/orden), conservación
// de especialidad/orden al cambiar pestaña con re-derivación del rango
// (D9), error F5 (banner + lista previa INTACTA), guard de ÉPOCA contra
// consultas en vuelo, limpiar con consulta al corte de pestaña, contexto
// de nombres por catálogo/turnos del MISMO repo y `ApiError` del contexto
// que degrada a fallbacks sin romper el listado.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:medisync/ui/paciente/reservas/reservas_view_model.dart';

/// «Hoy» fijo del test (2030-05-10 09:00): los cortes D2 son parte-date —
/// `hoy = 10/5/2030`, `ayer = 9/5/2030` — y no cambian con la corrida.
/// (`DateTime` no tiene ctor const: es `final` compartido.)
final hoyDelTest = DateTime(2030, 5, 10, 9, 0);
final ayerDelTest = DateTime(2030, 5, 10).subtract(const Duration(days: 1));

/// Fechas de reservas lejos del reloj REAL (deterministas).
final pasadaLejana = DateTime(2020, 5, 10, 14, 30);
final pasadaCercana = DateTime(2029, 12, 2);
final fechaFutura = DateTime(2030, 6, 20, 10, 30);

const especialidadDemo = 3;

/// Repo falso con CONTADOR (§6 M1): solo `historialReservasPaciente`,
/// `cargarCatalogo` y `listarTurnosHabilitados` tienen lógica — anota cada
/// llamada (paciente + filtros) y devuelve lo acordado o lanza el `ApiError`.
/// Las demás firmas D-5 jamás las toca este VM (acá no hay agenda ni ticket).
class _RepoFalso implements ReservaRepo {
  _RepoFalso({
    this.resultado = const <Reserva>[],
    this.catalogo,
    this.turnos = const <TurnoReservable>[],
    this.pendiente,
  });

  List<Reserva> resultado;
  CatalogoReserva? catalogo;
  List<TurnoReservable> turnos;

  /// Si no es null, la PRÓXIMA consulta del historial lanza tal cual.
  ApiError? rechazo;

  /// Si no es null, la consulta devuelve este futuro (época en vuelo).
  Completer<List<Reserva>>? pendiente;

  /// Si no es null, el CATÁLOGO del contexto D5 NO responde todavía
  /// (en vuelo hasta que el test complete el `Completer`): permite
  /// probar el pulso F5 de `cargar()` ANTES de resolver el contexto.
  Completer<CatalogoReserva>? catalogoPendiente;

  int llamadasHistorial = 0;
  int llamadasCatalogo = 0;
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
    llamadasHistorial++;
    ultimoPacienteId = pacienteId;
    ultimosFiltros = filtros;
    final rechazoFijado = rechazo;
    if (rechazoFijado != null) throw rechazoFijado;
    final futuro = pendiente;
    // Se CONSUME una vez: cada llamada real al repo devuelve un futuro
    // NUEVO — re-entregar el mismo completer encolaría llamadas de más.
    if (futuro != null) {
      pendiente = null;
      return futuro.future;
    }
    return Future.value(resultado);
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() {
    llamadasCatalogo++;
    // Se CONSUME una vez (misma regla que `pendiente` del historial).
    final futuro = catalogoPendiente;
    if (futuro != null) {
      catalogoPendiente = null;
      return futuro.future;
    }
    final fijado = catalogo;
    if (fijado == null) throw const ErrorServidor();
    return Future<CatalogoReserva>.value(fijado);
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async => turnos;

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
      throw UnimplementedError('el VM web no toca la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      throw UnimplementedError('el VM web no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('el VM web no pide datos del paciente');

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('el VM web solo consulta con filtros');
}

/// `Reserva` de prueba: id + fecha + estado (turno/especialidad fijos).
Reserva reserva(int id, DateTime fecha, EstadoReserva estado) => Reserva(
      id: id,
      turnoId: 5,
      fecha: fecha,
      numeroEnTurno: 7,
      estado: estado,
      medicoId: 42,
      especialidadId: especialidadDemo,
      pacienteId: 1,
    );

/// Turno de contexto con nombres (D5 — la presentación los resuelve por
/// `turnoId`, nunca hardcodeados).
const turnoConNombres = TurnoReservable(
  id: 5,
  medicoId: 42,
  especialidadId: especialidadDemo,
  consultorioId: 8,
  diaSemana: DiaSemana.VIERNES,
  horaInicio: '09:00:00',
  horaFin: '13:00:00',
  estado: EstadoTurno.HABILITADO,
  nombreMedico: 'Dra. Verónica Sosa',
  nombreEspecialidad: 'Cardiología',
  nombreConsultorio: 'Consultorio 8',
);

/// Catálogo de contexto (dropdown + nombres).
const catalogoDemo = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(
      id: especialidadDemo,
      nombre: 'Cardiología',
      requierePase: false,
    ),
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
    (especialidadId: especialidadId, desde: desde, hasta: hasta, orden: orden);

ReservasViewModel _vm(
  _RepoFalso repo, {
  String pacienteId = 'pac-01',
  DateTime Function()? ahora,
}) =>
    ReservasViewModel(
      repositorio: repo,
      pacienteId: pacienteId,
      ahora: ahora ?? () => hoyDelTest,
    );

/// Ids de la lista de vistas (comparaciones de estado/orden sin depender
/// de la igualdad de objetos `VistaReserva`).
List<int> ids(List<VistaReserva> lista) =>
    lista.map((vista) => vista.reserva.id).toList();

void main() {
  group('arranque (cargar): contexto D5 + consulta con `desde=hoy` (D2/D3)',
      () {
    test('1 consulta al montar: `desde=hoy`, sin hasta, orden ASC', () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);

      await sut.cargar();

      expect(repo.llamadasHistorial, 1);
      expect(repo.ultimoPacienteId, 'pac-01');
      expect(
        repo.ultimosFiltros,
        filtros(
          desde: DateTime(2030, 5, 10),
          orden: OrdenHistorial.ascendente,
        ),
      );
      expect(sut.solapa, VistaReservas.proximas);
      expect(sut.ordenElegido, isNull); // el default D3 de la pestaña
      expect(sut.ordenEfectivo, OrdenHistorial.ascendente);
      expect(sut.cargando, isFalse);
      expect(sut.error, isNull);
    });

    test('refrescar consulta de nuevo y carga el contexto si aún no montó', () async {
      final repo = _RepoFalso(
        resultado: [reserva(1, fechaFutura, EstadoReserva.RESERVADO)],
        catalogo: catalogoDemo,
      );
      final sut = _vm(repo);

      await sut.refrescar();
      expect(repo.llamadasHistorial, 1);
      expect(ids(sut.reservas), [1]);

      repo.resultado = [reserva(2, fechaFutura, EstadoReserva.RESERVADO)];
      await sut.refrescar();

      expect(repo.llamadasHistorial, 2);
      expect(ids(sut.reservas), [2]);
      expect(repo.llamadasCatalogo, 1);
    });

    test(
      'en pleno vuelo `cargando` es true (el arranque web SÍ consulta: '
      'sin semilla, D4)',
      () async {
        final marca = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendiente: marca);
        final sut = _vm(repo);

        final carga = sut.cargar();
        // El arranque consulta SIN semilla (D4): `cargando` sube apenas
        // el encadenado de microtareas llega a `_consultar` (el contexto
        // D5 va primero).
        await Future<void>.delayed(Duration.zero);
        expect(sut.cargando, isTrue, reason: 'el arranque dispara consulta');

        marca.complete(historialCompleto);
        await carga;
        expect(sut.cargando, isFalse);
      },
    );

    test(
      'cero-flash: `cargar()` enciende `cargando` ANTES de resolver el '
      'contexto D5 (con catálogo del repo en vuelo) — ni un frame con el '
      'falso «vacío» de arranque',
      () async {
        final catalogoEnVuelo = Completer<CatalogoReserva>();
        final historialEnVuelo = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendiente: historialEnVuelo)
          ..catalogoPendiente = catalogoEnVuelo;
        final sut = _vm(repo);

        // SIN await: el pulso F5 sube SINCRÓNICAMENTE en el cuerpo de
        // `cargar()` — ANTES de CUALQUIER await, con el catálogo del
        // contexto aún PENDIENTE. Es lo que garantiza que el PRIMER
        // frame de la vista (initState → montar → cargar, previo al
        // primer build) ya pinte el bloque de carga y JAMÁS el estado
        // vacío mientras `cargando`.
        final carga = sut.cargar();
        expect(sut.cargando, isTrue,
            reason: 'F5 arriba antes de CUALQUIER await');
        expect(sut.error, isNull, reason: 'banner limpio al arrancar');
        expect(sut.reservas, isEmpty);

        // Se resuelven los dos pendientes (contexto D5 + historial): el
        // arranque termina «listo» con la lista entregada y `cargando`
        // abajo SIEMPRE (finally de `_consultar`).
        catalogoEnVuelo.complete(catalogoDemo);
        historialEnVuelo.complete(historialCompleto);
        await carga;

        expect(sut.cargando, isFalse);
        expect(ids(sut.reservas), [8, 6, 5],
            reason: 'el arranque consulta y entrega el listado');
        expect(sut.error, isNull);
      },
    );

    test(
      'el historial se pide sin esperar al catálogo, y el listado se arma '
      'recién cuando llegaron los dos',
      () async {
        final catalogoEnVuelo = Completer<CatalogoReserva>();
        final repo = _RepoFalso(resultado: historialCompleto)
          ..catalogoPendiente = catalogoEnVuelo;
        final sut = _vm(repo);

        final carga = sut.cargar();
        await pumpEventQueue();
        expect(repo.llamadasHistorial, 1,
            reason: 'el historial salió con el catálogo todavía en vuelo');
        expect(sut.reservas, isEmpty,
            reason: 'sin contexto todavía no se arma el listado');

        catalogoEnVuelo.complete(catalogoDemo);
        await carga;

        expect(ids(sut.reservas), [8, 6, 5]);
        expect(sut.cargando, isFalse);
      },
    );

    test(
      'mapeo a `VistaReserva` con nombres del contexto (turno, D5) y el '
      'orden ENTREGADO por el repo (sin re-sort)',
      () async {
        // El repo entrega DESC (aunque la query pidió asc — el contrato
        // primero); el orden se PRESERVA tal cual.
        final repo = _RepoFalso(
          resultado: [reserva(8, fechaFutura, EstadoReserva.RESERVADO)],
          catalogo: catalogoDemo,
          turnos: const [turnoConNombres],
        );
        final sut = _vm(repo);
        await sut.cargar();

        final vista = sut.reservas.single;
        expect(vista.medico, 'Dra. Verónica Sosa'); // por turno de contexto
        expect(vista.especialidad, 'Cardiología'); // catálogo/turno
        expect(vista.consultorio, 'Consultorio 8');
        expect(vista.codigo, 'MS-8'); // formato de presentación del id
        expect(vista.etiquetaEstado, 'Confirmada'); // `EstadoReserva.etiqueta`
        expect(vista.reserva.numeroEnTurno, 7);
      },
    );

    test(
      'sin catálogo (contexto falla con ApiError): nombres en fallback '
      '«`#<id>`» y el listado IGUAL carga (accesorio, regla 1)',
      () async {
        final repo = _RepoFalso(
          resultado: [reserva(8, fechaFutura, EstadoReserva.RESERVADO)],
        ); // catalogo null ⇒ `cargarCatalogo` lanza ErrorServidor
        final sut = _vm(repo);
        await sut.cargar();

        expect(sut.error, isNull); // el contexto no contamina el banner
        expect(sut.catalogo, isNull);
        expect(sut.opcionesEspecialidad, isEmpty); // la vista deshabilita
        expect(sut.reservas.single.especialidad, 'Especialidad #3');
        expect(sut.reservas.single.medico, 'Médico #42');
      },
    );
  });

  group('cambio de pestaña (D2/D3): corte de fechas re-derivado', () {
    test('a «Pasadas»: `hasta=ayer` y el orden default pasa a DESC', () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();

      await sut.cambiarSolapa(VistaReservas.pasadas);

      expect(repo.llamadasHistorial, 2);
      expect(
        repo.ultimosFiltros,
        filtros(
          hasta: ayerDelTest,
          orden: OrdenHistorial.descendente,
        ),
      );
      expect(sut.ordenEfectivo, OrdenHistorial.descendente);
    });

    test('cambiar a la pestaña YA activa es idempotente (cero consulta)',
        () async {
      final repo = _RepoFalso();
      final sut = _vm(repo);
      await sut.cargar();
      expect(repo.llamadasHistorial, 1);

      await sut.cambiarSolapa(VistaReservas.proximas);
      expect(repo.llamadasHistorial, 1);
    });

    test(
      'M3: al cambiar se CONSERVAN especialidad y orden elegidos y se '
      'RE-DERIVA el rango (D9: se pierde el custom)',
      () async {
        final repo = _RepoFalso(resultado: historialCompleto);
        final sut = _vm(repo);
        await sut.cargar();
        await sut.cambiarEspecialidad(9);
        await sut.cambiarOrden(OrdenHistorial.ascendente);
        await sut.cambiarDesde(DateTime(2030, 6, 1)); // rango custom
        // D10: re-elegir ASC (el default de «Próximas») es la MISMA
        // composición ya servida (esp. 9 + desde=hoy + ASC) ⇒ sin llamada;
        // el custom desde SÍ compone nueva: 3 llamadas en total.
        expect(repo.llamadasHistorial, 3);

        await sut.cambiarSolapa(VistaReservas.pasadas);

        expect(sut.especialidadSeleccionada, 9, reason: 'M3: se conserva');
        expect(sut.ordenElegido, OrdenHistorial.ascendente);
        expect(
          sut.desdeSeleccionada,
          isNull,
          reason: 'D9: el rango custom se pierde al re-derivar',
        );
        expect(sut.hastaSeleccionada, isNull);
        expect(
          repo.ultimosFiltros,
          filtros(
            especialidadId: 9,
            hasta: ayerDelTest,
            orden: OrdenHistorial.ascendente,
          ),
        );
      },
    );
  });

  group('filtros del usuario (M3): cada cambio es UNA consulta', () {
    test('especialidad viaja tal cual junto al corte de la pestaña',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();

      await sut.cambiarEspecialidad(9);
      expect(
        repo.ultimosFiltros,
        filtros(
          especialidadId: 9,
          desde: DateTime(2030, 5, 10),
          orden: OrdenHistorial.ascendente,
        ),
      );
      expect(sut.especialidadSeleccionada, 9);
      expect(sut.hayFiltrosActivos, isTrue);

      await sut.cambiarEspecialidad(null); // «Todas»
      expect(repo.llamadasHistorial, 3);
      expect(sut.especialidadSeleccionada, isNull);
    });

    test('desde/hasta custom: restringen DENTRO del corte (clamp D2)',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();

      // Custom `desde` a futuro: viaja tal cual (más angosto que hoy).
      await sut.cambiarDesde(DateTime(2030, 6, 1));
      expect(
        repo.ultimosFiltros,
        filtros(
          desde: DateTime(2030, 6, 1),
          orden: OrdenHistorial.ascendente,
        ),
      );

      // Custom `desde` ATRÁS de hoy: el corte D2 no afloja — queda hoy.
      await sut.cambiarDesde(DateTime(2029, 1, 1));
      expect(
        repo.ultimosFiltros,
        filtros(
          desde: DateTime(2030, 5, 10),
          orden: OrdenHistorial.ascendente,
        ),
      );

      // Cambiar de pestaña limpia el custom y el corte pasa a `hasta=ayer`.
      await sut.cambiarSolapa(VistaReservas.pasadas);
      expect(
        repo.ultimosFiltros,
        filtros(hasta: ayerDelTest, orden: OrdenHistorial.descendente),
      );
    });

    test('orden elegido (D3): sobreescribe el default y prevalece',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();

      await sut.cambiarOrden(OrdenHistorial.descendente);
      expect(
        repo.ultimosFiltros,
        filtros(
          desde: DateTime(2030, 5, 10),
          orden: OrdenHistorial.descendente,
        ),
      );
      expect(sut.ordenElegido, OrdenHistorial.descendente);
      expect(sut.hayFiltrosActivos, isTrue);
    });

    test(
      'criterio «Creadas recientemente»: ordena por id en la dirección '
      'vigente, SIN consultar al repo',
      () async {
        // El repo entrega por fecha (8 → 6 → 5); los ids no siguen ese
        // orden a propósito para distinguir los dos criterios.
        final repo = _RepoFalso(resultado: [
          reserva(6, fechaFutura, EstadoReserva.RESERVADO),
          reserva(9, fechaFutura.add(const Duration(days: 1)),
              EstadoReserva.RESERVADO),
          reserva(7, fechaFutura.add(const Duration(days: 2)),
              EstadoReserva.RESERVADO),
        ]);
        final sut = _vm(repo);
        await sut.cargar();
        expect(sut.criterioEfectivo, CriterioOrdenReservas.fecha);
        expect(ids(sut.reservas), [6, 9, 7]); // orden ENTREGADO (por fecha)

        sut.cambiarCriterio(CriterioOrdenReservas.creacion);
        expect(repo.llamadasHistorial, 1, reason: 'el criterio es local');
        expect(sut.criterioEfectivo, CriterioOrdenReservas.creacion);
        expect(sut.hayFiltrosActivos, isTrue);
        // Próximas: dirección default ASC ⇒ creadas primero las más viejas.
        expect(ids(sut.reservas), [6, 7, 9]);

        await sut.cambiarOrden(OrdenHistorial.descendente);
        expect(ids(sut.reservas), [9, 7, 6]);

        await sut.limpiarFiltros();
        expect(sut.criterioEfectivo, CriterioOrdenReservas.fecha);
        expect(sut.hayFiltrosActivos, isFalse);
        expect(ids(sut.reservas), [6, 9, 7]);
      },
    );

    test('limpiarFiltros: re-consulta CON SOLO el corte de pestaña (M1)',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();
      await sut.cambiarEspecialidad(9);
      await sut.cambiarDesde(DateTime(2030, 6, 1));
      await sut.cambiarOrden(OrdenHistorial.descendente);
      expect(repo.llamadasHistorial, 4);

      await sut.limpiarFiltros();

      expect(repo.llamadasHistorial, 5);
      expect(
        repo.ultimosFiltros,
        filtros(
          desde: DateTime(2030, 5, 10),
          orden: OrdenHistorial.ascendente,
        ),
      );
      expect(sut.especialidadSeleccionada, isNull);
      expect(sut.desdeSeleccionada, isNull);
      expect(sut.ordenElegido, isNull);
      expect(sut.hayFiltrosActivos, isFalse);
    });

    test('reintentar (F5): reusa el filtro compuesto VIGENTE', () async {
      final pedidos = filtros(
        especialidadId: especialidadDemo,
        desde: DateTime(2030, 5, 10),
        orden: OrdenHistorial.ascendente,
      );
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);

      await sut.cargar();
      await sut.cambiarEspecialidad(especialidadDemo);
      expect(repo.llamadasHistorial, 2);
      expect(repo.ultimosFiltros, pedidos);
      final idsTrasFiltros = ids(sut.reservas);

      await sut.reintentar();
      expect(repo.llamadasHistorial, 3);
      expect(repo.ultimosFiltros, pedidos); // misma query que falló/voló
      expect(ids(sut.reservas), idsTrasFiltros);
      expect(sut.cargando, isFalse);
    });
  });

  group('error al consultar (F5: banner + lista previa INTACTA)', () {
    test('error = mensajeDeBackend tal cual; la lista NO se descarta',
        () async {
      final primeras = [reserva(8, fechaFutura, EstadoReserva.RESERVADO)];
      final repo = _RepoFalso(resultado: primeras);
      final sut = _vm(repo);
      await sut.cargar();
      expect(ids(sut.reservas), [8]);

      // Segunda consulta que FALLA (401, como de sesión expirada).
      const expirada = ErrorSesion('Tu sesión expiró. Ingresá de nuevo.', 401);
      repo
        ..rechazo = expirada
        ..resultado = [reserva(99, fechaFutura, EstadoReserva.RESERVADO)];
      await sut.cambiarEspecialidad(9);

      expect(sut.error, 'Tu sesión expiró. Ingresá de nuevo.');
      expect(ids(sut.reservas), [8], reason: 'lista previa INTACTA');
      expect(sut.especialidadSeleccionada, 9, reason: 'el reintento la reusa');
      expect(repo.llamadasHistorial, 2);
      expect(sut.cargando, isFalse);
    });

    test('reintento tras error exitoso: banner a null y lista nueva',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto)
        ..rechazo = const ErrorServidor();
      final sut = _vm(repo);

      await sut.cargar();
      expect(repo.llamadasHistorial, 1);
      expect(sut.error, 'Ocurrió un problema del servidor.');
      expect(sut.reservas, isEmpty, reason: 'el arranque nunca mostró lista');

      repo
        ..rechazo = null
        ..resultado = [reserva(8, fechaFutura, EstadoReserva.RESERVADO)];
      await sut.reintentar();

      expect(repo.llamadasHistorial, 2);
      expect(sut.error, isNull);
      expect(ids(sut.reservas), [8]);
    });
  });

  group('guard de ÉPOCA (H1): consultas en vuelo huérfanas se descartan',
      () {
    test(
      'dos cambios consecutivos: la respuesta LENTA de la primera llega '
      'después ⇒ el estado final es el de la SEGUNDA',
      () async {
        final lenta1 = Completer<List<Reserva>>();
        final rapida2 = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendiente: lenta1);
        final sut = _vm(repo);

        final carga1 = sut.cambiarEspecialidad(especialidadDemo);
        expect(sut.cargando, isTrue, reason: 'la primera está en vuelo');

        repo.pendiente = rapida2;
        final carga2 = sut.cambiarEspecialidad(9);
        expect(sut.cargando, isTrue, reason: 'la segunda también');

        // La SEGUNDA resuelve primero con SU resultado.
        final resultado2 = [reserva(5, pasadaCercana, EstadoReserva.EMITIDO)];
        rapida2.complete(resultado2);
        await carga2;
        expect(ids(sut.reservas), [5]);
        expect(sut.especialidadSeleccionada, 9);
        expect(sut.cargando, isFalse);
        expect(sut.error, isNull);

        // La PRIMERA (época abandonada) resuelve TARDE con otro resultado:
        // se descarta ENTERA — sin resultado, sin estados fantasma.
        lenta1.complete(
          [reserva(8, pasadaLejana, EstadoReserva.EMITIDO)],
        );
        await carga1;

        expect(ids(sut.reservas), [5], reason: 'gana la SEGUNDA consulta');
        expect(sut.especialidadSeleccionada, 9);
        expect(sut.cargando, isFalse, reason: 'ningún spinner fantasma');
        expect(sut.error, isNull);
      },
    );

    test(
      'limpiarFiltros DURANTE la consulta en vuelo: la huérfana NO pisa '
      'el estado limpio',
      () async {
        final lenta = Completer<List<Reserva>>();
        final repo = _RepoFalso(
          resultado: [reserva(11, fechaFutura, EstadoReserva.RESERVADO)],
        );
        final sut = _vm(repo);

        // Primera consulta inmediata (el `pendiente` va DESPUÉS: la pestaña
        // no puede engancharse a un futuro todavía no fijado).
        await sut.cambiarSolapa(VistaReservas.pasadas);
        expect(ids(sut.reservas), [11]);
        expect(sut.especialidadSeleccionada, isNull);

        // Se fija el futuro pendiente y se pone el filtro: la consulta
        // queda en vuelo (épocas: su token ya capturado).
        repo.pendiente = lenta;
        final consulta = sut.cambiarEspecialidad(especialidadDemo);
        expect(sut.cargando, isTrue, reason: 'la consulta está en vuelo');

        // «Limpiar» re-consulta y gana (respuesta inmediata del repo).
        await sut.limpiarFiltros();
        expect(sut.hayFiltrosActivos, isFalse);
        expect(sut.cargando, isFalse);

        // La huérfana resuelve TARDE con otro resultado: no pisa nada.
        lenta.complete([reserva(99, fechaFutura, EstadoReserva.RESERVADO)]);
        await consulta;

        expect(sut.especialidadSeleccionada, isNull);
        expect(sut.cargando, isFalse);
        expect(sut.error, isNull);
      },
    );

    test(
      'cambiarSolapa DURANTE consulta que FALLA en vuelo: ni banner '
      '(error hueco de una query abandonada)',
      () async {
        final lenta = Completer<List<Reserva>>();
        final repo = _RepoFalso(pendiente: lenta);
        final sut = _vm(repo);

        final carga1 = sut.cambiarEspecialidad(especialidadDemo);
        expect(sut.cargando, isTrue);

        final carga2 = sut.cambiarSolapa(VistaReservas.pasadas);
        await carga2;
        expect(sut.error, isNull);

        // La huérfana FALLA tarde (RNF-09): el guard NO la asimila — sin
        // banner sobre un estado limpio que ya no le corresponde.
        lenta.completeError(const ErrorServidor());
        await carga1;

        expect(sut.error, isNull);
        expect(sut.cargando, isFalse);
      },
    );
  });

  group('D10 — VM compartido del shell: montar() y filtro compuesto servido',
      () {
    test(
      'construir el VM para el shell NO consulta (sin datos, sin error, '
      'sin época consumida) hasta que `montar()` lo pega',
      () async {
        final repo = _RepoFalso(resultado: historialCompleto);
        final sut = _vm(repo);

        // Construcción gratuita — el shell móvil también la ejecuta.
        expect(repo.llamadasHistorial, 0);
        expect(repo.llamadasCatalogo, 0, reason: 'tampoco el contexto D5');
        expect(sut.reservas, isEmpty, reason: 'estado inicial intacto');
        expect(sut.error, isNull);
        expect(sut.cargando, isFalse, reason: 'ninguna consulta en vuelo');
      },
    );

    test(
      'montar(): la única consulta del montaje (contexto D5 + historial '
      'con el corte D2 de la pestaña default)',
      () async {
        final repo = _RepoFalso(resultado: historialCompleto);
        final sut = _vm(repo);

        await sut.montar();

        expect(repo.llamadasHistorial, 1);
        expect(repo.llamadasCatalogo, 1);
        expect(repo.ultimoPacienteId, 'pac-01');
        expect(
          repo.ultimosFiltros,
          filtros(desde: DateTime(2030, 5, 10), orden: OrdenHistorial.ascendente),
        );
        expect(ids(sut.reservas), [8, 6, 5],
            reason: 'el VM confía en lo entregado');
      },
    );

    test(
      'REMONTAJE de la vista con el MISMO VM (montar de nuevo): CERO '
      'llamadas nuevas y el estado queda preservado (solapa, filtros, lista)',
      () async {
        final repo = _RepoFalso(resultado: historialCompleto);
        final sut = _vm(repo);
        await sut.montar();
        await sut.cambiarEspecialidad(9);
        expect(repo.llamadasHistorial, 2);
        final filtroServido = repo.ultimosFiltros;
        final reservasServidas = ids(sut.reservas);

        await sut.montar(); // el shell vuelve a montar la vista

        expect(repo.llamadasHistorial, 2, reason: 'ya consultó: 0 llamadas');
        expect(repo.ultimosFiltros, filtroServido, reason: 'sin nueva query');
        expect(sut.especialidadSeleccionada, 9,
            reason: 'filtros preservados');
        expect(sut.solapa, VistaReservas.proximas, reason: 'solapa intacta');
        expect(ids(sut.reservas), reservasServidas, reason: 'lista intacta');
      },
    );

    test(
      'cada solapa consulta UNA vez su composición: cambiar solapa '
      'consulta y VOLVER a solapa servida restaura la lista SIN reconsultar',
      () async {
        final repo = _RepoFalso(resultado: historialCompleto);
        final sut = _vm(repo);
        await sut.montar();
        final idsProximas = ids(sut.reservas);

        await sut.cambiarSolapa(VistaReservas.pasadas);
        expect(repo.llamadasHistorial, 2, reason: 'Pasadas: consulta nueva');
        expect(
          repo.ultimosFiltros,
          filtros(hasta: ayerDelTest, orden: OrdenHistorial.descendente),
        );
        final idsPasadas = ids(sut.reservas);

        await sut.cambiarSolapa(VistaReservas.proximas);
        expect(repo.llamadasHistorial, 2,
            reason: 'Próximas ya servida: 0 llamadas');
        expect(ids(sut.reservas), idsProximas,
            reason: 'la lista de Próximas volvió de su slot');

        await sut.cambiarSolapa(VistaReservas.pasadas);
        expect(repo.llamadasHistorial, 2, reason: 'Pasadas también servida');
        expect(ids(sut.reservas), idsPasadas,
            reason: 'la lista de Pasadas restaurada de su slot');
      },
    );

    test(
      'cambiar de filtro dentro de la solapa SÍ consulta (composición '
      'nueva, D2/D3 sin cambios)',
      () async {
        final repo = _RepoFalso(resultado: historialCompleto);
        final sut = _vm(repo);
        await sut.montar();
        await sut.cambiarSolapa(VistaReservas.pasadas);
        await sut.cambiarSolapa(VistaReservas.proximas);
        expect(repo.llamadasHistorial, 2);

        await sut.cambiarEspecialidad(9);
        expect(repo.llamadasHistorial, 3,
            reason: 'composición nueva: consulta igual que siempre');
        expect(
          repo.ultimosFiltros,
          filtros(
            especialidadId: 9,
            desde: DateTime(2030, 5, 10),
            orden: OrdenHistorial.ascendente,
          ),
        );
      },
    );

    test(
      'solapa con slot en ERROR se restaura SIN reconsultar (banner '
      'preservado); «Reintentar» SÍ re-consulta (refresco deliberado)',
      () async {
        final repo = _RepoFalso()..rechazo = const ErrorServidor();
        final sut = _vm(repo);
        await sut.montar();
        expect(repo.llamadasHistorial, 1);
        expect(sut.error, 'Ocurrió un problema del servidor.');

        repo
          ..rechazo = null
          ..resultado = [reserva(8, fechaFutura, EstadoReserva.RESERVADO)];
        await sut.cambiarSolapa(VistaReservas.pasadas);
        expect(repo.llamadasHistorial, 2);
        expect(sut.error, isNull, reason: 'Pasadas sí sirvió el listado');

        await sut.cambiarSolapa(VistaReservas.proximas);
        expect(repo.llamadasHistorial, 2,
            reason: 'el slot de Próximas recuerda el error: 0 llamadas');
        expect(sut.error, 'Ocurrió un problema del servidor.',
            reason: 'banner restaurado tal cual servido');
        expect(sut.solapa, VistaReservas.proximas);

        await sut.reintentar();
        expect(repo.llamadasHistorial, 3,
            reason: 'refresco deliberado: consulta SIEMPRE');
        expect(sut.error, isNull);
        expect(ids(sut.reservas), [8]);
      },
    );
  });

  group('opcionesEspecialidad desde el catálogo por contexto (D5)', () {
    test('con catálogo: las referencias del propio contexto', () async {
      final repo = _RepoFalso(catalogo: catalogoDemo);
      final sut = _vm(repo);
      await sut.cargar();
      expect(sut.opcionesEspecialidad, catalogoDemo.especialidades);
    });

    test('sin catálogo (null): vacío (la vista deshabilita el dropdown)',
        () async {
      final repo = _RepoFalso(); // catalogo null ⇒ ApiError en el contexto
      final sut = _vm(repo);
      await sut.cargar();
      expect(sut.opcionesEspecialidad, isEmpty);
    });
  });

  group('PC: historial COMPLETO de la segmentación vacía por corte', () {
    /// El backend/mock con el corte «desde=hoy» NO puede devolver pasadas
    /// (el corte es parte-date); el VM NO re-segmenta (D2: confía en el
    /// contrato) — lo que llega, se muestra.
    test('el VM confía en lo entregado sin segmentar (listado tal cual)',
        () async {
      // «desde=hoy» pero el repo (mock/demo) entregaría TODO el historial:
      // acá la lista embarca próximas Y «pasadas» y el VM NO las corta.
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();
      expect(sut.reservas.length, historialCompleto.length);
    });
  });

  group('reiniciar (cambio de sesión): el VM del shell vuelve a cero', () {
    test(
      'el error de una consulta sin sesión no queda para la sesión nueva: '
      'el próximo montar consulta de nuevo',
      () async {
        final repo = _RepoFalso()
          ..rechazo = const ErrorSesion()
          ..resultado = [reserva(8, fechaFutura, EstadoReserva.RESERVADO)];
        final sut = _vm(repo);
        await sut.montar();
        expect(sut.error, 'No se pudo validar la sesión.');

        // Inicia sesión: el shell reinicia el VM y el banner desaparece.
        repo.rechazo = null;
        sut.reiniciar();
        expect(sut.error, isNull);
        expect(repo.llamadasHistorial, 1, reason: 'reiniciar no consulta');

        await sut.montar();
        expect(repo.llamadasHistorial, 2);
        expect(sut.error, isNull);
        expect(ids(sut.reservas), [8]);

        // Volver a la pestaña con la sesión ya servida no reconsulta.
        await sut.montar();
        expect(repo.llamadasHistorial, 2);
      },
    );

    test('borra el listado, los filtros y la solapa del usuario anterior',
        () async {
      final repo = _RepoFalso(resultado: historialCompleto);
      final sut = _vm(repo);
      await sut.cargar();
      await sut.cambiarSolapa(VistaReservas.pasadas);
      await sut.cambiarEspecialidad(9);
      expect(sut.reservas, isNotEmpty);

      sut.reiniciar();

      expect(sut.reservas, isEmpty);
      expect(sut.solapa, VistaReservas.proximas);
      expect(sut.especialidadSeleccionada, isNull);
      expect(sut.hayFiltrosActivos, isFalse);
      expect(sut.cargando, isFalse);
    });

    test('una consulta de la sesión anterior que llega tarde se descarta',
        () async {
      final lenta = Completer<List<Reserva>>();
      final repo = _RepoFalso(pendiente: lenta);
      final sut = _vm(repo);
      final enVuelo = sut.cargar();

      sut.reiniciar();
      lenta.complete([reserva(8, fechaFutura, EstadoReserva.RESERVADO)]);
      await enVuelo;

      expect(sut.reservas, isEmpty, reason: 'datos de la sesión anterior');
      expect(sut.cargando, isFalse);
    });
  });
}

/// Historial completo de prueba (lo que entrega el repo en el orden dado).
final historialCompleto = [
  reserva(8, fechaFutura, EstadoReserva.RESERVADO),
  reserva(6, pasadaCercana, EstadoReserva.RESERVADO),
  reserva(5, pasadaLejana, EstadoReserva.EMITIDO),
];
