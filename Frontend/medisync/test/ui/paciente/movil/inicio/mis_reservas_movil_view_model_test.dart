// Tests del VM móvil RF-10 (plan Móvil 5 §6 M2, firma §5.3): semilla del
// portal sin filtros (cero HTTP), consulta única con los parámetros
// pedidos, duplicado reconsulta, error F5 (banner + lista previa intacta),
// limpiar sin consulta, reintento con filtros vigentes, segmentación
// exacta a F4 y opciones del dropdown por contexto del catálogo.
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
/// toca este VM (acá no hay catálogo/turnos/wizard).
class _RepoFalso implements ReservaRepo {
  _RepoFalso({this.resultado = const <Reserva>[], this.pendiente});

  /// Lista a devolver (armada a mano por cada caso).
  List<Reserva> resultado;

  /// Si no es null, la PRÓXIMA consulta lanza tal cual (RNF-09).
  ApiError? rechazo;

  /// Si no es null, la consulta devuelve este futuro (para probar el
  /// `cargando` en pleno vuelo).
  Completer<List<Reserva>>? pendiente;

  int llamadas = 0;
  String? ultimoPacienteId;
  FiltroHistorialReservas? ultimosFiltros;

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
  Future<CatalogoReserva> cargarCatalogo() =>
      throw UnimplementedError('el VM RF-10 no toca el catálogo');

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      throw UnimplementedError('el VM RF-10 no lista turnos');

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

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('el VM solo consulta con filtros');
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
}
