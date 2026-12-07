// Tests del MONTAJE COMPARTIDO del VM del portal (plan web §6 M5, D10-por-
// tal): `InicioPacienteMovilViewModel.montar()` es la entrada de montaje
// de la tarjeta «Próxima consulta» del ESCRITORIO (el shell construye la
// ÚNICA instancia con vida del router y la vista la llama en cada
// `initState`). Semántica de PRIMERA VEZ: la primera llamada dispara
// `cargar()` (1 lectura del historial); toda llamada posterior NO opera
// (ni reconsulta ni notifica) — con datos servidos, con resultado vacío e
// incluso tras un `ApiError` asimilado por la carga. La cara móvil NO
// cambia: sigue llamando `cargar()` directo con SU propio VM (los tests
// del móvil cubren esa entrada en `test/ui/paciente/movil/`).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view_model.dart';

/// Repo falso CONTADO del portal: la lectura del historial (`obtenerReser-
/// vasPaciente`) es la métrica del test (D10-portal) y el CONTEXTO de
/// nombres (catálogo + turnos) delega al mock demo (la presentación
/// resuelve por contexto — nada hardcodeado).
class _RepoContado implements ReservaRepo {
  _RepoContado(this.reservas, {this.rechazo});

  List<Reserva> reservas;

  /// Si no es null, la lectura del historial lanza este `ApiError` (D8: la
  /// carga asimila el error y termina igual → el flag de primera vez
  /// queda marcado igual).
  final ApiError? rechazo;

  /// Lecturas del historial contadas (la métrica del montaje compartido).
  int llamadasHistorial = 0;

  /// Si no es null, la PRÓXIMA lectura del historial espera este futuro.
  Completer<List<Reserva>>? pendiente;

  final ReservaRepo _contexto = ReservaRepoMock();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async {
    llamadasHistorial++;
    final error = rechazo;
    if (error != null) throw error;
    final futuro = pendiente;
    if (futuro != null) {
      pendiente = null;
      return futuro.future;
    }
    return List.unmodifiable(reservas);
  }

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
  }) async =>
      List.unmodifiable(reservas);

  @override
  Future<CatalogoReserva> cargarCatalogo() => _contexto.cargarCatalogo();

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      _contexto.listarTurnosHabilitados();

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
      _contexto.horariosDeTurno(turno);

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      _contexto.confirmarReserva(turnoId: turnoId, fecha: fecha, hora: hora);

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _contexto.datosDelPaciente();
}

/// Reserva RESERVADO (D8: próxima = RESERVADO ∧ fecha ≥ hoy) del turno-1
/// del demo, con fecha RELATIVA al reloj del VM (inyectable: el corte
/// «≥ hoy» queda determinista en el test).
/// `ahora` fija el reloj del corte (determinismo del test).
final DateTime _ahoraFija = DateTime(2026, 11, 7, 9);

Reserva _reserva(int id, int dias, int hora, {int? numero}) => Reserva(
      id: id,
      turnoId: 1,
      fecha: _ahoraFija.add(Duration(days: dias, hours: hora - _ahoraFija.hour)),
      numeroEnTurno: numero ?? 1,
      estado: EstadoReserva.RESERVADO,
      medicoId: 1,
      especialidadId: 1,
      pacienteId: 1,
    );

