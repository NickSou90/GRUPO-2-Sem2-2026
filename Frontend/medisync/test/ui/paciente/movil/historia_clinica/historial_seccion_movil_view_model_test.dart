// Tests del loader de la sección RF-10 de la tab «Historia» (plan Móvil
// 6 §6 M2, contrato §5.3): secuencia EXACTA de hidratación (historial
// 1× → catálogo 1× → turnos 1×, contando llamadas y ORDEN relativo),
// semilla = SOLO la porción pasadas del historial armado (estados/
// fechas variadas, aserciones explícitas de `VistaReserva`),
// `mensajeDeBackend` tal cual en el banner (RNF-09), `cargando` false en
// `finally`, lecturas hechas que QUEDAN al fallar (semilla previa no se
// descarta), guard de disposed (patrón del portal) y determinismo del
// spinner.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historial_seccion_movil_view_model.dart';

/// Fechas lejanas al reloj real del test (202x/2030): las «vencidas» y
/// las «futuras» no cambian con la fecha de corrida.
final pasadaLejana = DateTime(2020, 5, 10, 9, 30);
final pasadaCercana = DateTime(2021, 3, 2, 14, 15);
final fechaFutura = DateTime(2030, 2, 20, 8, 0);

const especialidadDemo = 3;

/// Turno CON nombres (demo-shaped) para aserciones de contexto.
const turnoNombres = TurnoReservable(
  id: 1,
  medicoId: 1,
  especialidadId: especialidadDemo,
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

const catalogoDemo = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(
      id: especialidadDemo,
      nombre: 'Cardiología',
      requierePase: true,
    ),
  ],
  consultorios: [],
);

/// `Reserva` de prueba: id + fecha + estado (turno/especialidad fijos).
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
      especialidadId: especialidadDemo,
    );

/// Historial armado con TODOS los casos de la segmentación F4: un
/// RESERVADO a futuro (sale), una RESERVADO vencida, una CANCELADA
/// futura, una EMITIDA pasada y una CANCELADA vencida (mezclado: el
/// orden del historial completo que ENTREGA el contrato).
final historialCompleto = [
  reserva(11, fechaFutura, EstadoReserva.RESERVADO),
  reserva(10, pasadaCercana, EstadoReserva.RESERVADO),
  reserva(9, fechaFutura, EstadoReserva.CANCELADO),
  reserva(8, pasadaLejana, EstadoReserva.EMITIDO),
  reserva(5, pasadaLejana, EstadoReserva.CANCELADO),
];

/// La porción «pasadas» esperada de [historialCompleto] (orden COMO
/// LLEGA — helper M1 `pasadasDelHistorial`).
final idsPasadasEsperadas = [10, 9, 8, 5];

List<int> ids(List<VistaReserva> lista) =>
    lista.map((vista) => vista.reserva.id).toList();

/// Repo falso con CONTADOR y ORDEN (§6 M2): cada firma del camino de
/// hidratación anota su llamada (`historial → catalogo → turnos`; el
/// orden es la lista de nombres en que se llamaron), puede lanzar el
/// `ApiError` fijado POR PASO y el historial puede quedar PENDIENTE (un
/// `Completer` para probar el spinner en pleno vuelo y el guard de
/// disposed). Las demás firmas D-5 (wizard/grupo) jamás las toca este VM.
class _RepoFalso implements ReservaRepo {
  _RepoFalso({
    this.historial = const <Reserva>[],
    this.pendienteHistorial,
    this.rechazoHistorial,
    this.rechazoCatalogo,
  });

  List<Reserva> historial;

  /// Contexto fijo del fake: el catálogo y los turnos no se arman por
  /// caso (el loader solo los EXPONE — las aserciones van sobre estas
  /// instancias mismas).
  CatalogoReserva catalogo = catalogoDemo;
  List<TurnoReservable> turnos = const [turnoNombres];

  /// Historial pendiente en pleno vuelo (spinner / guard disposed).
  Completer<List<Reserva>>? pendienteHistorial;

 /// Si no es null, ESE paso lanza tal cual (RNF-09). Sin `rechazoTurnos`
 /// a propósito: la secuencia CORTA en el primer paso que falla (F5), así
 /// que con el catálogo rechazado los turnos jamás se llaman — un
 /// rechazo de turnos es inalcanzable con este camino y no se teste.
 ApiError? rechazoHistorial;
 ApiError? rechazoCatalogo;

