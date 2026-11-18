// Widget tests del portal de ESCRITORIO del paciente (RF-10 web, plan §6
// M5): la tarjeta «Próxima consulta» se hidrata con el MISMO
// `InicioPacienteMovilViewModel` del portal móvil (D8) y el repo
// COMPARTIDO del shell — presentación `VistaReserva` con nombres por
// CONTEXTO (turno del demo, regla 1 de AGENTS.md: nada hardcodeado), fecha
// larga es-UY de `fechas_es` (no el day/month/year crudo), badge del estado
// (`EstadoReserva.etiqueta`) y CTA «Ver todas mis reservas» a la pestaña
// «Reservas» (`/paciente/reservas-vigentes`, D1: el id/ruta se conservan).
// ApiError del repo DEGRADA a estado vacío sin romper el resto del portal.
// Además cubre la carga EN VUELO de la tarjeta «Próxima consulta» (RF-10
// web): mientras la lectura del historial no responde, la tarjeta muestra
// su indicador de carga (spinner chico + copy de contexto) y NO el falso
// «vacío» de arranque; al resolver, pasa a datos + badge + CTA.
// D10-portal: el VM de la tarjeta es COMPARTIDO del shell (vida del
// router) — el harness lo arma con el repo falso inyectado y la vista lo
// recibe (initState → `montar()`); remontar la vista con EL MISMO VM
// reataca el estado servido con CERO llamadas nuevas.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/consultas_repo.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historia_clinica.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/componentes/panel/inicio_panel.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/inicio/inicio_paciente_view.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view_model.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/fechas_es.dart';

/// Repo falso del portal (patrón del test del portal móvil): la LECTURA del
/// historial es controlada por el test (semilla dada o `ApiError` fijado) y
/// el CONTEXTO de nombres (catálogo + turnos) delega al mock demo — la
/// presentación resuelve el par del turno-1 del demo con sus nombres reales.
/// D10-portal: anota el contador de llamadas AL HISTORIAL — la métrica del
/// test de ida y vuelta del remontaje.
class _LectorFalso implements ReservaRepo {
  _LectorFalso(this.reservas, {this.rechazo, this.lecturaPendiente});

  final List<Reserva> reservas;

  /// Si no es null, la lectura del historial lanzan este `ApiError` (D8:
  /// el portal DEGRADA a estado vacío).
  ApiError? rechazo;

  /// Si no es null, la lectura del historial NO responde todavía: queda en
  /// vuelo hasta que el test complete el `Completer` (test de carga en
  /// vuelo: la tarjeta debe mostrar su indicador de carga).
  Completer<List<Reserva>>? lecturaPendiente;

  /// Lecturas del historial (`obtenerReservasPaciente`) desde el inicio del
  /// test (D10-portal: 1 en el primer montaje, 0 en los remontajes).
  int llamadas = 0;

  final ReservaRepo _contexto = ReservaRepoMock();

  List<Reserva> _lectura() {
    llamadas++;
    final error = rechazo;
    if (error != null) throw error;
    final ordenadas = [...reservas]..sort((a, b) => a.fecha.compareTo(b.fecha));
    return List.unmodifiable(ordenadas);
  }

  Future<List<Reserva>> _lecturaO() {
    final pendiente = lecturaPendiente;
    if (pendiente != null) return pendiente.future;
    return Future.value(_lectura());
  }

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async =>
      _lecturaO();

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
  }) async => _lecturaO();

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
  }) => _contexto.confirmarReserva(turnoId: turnoId, fecha: fecha, hora: hora);

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _contexto.datosDelPaciente();
}

/// Reserva RESERVADO del turno-1 del demo (D8: próxima = RESERVADO ∧ fecha
/// ≥ hoy, ASC), con fecha RELATIVA al reloj real — las semillas anuales
/// fijas envejecen y dejan de ser «próximas» (mismo motivo del ajuste del
/// test del portal móvil del 7/11/2026).
Reserva _reserva(int id, int dias, int hora, {int? numero}) {
  final hoy = DateTime.now();
  return Reserva(
    id: id,
    turnoId: 1,
    // Hora :30 → la fecha larga del card incluye la hora («…, HH:30»), como
    // el contrato HTTP compone la hora en `fecha`.
    fecha: DateTime(
      hoy.year,
      hoy.month,
      hoy.day,
      hora,
      30,
    ).add(Duration(days: dias)),
    numeroEnTurno: numero ?? 1,
    estado: EstadoReserva.RESERVADO,
    medicoId: 1,
    especialidadId: 1,
    pacienteId: 1,
  );
}