void main() {
  test(
    'montar() dos veces sobre un VM fresco = UNA sola carga '
    '(1 llamada a obtenerReservasPaciente)',
    () async {
      final repo = _RepoContado([_reserva(74921, 2, 10, numero: 7)]);
      final vm = InicioPacienteMovilViewModel(
        repositorio: repo,
        ahora: () => _ahoraFija,
      );
      addTearDown(vm.dispose);

      // Primer montaje: la entrada dispara `cargar()` → 1 consulta.
      await vm.montar();
      expect(
        repo.llamadasHistorial,
        1,
        reason: 'el PRIMER montaje consulta el historial UNA vez',
      );
      expect(vm.proximaConsulta, isNotNull);
      expect(vm.cargando, isFalse);

      // Segundo montaje sobre el MISMO VM: primera-carga-única → NO opera.
      await vm.montar();
      expect(
        repo.llamadasHistorial,
        1,
        reason: 'el segundo montaje NO reconsulta (0 llamadas nuevas)',
      );
    },
  );

  test(
    'montar() cuando el VM ya tiene datos → 0 llamadas nuevas, 0 '
    'notificaciones y estado preservado (la tarjeta queda servida)',
    () async {
      final proxima = _reserva(74921, 2, 10, numero: 7);
      final repo = _RepoContado([proxima]);
      final vm = InicioPacienteMovilViewModel(
        repositorio: repo,
        ahora: () => _ahoraFija,
      );
      addTearDown(vm.dispose);

      await vm.montar(); // primera carga: datos servidos.
      final antes = vm.proximaConsulta;

      var notificaciones = 0;
      vm.addListener(() => notificaciones++);

      // Remontaje con datos: no operar (ni reconsulta ni notifica).
      await vm.montar();
      expect(
        repo.llamadasHistorial,
        1,
        reason: 'el remontaje con datos no consulta de nuevo',
      );
      expect(
        notificaciones,
        0,
        reason: 'el remontaje NO notifica (el estado no cambió)',
      );
      // Estado preservado: MISMA consulta (misma instancia de `VistaReserva`,
      // el corte próximas del portal no se recorre). Desde la ETA 4 del plan
      // móvil 10 el único observable de la segmentación es `proximaConsulta`
      // (los getters de listas completas de la hoja murieron con ella).
      expect(vm.proximaConsulta, same(antes));
    },
  );

  test(
    'montar() tras una carga con ApiError ASIMILADO (D8) → 0 llamadas '
    'nuevas: el flag de primera-carga-única se marca igual',
    () async {
      final repo = _RepoContado(
        const [],
        rechazo: const ErrorServidor(),
      );
      final vm = InicioPacienteMovilViewModel(
        repositorio: repo,
        ahora: () => _ahoraFija,
      );
      addTearDown(vm.dispose);

      // Primera carga: ApiError asimilado → estado vacío SIN romper.
      await vm.montar();
      expect(repo.llamadasHistorial, 1);
      expect(vm.cargando, isFalse);
      expect(vm.proximaConsulta, isNull);

      // El remontaje NO reconsulta: "ya consultó una vez" incluye el caso
      // consultado con error asimilado.
      await vm.montar();
      expect(
        repo.llamadasHistorial,
        1,
        reason: 'el remontaje tras ApiError tampoco reconsulta',
      );
    },
  );

  test(
    'refrescar() actualiza el resumen después de una reserva nueva',
    () async {
      final repo = _RepoContado(const []);
      final vm = InicioPacienteMovilViewModel(
        repositorio: repo,
        ahora: () => _ahoraFija,
      );
      addTearDown(vm.dispose);

      await vm.montar();
      expect(vm.reservasProximas, isEmpty);

      repo.reservas = [
        for (var i = 0; i < 4; i++) _reserva(74921 + i, i + 1, 10),
      ];
      await vm.refrescar();

      expect(repo.llamadasHistorial, 2);
      expect(vm.reservasProximas, hasLength(4));
    },
  );

  test(
    'reiniciar (cambio de sesión) borra el resumen y el próximo montar '
    'vuelve a consultar',
    () async {
      final repo = _RepoContado([_reserva(74921, 2, 10)]);
      final vm = InicioPacienteMovilViewModel(
        repositorio: repo,
        ahora: () => _ahoraFija,
      );
      addTearDown(vm.dispose);
      await vm.montar();
      expect(vm.proximaConsulta, isNotNull);

      repo.reservas = const [];
      vm.reiniciar();
      expect(vm.proximaConsulta, isNull, reason: 'datos del usuario anterior');
      expect(repo.llamadasHistorial, 1, reason: 'reiniciar no consulta');

      await vm.montar();
      expect(repo.llamadasHistorial, 2);
      expect(vm.proximaConsulta, isNull);
      expect(vm.cargando, isFalse);
    },
  );

  test(
    'una carga de la sesión anterior que llega después de reiniciar se '
    'descarta',
    () async {
      final lenta = Completer<List<Reserva>>();
      final repo = _RepoContado(const [])..pendiente = lenta;
      final vm = InicioPacienteMovilViewModel(
        repositorio: repo,
        ahora: () => _ahoraFija,
      );
      addTearDown(vm.dispose);
      final enVuelo = vm.montar();

      vm.reiniciar();
      lenta.complete([_reserva(74921, 2, 10)]);
      await enVuelo;

      expect(vm.proximaConsulta, isNull);
      await vm.montar();
      expect(repo.llamadasHistorial, 2, reason: 'la sesión nueva sí consulta');
    },
  );
}