  int llamadasHistorial = 0;
  int llamadasCatalogo = 0;
  int llamadasTurnos = 0;

  /// Orden relativo de llamadas: 'historial', 'catalogo', 'turnos'.
  final orden = <String>[];

  String? ultimoPaciente;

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
    orden.add('historial');
    llamadasHistorial++;
    ultimoPaciente = pacienteId;
    final rechazo = rechazoHistorial;
    if (rechazo != null) throw rechazo;
    final futuro = pendienteHistorial;
    if (futuro != null) return futuro.future;
    return Future.value(historial);
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() {
    orden.add('catalogo');
    llamadasCatalogo++;
    final rechazo = rechazoCatalogo;
    if (rechazo != null) throw rechazo;
    return Future.value(catalogo);
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() {
    orden.add('turnos');
    llamadasTurnos++;
    return Future.value(turnos);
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
      throw UnimplementedError('el loader no toca la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      throw UnimplementedError('el loader no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('el loader no pide datos del paciente');

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('el loader usa historialReservasPaciente');
}

HistorialSeccionMovilViewModel _vm(
  _RepoFalso repo, {
  String pacienteId = 'pac-77',
}) =>
    HistorialSeccionMovilViewModel(repositorio: repo, pacienteId: pacienteId);

void main() {
  group('carga OK: secuencia EXACTA + semilla = porción pasadas', () {
    test('historial 1× con el pacienteId dado → catálogo 1× → turnos 1× '
        '(orden relativo)', () async {
      final repo = _RepoFalso(historial: historialCompleto);
      final vm = _vm(repo, pacienteId: 'pac-77');

      await vm.cargar();

      expect(repo.llamadasHistorial, 1);
      expect(repo.llamadasCatalogo, 1);
      expect(repo.llamadasTurnos, 1);
      expect(repo.ultimoPaciente, 'pac-77'); // RN-08: viaja al repo
      expect(repo.orden, ['historial', 'catalogo', 'turnos']);
    });

    test('semillaPasadas SOLO pasadas, orden como llega, nombres por '
        'contexto y estados reales por fila', () async {
      final repo = _RepoFalso(historial: historialCompleto);
      final vm = _vm(repo);

      expect(vm.semillaPasadas, isNull, reason: 'null hasta `listo`');
      await vm.cargar();

      final semilla = vm.semillaPasadas;
      expect(semilla, isNotNull);
      // SOLO la porción pasadas (el RESERVADO a futuro 11 es «próxima»).
      expect(ids(semilla!), idsPasadasEsperadas);
      expect(ids(semilla), isNot(contains(11)));
      // Aserción explícita de VistaReserva: contexto resuelto.
      final emitida = semilla.firstWhere((v) => v.reserva.id == 8);
      expect(emitida.especialidad, 'Terapia'); // nombre del turno 1
      expect(emitida.medico, 'Dr. Orlando Fernández');
      expect(emitida.consultorio, 'Consultorio 5');
      expect(emitida.etiquetaEstado, 'Emitida'); // ESTADO real, fila a fila
      final vencidaConfirmada = semilla.firstWhere((v) => v.reserva.id == 10);
      expect(vencidaConfirmada.etiquetaEstado, 'Confirmada');
    });

    test('turnos y catálogo quedan expuestos tras la hidratación', () async {
      final repo = _RepoFalso(historial: historialCompleto);
      final vm = _vm(repo);
      await vm.cargar();

      // El getter de turnos devuelve una VISTA no modificable (patrón de
      // la casa): el contenido es el del repo, la instancia es nueva.
      expect(vm.turnos, repo.turnos);
      expect(vm.turnos.length, 1);
      expect(vm.catalogo, same(repo.catalogo)); // instancia tal cual
      expect(vm.error, isNull);
      expect(vm.cargando, isFalse);
    });
  });

  group('error en la PRIMERA lectura (401): banner + sin semilla', () {
    test('error = mensajeDeBackend tal cual; semilla null; cargando false '
        '(finally); la secuencia CORTA (sin catálogo/turnos)', () async {
      const mensaje = 'Tu sesión expiró. Ingresá de nuevo.';
      final repo = _RepoFalso(
        historial: historialCompleto,
        rechazoHistorial: const ErrorSesion(mensaje, 401),
      );
      final vm = _vm(repo);

      await vm.cargar();

      expect(vm.error, mensaje); // tal cual — jamás reempaquetado
      expect(vm.semillaPasadas, isNull);
      expect(vm.turnos, isEmpty);
      expect(vm.catalogo, isNull);
      expect(repo.llamadasHistorial, 1);
      expect(repo.llamadasCatalogo, 0, reason: 'secuencia cortada');
      expect(repo.llamadasTurnos, 0);
      expect(vm.cargando, isFalse, reason: 'finally corre SIEMPRE');
    });
  });

  group('error en el CONTEXTO (2° paso): banner + lecturas hechas quedan',
      () {
    test('catálogo rechaza: banner, turnos NUNCA llamados, semilla NO se '
        'genera (null) — la vista muestra el banner', () async {
      final repo = _RepoFalso(
        historial: historialCompleto,
        rechazoCatalogo: const ErrorServidor(),
      );
      final vm = _vm(repo);

      await vm.cargar();

      expect(vm.error, 'Ocurrió un problema del servidor.');
      expect(vm.semillaPasadas, isNull);
      expect(repo.llamadasHistorial, 1); // la lectura hecha QUEDA hecha
      expect(repo.llamadasCatalogo, 1);
      expect(repo.llamadasTurnos, 0, reason: 'secuencia cortada');
      expect(vm.cargando, isFalse);
    });
  });

  group('reintentar (F5)', () {
    test('tras error completo: banner null, semilla lista, TODA la '
        'secuencia repetida', () async {
      const mensaje = 'No se pudo conectar con el servidor.';
      final repo = _RepoFalso(historial: historialCompleto)
        ..rechazoHistorial = const ErrorConexion(mensaje);
      final vm = _vm(repo);

      await vm.cargar();
      expect(vm.error, mensaje);

      repo.rechazoHistorial = null;
      await vm.reintentar(); // repite TODA la hidratación

      expect(vm.error, isNull);
      expect(ids(vm.semillaPasadas!), idsPasadasEsperadas);
      expect(repo.llamadasHistorial, 2);
      expect(repo.llamadasCatalogo, 1);
      expect(repo.llamadasTurnos, 1);
      // El reintento repite la secuencia COMPLETA — los tres ÚLTIMOS
      // pasos son 'historial → catalogo → turnos' (el primero falló solo
      // en historial).
      expect(repo.orden, [
        'historial', // falló
        'historial', // reintento
        'catalogo',
        'turnos',
      ]);
      expect(vm.cargando, isFalse);
    });

    test('reintento que VUELVE a fallar: banner nuevo y la semilla '
        'ANTERIOR no se descarta (listo conserva lo último)', () async {
      final repo = _RepoFalso(historial: historialCompleto);
      final vm = _vm(repo);

      await vm.cargar(); // primera carga OK
      final semillaVigente = vm.semillaPasadas;
      expect(semillaVigente, isNotNull);

      repo.rechazoHistorial = const ErrorServidor();
      await vm.reintentar();

      expect(vm.error, 'Ocurrió un problema del servidor.');
      expect(vm.semillaPasadas, isNotNull); // NO se descarta
      expect(ids(vm.semillaPasadas!), ids(semillaVigente!));
      expect(vm.cargando, isFalse);
    });
  });

  group('guard de disposed (patrón del portal/F5)', () {
    test('carga que resuelve DESPUÉS del dispose: no notifica ni explota '
        '(el estado interno SÍ puede avanzar — como F5 — pero sin '
        'oyentes vivos que lo oigan)',
        () async {
      final marcarTerminada = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        historial: historialCompleto,
        pendienteHistorial: marcarTerminada,
      );
      final vm = _vm(repo);
      var notificaciones = 0;
      vm.addListener(() => notificaciones++);

      final consulta = vm.cargar();
      final alVolar = vm.cargando;
      vm.dispose();

      marcarTerminada.complete(historialCompleto);
      await consulta; // NO debe explotar (notify guardado)

      expect(alVolar, isTrue);
      expect(notificaciones, 1, reason: 'solo el arranque notificó');
    });

    test('carga que FALLA después del dispose: ni banner con oyentes '
        'muertos', () async {
      final marcarTerminada = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        historial: historialCompleto,
        pendienteHistorial: marcarTerminada,
      );
      final vm = _vm(repo);
      var notificaciones = 0;
      vm.addListener(() => notificaciones++);

      final consulta = vm.cargar();
      vm.dispose();

      // El rechazo viaja por el futuro CAPTURADO al arrancar.
      marcarTerminada.completeError(const ErrorServidor());
      await consulta;

      expect(notificaciones, 1, reason: 'ni el fallo notifica');
    });
  });

  group('determinismo del spinner', () {
    test('cargando true mientras vuela la hidratación / false al terminar',
        () async {
      // Con historial PENDIENTE (Completer): el rechazo sincrónico del
      // fake resolvería entes del primer `expect` del caller — el vuelo
      // se simula con un futuro no resuelto, como en las suites de los
      // VMs del plan 5.
      final enVuelo = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        historial: historialCompleto,
        pendienteHistorial: enVuelo,
      );
      final vm = _vm(repo);

      final consulta = vm.cargar();
      expect(vm.cargando, isTrue, reason: 'visible antes de resolver');
      expect(vm.error, isNull);

      enVuelo.complete(historialCompleto);
      await consulta;
      expect(vm.cargando, isFalse);
      expect(vm.error, isNull);
    });
  });

