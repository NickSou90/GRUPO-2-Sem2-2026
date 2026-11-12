// Tests del ViewModel de la Historia Clínica (RF-12/RF-13, plan Móvil 7
// §6 M3/§5.4): el swap del default lo cubre la fábrica (M2) — acá el
// detalle-on-demand del VM por-id: ok+cache (expandir N veces = 1 llamada),
// error `ApiError` AISLADO por tarjeta (mensaje tal cual, lista/banner
// global intactos), spinner en vuelo (Completer), guard de reentrada del
// mismo id, Reconstrucción tras error (Reintentar re-consulta), y el guard
// de disposed del patrón de la casa. El fragmento instantáneo en modo
// demo va contra el `ConsultasRepoMock` REAL (M1).
//
// (El test M-1 de `mensajeAlerta` corre en la suite de la VISTA — acá no
// se duplica.)
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/consultas_repo.dart';
import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/domain/models/filtro_historia_clinica.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historia_clinica_movil_view_model.dart';

final ahoraFija = DateTime(2026, 11, 1, 8);

ConsultaClinica consulta(String id, {String pacienteId = 'pac-01'}) =>
    ConsultaClinica(
      id: id,
      pacienteId: pacienteId,
      medico: 'Médico de $id',
      especialidad: 'Terapia',
      fecha: DateTime(2026, 10, 25, 10, 30),
    );

/// Detalle ENRIQUECIDO esperado (RF-13: los 4 campos clínicos complete).
ConsultaClinica detalle(String id) => ConsultaClinica(
  id: id,
  pacienteId: '',
  medico: 'Médico del detalle $id',
  especialidad: 'Terapia',
  fecha: DateTime(2026, 10, 25), // LocalDate / traeHora false
  motivo: 'Motivo de $id.',
  diagnostico: 'Diagnóstico de $id.',
  tratamiento: 'Tratamiento de $id.',
  instrucciones: 'Instrucciones de $id.',
  traeHora: false,
);

/// Fake del repo: el listado fijo + detalles a medida por id (los ids
/// con error LANZAN el ApiError seteado; uno puede quedar PENDIENTE en un
/// Completer para el spinner).
class _RepoFalso implements ConsultasRepo {
  _RepoFalso({required this.consultasBase});

  List<ConsultaClinica> consultasBase;

  /// Si el id está acá, detalleConsulta lanza ese ApiError tal cual
  /// (se setea por campo, cada test arma SU caso).
  Map<String, ApiError> detalleError = {};

  /// Si el id está acá, `detalleConsulta` lanza `ArgumentError` directo
  /// (shape parcial que no mapea — camino del mini-banner amable).
  Set<String> detalleRoto = {};

  Completer<ConsultaClinica>? pendiente;

  int llamadasDetalle = 0;
  final List<String> idsPedidos = [];
  ({
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden,
  })?
  filtrosRecibidos;

  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) {
    filtrosRecibidos = (
      especialidadId: especialidadId,
      desde: desde,
      hasta: hasta,
      orden: orden,
    );
    return Future.value(consultasBase);
  }

  @override
  Future<List<Especialidad>> listarEspecialidades() async => const [];

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) async => null;

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) async {
    llamadasDetalle++;
    idsPedidos.add(consultaId);
    final error = detalleError[consultaId];
    if (error != null) throw error;
    if (detalleRoto.contains(consultaId)) {
      // El mapper estático del modelo es quien lanza; el fake lo replica.
      throw ArgumentError(
        'El detalle RF-13 recibido no trae id (Long) o fecha (LocalDate) '
        'válida.',
      );
    }
    final futuro = pendiente;
    if (futuro != null) return futuro.future;
    return detalle(consultaId);
  }
}

HistoriaClinicaMovilViewModel _vm(_RepoFalso repo) =>
    HistoriaClinicaMovilViewModel(repositorio: repo, pacienteId: 'pac-01');

/// Arranca el VM con la carga inicial ya resuelta.
Future<HistoriaClinicaMovilViewModel> _vmListo(_RepoFalso repo) async {
  final vm = _vm(repo);
  await vm.cargar();
  return vm;
}