/// Router mínimo con la ruta real de la pestaña «Reservas» (la que abre el
/// CTA) y un marcador de portal: se verifica la NAVEGACIÓN de `goNamed`
/// (REP-10/M5), la vista real de la pestaña se cubre en
/// `rutas_paciente_web_test.dart`. D10-portal: la ÚNICA instancia del VM
/// de la tarjeta con vida del router (construcción gratuita; solo
/// `montar()` consulta) — como el shell real lo arma y el builder lo
/// reparte en cada remontaje.
GoRouter _routerPortal({required ReservaRepo reservas}) {
  final novedades = NovedadesViewModel();
  addTearDown(novedades.dispose);
  final modelo = InicioPacienteMovilViewModel(
    repositorio: reservas,
    novedades: novedades,
  );
  addTearDown(modelo.dispose);
  return GoRouter(
    initialLocation: RutaApp.paciente.path,
    routes: [
      GoRoute(
        path: RutaApp.paciente.path,
        name: RutaApp.paciente.name,
        builder: (_, _) => Scaffold(
          body: InicioPacienteView(modelo: modelo, novedades: novedades),
        ),
      ),
      GoRoute(
        path: RutaApp.pacienteReservasVigentes.path,
        name: RutaApp.pacienteReservasVigentes.name,
        builder: (_, _) =>
            const Scaffold(body: Text('Pantalla Reservas (prueba)')),
      ),
    ],
  );
}