  group(
    'guard de reentrada (revisión plan móvil 6): en vuelo ⇒ llamada ignorada',
    () {
      test('(a) dos reintentar seguidos con la primera EN VUELO: UNA sola '
          'secuencia de hidratación y converge en semilla', () async {
        final enVuelo = Completer<List<Reserva>>();
        final repo = _RepoFalso(
          historial: historialCompleto,
          pendienteHistorial: enVuelo,
        );
        final vm = _vm(repo);
        var notificaciones = 0;
        vm.addListener(() => notificaciones++);

        final primera = vm.reintentar();
        expect(vm.cargando, isTrue, reason: 'la primera en vuelo');
        final ordenEnVuelo = [...repo.orden];

        // La SEGUNDA (en vuelo la primera): ignorada ENTERA — ni un paso
        // de repo, ni notify, ni reinicio del estado (_cargando sigue true).
        await vm.reintentar();
        expect(repo.orden, ordenEnVuelo, reason: 'ningún paso extra');
        expect(vm.cargando, isTrue, reason: 'la en vuelo sigue');
        expect(vm.error, isNull);

        // La única en vuelo resuelve → TODO el estado converge en su resultado.
        enVuelo.complete(historialCompleto);
        await primera;
        expect(vm.cargando, isFalse);
        expect(vm.error, isNull);
        expect(ids(vm.semillaPasadas!), idsPasadasEsperadas);

        // Falso: UNA sola secuencia completa (historial→catalogo→turnos).
        expect(repo.llamadasHistorial, 1);
        expect(repo.llamadasCatalogo, 1);
        expect(repo.llamadasTurnos, 1);
        // Notificaciones: arranque + resolución del finally (la llamada
        // ignorada notificó NADA).
        expect(notificaciones, 2);
      });

      test('(a·error) la única en vuelo FALLA: banner seteado UNA vez y '
          'converge en error; la ignorada no suma nada', () async {
        final enVuelo = Completer<List<Reserva>>();
        final repo = _RepoFalso(
          historial: historialCompleto,
          pendienteHistorial: enVuelo,
        );
        final vm = _vm(repo);

        final primera = vm.reintentar();
        await vm.reintentar(); // en vuelo la primera: ignorada

        enVuelo.completeError(const ErrorServidor());
        await primera;

        expect(vm.error, 'Ocurrió un problema del servidor.');
        expect(vm.semillaPasadas, isNull);
        expect(vm.cargando, isFalse, reason: 'finally de la única en vuelo');
        expect(repo.llamadasHistorial, 1);
        expect(repo.llamadasCatalogo, 0, reason: 'la secuencia cortó ahí');
      });

      test('(b) llamada POSTERIOR al terminar SÍ pasa (nueva hidratación '
          'completa, nada pegado)', () async {
        final repo = _RepoFalso(historial: historialCompleto);
        final vm = _vm(repo);

        await vm.cargar();
        expect(repo.orden, ['historial', 'catalogo', 'turnos']);
        expect(ids(vm.semillaPasadas!), idsPasadasEsperadas);

        // El guard es POR hidratación en vuelo, no un cerrojo para siempre:
        // la siguiente llamada vuelve a repetir TODO el pipeline.
        await vm.reintentar();
        expect(repo.llamadasHistorial, 2);
        expect(repo.orden, [
          'historial',
          'catalogo',
          'turnos',
          'historial', // segunda hidratación COMPLETA
          'catalogo',
          'turnos',
        ]);
        expect(ids(vm.semillaPasadas!), idsPasadasEsperadas);
        expect(vm.cargando, isFalse);
      });
    },
  );
}