void main() {
  test(
    'actualiza el listado con filtros por especialidad, fecha y orden',
    () async {
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
      final vm = await _vmListo(repo);
      final desde = DateTime(2026, 10, 1);
      final hasta = DateTime(2026, 10, 31);

      await vm.actualizarFiltros(
        especialidadId: 12,
        desde: desde,
        hasta: hasta,
        orden: OrdenConsultasHistoria.ascendente,
      );

      expect(repo.filtrosRecibidos, (
        especialidadId: 12,
        desde: desde,
        hasta: hasta,
        orden: OrdenConsultasHistoria.ascendente,
      ));
      expect(vm.cargando, isFalse);
      expect(vm.error, isNull);
    },
  );

  group('detalle-on-demand · ok + cache (§5.4: expandir N veces = 1 HTTP)', () {
    test('primera expansión consulta el detalle y el VM EXPONE la '
        'enriquecida (campos completos)', () async {
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
      final vm = await _vmListo(repo);

      expect(vm.consulta('cons-01'), isNull); // aún sin expandir
      expect(vm.cargandoDetalle('cons-01'), isFalse);

      await vm.cargarDetalles('cons-01');

      expect(repo.llamadasDetalle, 1);
      expect(repo.idsPedidos, ['cons-01']);
      expect(vm.cargandoDetalle('cons-01'), isFalse);
      expect(vm.errorDetalle('cons-01'), isNull);
      final enriquecida = vm.consulta('cons-01');
      expect(enriquecida, isNotNull);
      expect(enriquecida!.motivo, 'Motivo de cons-01.');
      expect(enriquecida.tratamiento, 'Tratamiento de cons-01.');
      expect(enriquecida.instrucciones, 'Instrucciones de cons-01.');
      expect(enriquecida.traeHora, isFalse); // RF-13 LocalDate
    });

    test(
      'segunda expansión del MISMO id: NO re-consulta (cache por id)',
      () async {
        final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
        final vm = await _vmListo(repo);

        await vm.cargarDetalles('cons-01');
        await vm.cargarDetalles('cons-01');
        await vm.cargarDetalles('cons-01');

        expect(repo.llamadasDetalle, 1, reason: 'cacheada: idempotente');
      },
    );

    test('consultas (el renglón base) NUNCA cambia con el detalle', () async {
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
      final vm = await _vmListo(repo);
      final base = vm.consultas;

      await vm.cargarDetalles('cons-01');

      expect(vm.consultas.map((c) => c.id), base.map((c) => c.id));
      expect(vm.consultas.single.motivo, isNull); // sigue la base
    });
  });

  group('detalle-on-demand · error AISLADO por tarjeta (§5.4)', () {
    test('ApiError → errorDetalle en mensajeDeBackend TAL CUAL; la lista y '
        'el banner global quedan intactos', () async {
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
      final vm = await _vmListo(repo);
      repo.detalleError['cons-01'] = const ErrorServidor(
        'La consulta no existe o no es de tu titularidad.',
        404,
      );

      await vm.cargarDetalles('cons-01');

      expect(
        vm.errorDetalle('cons-01'),
        'La consulta no existe o no es de tu titularidad.',
      );
      // Aislamiento: el error del DETALLE no toca nada global.
      expect(vm.error, isNull);
      expect(vm.consultas, hasLength(1)); // lista intacta
      expect(vm.consulta('cons-01'), isNull); // sin enriquecido fantasma
      expect(vm.cargandoDetalle('cons-01'), isFalse); // finally
      expect(repo.llamadasDetalle, 1);
    });

    test('el fallo es POR id: la otra tarjeta queda a cero', () async {
      final repo = _RepoFalso(
        consultasBase: [consulta('cons-01'), consulta('cons-02')],
      );
      final vm = await _vmListo(repo);
      repo.detalleError['cons-02'] = const ErrorSesion(
        'Sesión armada. Lotus.',
        403,
      );

      await vm.cargarDetalles('cons-02');

      expect(vm.errorDetalle('cons-02'), 'Sesión armada. Lotus.');
      expect(vm.errorDetalle('cons-01'), isNull);
      expect(vm.cargandoDetalle('cons-01'), isFalse);
    });

    test('Reintentar: tras el error, una nueva llamada re-consulta; el '
        'éxito limpia el banner del tile y cachea', () async {
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
      final vm = await _vmListo(repo);
      repo.detalleError['cons-01'] = const ErrorServidor();

      await vm.cargarDetalles('cons-01');
      expect(vm.errorDetalle('cons-01'), 'Ocurrió un problema del servidor.');

      repo.detalleError.remove('cons-01');
      await vm.cargarDetalles('cons-01'); // mismo camino que el callback

      expect(vm.errorDetalle('cons-01'), isNull);
      expect(vm.consulta('cons-01'), isNotNull);
      expect(repo.llamadasDetalle, 2);
      expect(repo.idsPedidos, ['cons-01', 'cons-01']);
    });

    test(
      'guard disposed: el detalle que resuelve DESPUÉS no explota',
      () async {
        final enVuelo = Completer<ConsultaClinica>();
        final repo = _RepoFalso(consultasBase: [consulta('cons-01')])
          ..pendiente = enVuelo;
        final vm = await _vmListo(repo);
        var notificaciones = 0;
        vm.addListener(() => notificaciones++);

        final enVueloDetalle = vm.cargarDetalles('cons-01');
        expect(vm.cargandoDetalle('cons-01'), isTrue);
        vm.dispose();

        enVuelo.complete(detalle('cons-01'));
        await enVueloDetalle; // NO debe explotar (notify guardado)

        expect(notificaciones, 1, reason: 'solo el arranque notificó');
      },
    );
  });

  group('detalle-on-demand · spinner y guard de reentrada', () {
    test(
      'cargandoDetalle true en pleno vuelo (Completer) / false al terminar',
      () async {
        final enVuelo = Completer<ConsultaClinica>();
        final repo = _RepoFalso(consultasBase: [consulta('cons-01')])
          ..pendiente = enVuelo;
        final vm = await _vmListo(repo);

        final consultaEnVuelo = vm.cargarDetalles('cons-01');
        expect(vm.cargandoDetalle('cons-01'), isTrue);

        enVuelo.complete(detalle('cons-01'));
        await consultaEnVuelo;
        expect(vm.cargandoDetalle('cons-01'), isFalse);
        expect(vm.consulta('cons-01'), isNotNull);
      },
    );

    test('doble llamada del MISMO id en vuelo: la segunda se ignora (la '
        'primera repite todo el pipeline — guard de la casa)', () async {
      final enVuelo = Completer<ConsultaClinica>();
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')])
        ..pendiente = enVuelo;
      final vm = await _vmListo(repo);

      final primera = vm.cargarDetalles('cons-01');
      await vm.cargarDetalles('cons-01'); // en vuelo la primera: ignorada

      expect(repo.llamadasDetalle, 1);
      enVuelo.complete(detalle('cons-01'));
      await primera;
      expect(vm.consulta('cons-01'), isNotNull);
      expect(vm.cargandoDetalle('cons-01'), isFalse);
    });
  });

  group('modo demo (mock REAL de M1): el detalle es INSTANTÁNEO', () {
    test(
      'expandir un seed del demo trae los campos sin HTTP (mock completo)',
      () async {
        final mock = ConsultasRepoMock(ahora: () => ahoraFija);
        final vm = HistoriaClinicaMovilViewModel(repositorio: mock);
        await vm.cargar();

        final idSemilla = vm.consultas.first.id; // 'cons-01'
        await vm.cargarDetalles(idSemilla);

        final enriquecida = vm.consulta(idSemilla);
        expect(enriquecida, isNotNull);
        expect(enriquecida!.motivo, isNotEmpty);
        expect(enriquecida.tieneDetallesClinicos, isTrue);
        expect(enriquecida.traeHora, isTrue); // seeds con hora real
        expect(vm.errorDetalle(idSemilla), isNull);
      },
    );
  });

  group('detalle-on-demand · ArgumentError (shape parcial, revisión M1)', () {
    test('detalle que no mapea → MENSAJE AMABLE FIJO aislado por tarjeta '
        '(sin texto técnico), global/lista intactos y sin fantasma', () async {
      final repo = _RepoFalso(consultasBase: [consulta('cons-01')]);
      final vm = await _vmListo(repo);
      repo.detalleRoto.add('cons-01');

      await vm.cargarDetalles('cons-01');

      // Mensaje humanizado FIJO (nunca el `detail` técnico del
      // ArgumentError) — aislado por tarjeta.
      expect(
        vm.errorDetalle('cons-01'),
        'El detalle de esta consulta no llegó bien.',
      );
      expect(vm.error, isNull); // banner global intacto
      expect(vm.consultas, hasLength(1)); // lista intacta
      expect(vm.consulta('cons-01'), isNull); // sin enriquecido fantasma
      expect(vm.cargandoDetalle('cons-01'), isFalse); // finally corrió
      expect(repo.llamadasDetalle, 1);
    });

    test('el amable es POR tarjeta: la otra queda a cero', () async {
      final repo = _RepoFalso(
        consultasBase: [consulta('cons-01'), consulta('cons-02')],
      );
      final vm = await _vmListo(repo);
      repo.detalleRoto.add('cons-02');

      await vm.cargarDetalles('cons-02');

      expect(
        vm.errorDetalle('cons-02'),
        'El detalle de esta consulta no llegó bien.',
      );
      expect(vm.errorDetalle('cons-01'), isNull);
    });
  });
}