Future<void> _pumpPortal(
  WidgetTester tester,
  ReservaRepo reservas, {
  Size tamano = const Size(1280, 900),
}) async {
  await tester.binding.setSurfaceSize(tamano);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = _routerPortal(reservas: reservas);
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Tarjeta «Próxima consulta» hidratada: médico/especialidad/consultorio '
    'por contexto del turno demo, fecha larga es-UY, badge y CTA',
    (tester) async {
      final proxima = _reserva(74921, 2, 10, numero: 7);
      await _pumpPortal(tester, _LectorFalso([proxima]));

      expect(find.text('Próxima consulta'), findsOneWidget);
      // Nombres POR CONTEXTO (turno-1 del demo del mock compartido).
      expect(find.text('Médico: Dr. Orlando Fernández'), findsOneWidget);
      expect(find.text('Especialidad: Terapia'), findsOneWidget);
      expect(find.text('Consultorio: Consultorio 3'), findsOneWidget);
      // Fecha larga es-UY con hora (no el day/month/year crudo).
      expect(find.text('Fecha: ${diaYHora(proxima.fecha)}'), findsOneWidget);
      expect(find.text('Código: MS-74921'), findsOneWidget);
      // Badge del estado (`EstadoReserva.etiqueta`).
      expect(find.text('Confirmada'), findsOneWidget);
      // CTA a la pestaña «Reservas».
      expect(find.byKey(InicioPacienteView.claveCta), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Sin próximas: estado vacío y sin CTA', (tester) async {
    await _pumpPortal(tester, _LectorFalso(const []));

    expect(find.text('Próxima consulta'), findsOneWidget);
    expect(find.text('No hay próximas consultas disponibles.'), findsOneWidget);
    expect(find.byKey(InicioPacienteView.claveCta), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ApiError del repo DEGRADA a estado vacío sin romper el resto del '
    'portal (D8: el resumen es silencioso, no bloquea)',
    (tester) async {
      final repo = _LectorFalso(const [], rechazo: const ErrorServidor());
      await _pumpPortal(tester, repo);

      expect(
        find.text('No hay próximas consultas disponibles.'),
        findsOneWidget,
      );
      // El resto del portal SIGUE (indicadores vivos). Las novedades ya no
      // van en el inicio web: tienen su sección en la barra superior.
      expect(find.text('Cant. Pases:'), findsOneWidget);
      expect(find.text('Novedades institucionales'), findsNothing);
      expect(find.byKey(InicioPacienteView.claveCta), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('CTA «Ver todas mis reservas» navega a la pestaña «Reservas» '
      '(`goNamed` sobre la ruta D1 congelada `/paciente/reservas-vigentes`)', (
    tester,
  ) async {
    await _pumpPortal(tester, _LectorFalso([_reserva(74921, 2, 10)]));
    final router = GoRouter.of(tester.element(find.byType(InicioPacienteView)));

    await tester.ensureVisible(find.byKey(InicioPacienteView.claveCta));
    await tester.tap(find.byKey(InicioPacienteView.claveCta));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservasVigentes.path,
    );
    expect(find.text('Pantalla Reservas (prueba)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Carga en vuelo: la tarjeta muestra su indicador de carga y NO el '
    'falso «vacío» de arranque; al resolver pasan a datos + badge + CTA',
    (tester) async {
      // Lectura del historial EN VUELO (Completer pendiente): la tarjeta
      // arranca hidratándose mientras la consulta no respondió.
      final pendiente = Completer<List<Reserva>>();
      final repo = _LectorFalso(const [], lecturaPendiente: pendiente);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = _routerPortal(reservas: repo);
      addTearDown(router.dispose);
      // Con el spinner girando NO hay `pumpAndSettle` todavía: bombeo un
      // frame y la consulta sigue sin responder (estado 1: cargando).
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();

      // Estado 1 — carga en vuelo: spinner chico + copy de contexto; ni el
      // vacío (que hoy mentiría la verdad) ni los datos todavía.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Buscando su próxima consulta…'), findsOneWidget);
      expect(find.text('No hay próximas consultas disponibles.'), findsNothing);
      expect(find.byKey(InicioPacienteView.claveCta), findsNothing);
      expect(find.text('Confirmada'), findsNothing);
      expect(tester.takeException(), isNull);

      // Carga terminada (estado 3): filas de datos + badge + CTA.
      final proxima = _reserva(74921, 2, 10, numero: 7);
      pendiente.complete([proxima]);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Buscando su próxima consulta…'), findsNothing);
      expect(find.text('Médico: Dr. Orlando Fernández'), findsOneWidget);
      expect(find.text('Especialidad: Terapia'), findsOneWidget);
      expect(find.text('Confirmada'), findsOneWidget);
      expect(find.byKey(InicioPacienteView.claveCta), findsOneWidget);
      // El vacío nunca fue escrito (ni en vuelo ni con datos).
      expect(find.text('No hay próximas consultas disponibles.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'D10-portal: remontar el portal con el MISMO VM del shell — la ida y '
    'vuelta reataca la tarjeta servida con CERO llamadas nuevas',
    (tester) async {
      final proxima = _reserva(74921, 2, 10, numero: 7);
      final repo = _LectorFalso([proxima]);
      await _pumpPortal(tester, repo);
      final router = GoRouter.of(
        tester.element(find.byType(InicioPacienteView)),
      );
      expect(
        repo.llamadas,
        1,
        reason: 'el primer montaje consulta UNA vez el historial',
      );

      // IDA: otra sección del shell desmonta la vista; el VM del shell
      // sobrevive (vida del router).
      router.goNamed(RutaApp.pacienteReservasVigentes.name);
      await tester.pumpAndSettle();
      expect(find.byType(InicioPacienteView), findsNothing);
      expect(repo.llamadas, 1);

      // VUELTA: remontaje con EL MISMO VM → `montar()` NO opera (0
      // llamadas nuevas) y la tarjeta queda tal cual servida: datos,
      // badge y CTA intactos.
      router.goNamed(RutaApp.paciente.name);
      await tester.pumpAndSettle();
      expect(find.byType(InicioPacienteView), findsOneWidget);
      expect(
        repo.llamadas,
        1,
        reason: 'volver al portal NO reconsulta el historial del VM compartido',
      );
      expect(find.text('Médico: Dr. Orlando Fernández'), findsOneWidget);
      expect(find.text('Especialidad: Terapia'), findsOneWidget);
      expect(find.text('Confirmada'), findsOneWidget);
      expect(find.byKey(InicioPacienteView.claveCta), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Indicadores del panel: cant. pases (vigentes), reservas próximas, '
    'órdenes emitidas y consultas realizadas',
    (tester) async {
      final proxima = _reserva(74921, 2, 10);
      final otra = _reserva(74922, 5, 11);
      final emitida = Reserva(
        id: 74800,
        turnoId: 1,
        fecha: proxima.fecha.subtract(const Duration(days: 30)),
        numeroEnTurno: 1,
        estado: EstadoReserva.EMITIDO,
        medicoId: 1,
        especialidadId: 1,
        pacienteId: 1,
      );
      PasePaciente pase(int id, String estado, {bool vigente = false}) =>
          PasePaciente(
            id: id,
            especialidadId: id,
            especialidad: 'Especialidad $id',
            fechaVencimiento: DateTime(2099, 12, 31),
            estado: estado,
            vigente: vigente,
          );
      await _pumpPanel(
        tester,
        _LectorFalso([proxima, otra, emitida]),
        _ConsultasFijas(3),
        // 4 vigentes; en uso y consumido no cuentan.
        pases: _PasesFijos([
          for (var id = 1; id <= 4; id++)
            pase(id, PasePaciente.habilitado, vigente: true),
          pase(5, PasePaciente.enUso),
          pase(6, PasePaciente.consumido),
        ]),
      );

      expect(find.text('Próxima Consulta:'), findsNothing);
      expect(find.text('Cant. Pases:'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Reservas Próximas:'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Órdenes Emitidas:'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Consultas Realizadas:'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Tocar «Cant. Pases» lleva a «Mis pases»', (tester) async {
    await _pumpPanel(
      tester,
      _LectorFalso(const []),
      _ConsultasFijas(0),
      pases: const _PasesFijos([]),
    );

    await tester.tap(find.byKey(const Key('indicador-cant-pases')));
    await tester.pumpAndSettle();
    expect(find.text('Pantalla Mis pases (prueba)'), findsOneWidget);
  });

  testWidgets('Sin repo de consultas, ese indicador queda en «—»', (
    tester,
  ) async {
    await _pumpPortal(tester, _LectorFalso(const []));

    expect(find.text('Consultas Realizadas:'), findsOneWidget);
    // «—» en «Cant. Pases» (sin repo de pases) y «Consultas Realizadas».
    expect(find.text(InicioPanel.sinValor), findsNWidgets(2));
  });

  for (final ancho in [320.0, 420.0, 800.0, 1280.0, 1920.0]) {
    testWidgets('Los módulos del panel navegan y no desbordan en $ancho', (
      tester,
    ) async {
      await _pumpPanel(
        tester,
        _LectorFalso([_reserva(74921, 2, 10)]),
        _ConsultasFijas(0),
        tamano: Size(ancho, 900),
      );
      expect(tester.takeException(), isNull);

      for (final seccion in _modulosPaciente) {
        final acceso = find.byKey(ValueKey('acceso-paciente-${seccion.name}'));
        await tester.ensureVisible(acceso);
        await tester.tap(acceso);
        await tester.pumpAndSettle();
        expect(find.text('Pantalla ${seccion.texto} (prueba)'), findsOneWidget);
        GoRouter.of(tester.element(find.byType(Scaffold)))
            .goNamed(RutaApp.paciente.name);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}

const _modulosPaciente = [
  SeccionPaciente.reservarOrden,
  SeccionPaciente.historiaClinica,
  SeccionPaciente.reservasVigentes,
  SeccionPaciente.pases,
];

/// Historia clínica falsa: devuelve [cantidad] consultas realizadas.
class _ConsultasFijas implements ConsultasRepo {
  const _ConsultasFijas(this.cantidad);

  final int cantidad;

  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) async => [
    for (var i = 0; i < cantidad; i++)
      ConsultaClinica(
        id: 'cons-$i',
        pacienteId: pacienteId,
        medico: 'Médico',
        especialidad: 'Terapia',
        fecha: DateTime(2026, 1, i + 1),
      ),
  ];

  @override
  Future<List<Especialidad>> listarEspecialidades() async => const [];

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) async => null;

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) =>
      throw UnimplementedError();
}

/// Portal con historia clínica y una ruta de prueba por módulo del panel.
class _PasesFijos implements PasesPacienteRepo {
  const _PasesFijos(this.pases);

  final List<PasePaciente> pases;

  @override
  Future<List<PasePaciente>> listarMisPases() async => pases;
}

Future<void> _pumpPanel(
  WidgetTester tester,
  ReservaRepo reservas,
  ConsultasRepo consultas, {
  Size tamano = const Size(1280, 900),
  PasesPacienteRepo? pases,
}) async {
  await tester.binding.setSurfaceSize(tamano);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final novedades = NovedadesViewModel();
  addTearDown(novedades.dispose);
  final modelo = InicioPacienteMovilViewModel(
    repositorio: reservas,
    novedades: novedades,
  );
  addTearDown(modelo.dispose);
  final router = GoRouter(
    initialLocation: RutaApp.paciente.path,
    routes: [
      GoRoute(
        path: RutaApp.paciente.path,
        name: RutaApp.paciente.name,
        builder: (_, _) => Scaffold(
          body: InicioPacienteView(
            modelo: modelo,
            novedades: novedades,
            repositorioConsultas: consultas,
            repositorioPases: pases,
          ),
        ),
      ),
      for (final seccion in _modulosPaciente)
        GoRoute(
          path: seccion.ruta.path,
          name: seccion.ruta.name,
          builder: (_, _) =>
              Scaffold(body: Text('Pantalla ${seccion.texto} (prueba)')),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
}
