import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/tarjeta_consulta.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view_model.dart';

/// Reloj fijo de todos los usos de `InicioPacienteMovilView` en este archivo
/// (determinismo): sin inyección, la vista segmenta próximas/pasadas contra
/// `DateTime.now()` REAL y las fechas fijas del `_reserva` (6/11 y 13/11 de
/// 2026) envejecen a «pasadas» apenas pasa el día, haciendo desaparecer el
/// bloque «CONSULTA AGENDADA». Con el reloj fijo 2026-11-01 08:00 ambas
/// quedan deterministamente «a futuro», sin depender de la fecha de corrida.
/// (Mismo reloj que el test e2e del flujo de reserva.)
DateTime relojFijo() => DateTime(2026, 11, 1, 8);

/// Repo falso (interfaz UNIFICADA M1.4) para controlar el estado (vacío,
/// orden) en el portal: la LECTURA del paciente devuelve la lista dada; el
/// contexto (catálogo/turnos) viene del mock demo para que las
/// presentaciones resuelvan «Consultorio 3 · Orden MS-74921 · Número 7»
/// como siempre.
class _LectorFalso implements ReservaRepo {
  _LectorFalso(this.reservas);

  List<Reserva> reservas;
  final ReservaRepo _contexto = ReservaRepoMock();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async {
    final ordenadas = [...reservas]..sort((a, b) => a.fecha.compareTo(b.fecha));
    return List.unmodifiable(ordenadas);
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
  }) async {
    final ordenadas = [...reservas]..sort((a, b) => a.fecha.compareTo(b.fecha));
    return List.unmodifiable(ordenadas);
  }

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

/// Repo falso que deja la carga en suspenso: el `Future` se completa a mano
/// (con `late`, después del `dispose()`) para forzar la resolución tardía
/// que ocurrirá en la fase HTTP (plan 2).
class _RepoLento implements ReservaRepo {
  final pendiente = Completer<List<Reserva>>();
  final ReservaRepo _contexto = ReservaRepoMock();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      pendiente.future;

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
  }) => pendiente.future;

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

/// Repositorio de anuncios falso para el modelo compartido de novedades
/// (una sola siembra, suficiente para este test).
class _NovedadesFalso implements AnuncioRepository {
  _NovedadesFalso(this.semilla);

  List<Anuncio> semilla;

  /// Si se asigna, `listar` falla con este error (sin conexión, etc.).
  ApiError? falla;

  /// Veces que se pidió la cartelera.
  int lecturas = 0;

  @override
  Future<List<Anuncio>> listar() async {
    lecturas++;
    final error = falla;
    if (error != null) throw error;
    return List.unmodifiable(semilla);
  }

  @override
  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) => throw UnsupportedError('El falso del test no publica.');

  @override
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) => throw UnsupportedError('El falso del test no edita.');

  @override
  Future<void> eliminar(int id) =>
      throw UnsupportedError('El falso del test no elimina.');
}

/// Reserva RESERVADO con fecha RELATIVA al reloj real: día = hoy +
/// [dias] a la hora [hora]:30. Las semillas ANUALES fijas (viernes 6/11
/// y viernes 13/11 del 2026) envejecen: cuando la fecha real las alcanza
/// dejan de ser «próximas» y la segmentación del portal las manda a
/// «pasadas» — así se rompieron estas pruebas al correr el 7/11/2026.
/// La franja del demo (MS-74921, n.º 7, 10:30) queda cubierta con la hora
/// fija; las presentaciones no dependen del día del turno (contexto nulo).
Reserva _reserva(int id, int dias, int hora, {int? numero}) {
  final hoy = DateTime.now();
  return Reserva(
    id: id,
    turnoId: 1,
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

/// Router real y mínimo: las vistas del portal navegan con la FACHADA
/// móvil (`abrirPantallaMovil`, M3.1 del plan «botón atrás» — push con
/// cota); los restantes son placeholders para verificar los destinos de
/// los accesos.
class _PasesFijos implements PasesPacienteRepo {
  const _PasesFijos(this.pases);

  final List<PasePaciente> pases;

  @override
  Future<List<PasePaciente>> listarMisPases() async => pases;
}

GoRouter _portalRouter({
  required ReservaRepo? repo,
  NovedadesViewModel? novedades,
  PasesPacienteRepo? pases,
  InicioPacienteMovilViewModel? modelo,
}) => GoRouter(
  initialLocation: RutaApp.paciente.path,
  routes: [
    GoRoute(
      path: RutaApp.paciente.path,
      name: RutaApp.paciente.name,
      // El shell real envuelve la vista en Scaffold (Material para los
      // inkwells); el router mínimo replica ese contorno.
      builder: (_, _) => Scaffold(
        body: SafeArea(
          child: InicioPacienteMovilView(
            repositorio: repo,
            novedades: novedades,
            repositorioPases: pases,
            modelo: modelo,
            // Reloj fijo: la segmentación próximas/pasadas del portal es
            // determinista (ver doc de `relojFijo`); los textos esperados
            // («viernes 6 de noviembre, 10:30 h», «Consultorio 3 · Orden
            // MS-74921 · Número 7») usan la FECHA de la reserva, no la de
            // hoy, así que siguen válidos con esa segmentación.
            ahora: relojFijo,
          ),
        ),
      ),
    ),
    GoRoute(
      path: RutaApp.pacienteReservarOrden.path,
      name: RutaApp.pacienteReservarOrden.name,
      builder: (_, _) => const Text('Vista Reservar orden (provisional)'),
    ),
    GoRoute(
      path: RutaApp.pacienteReservas.path,
      name: RutaApp.pacienteReservas.name,
      builder: (_, _) => const Text('Vista Reservas (provisional)'),
    ),
    GoRoute(
      path: RutaApp.pacienteHistoriaClinica.path,
      name: RutaApp.pacienteHistoriaClinica.name,
      builder: (_, _) => const Text('Vista Historia clínica (provisional)'),
    ),
    GoRoute(
      path: RutaApp.pacienteNovedades.path,
      name: RutaApp.pacienteNovedades.name,
      builder: (_, _) => const Text('Vista Novedades (provisional)'),
    ),
  ],
);

void main() {
  testWidgets(
    'Portal completo: atajo principal, grid, próxima consulta y novedades',
    (tester) async {
      final proxima = _reserva(74921, 2, 10, numero: 7);
      final repo = _LectorFalso([proxima]);
      final router = _portalRouter(repo: repo);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // Atajo principal (F1 exacto, con calendario).
      expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);
      expect(find.text('Reservar orden'), findsOneWidget);
      expect(
        find.text('Agenda una consulta con uno de nuestros médicos'),
        findsOneWidget,
      );
      // 3 accesos apilados; «Mi perfil» y «Cerrar sesión» viven en el menú
      // del avatar de la cabecera.
      expect(find.text('Mis reservas'), findsOneWidget);
      expect(find.text('Historia clínica'), findsOneWidget);
      expect(find.text('Novedades'), findsOneWidget);
      expect(find.text('Mi perfil'), findsNothing);
      expect(find.text('Cerrar sesión'), findsNothing);
      // Los accesos van uno arriba del otro (misma x, distinta y).
      final reservas = tester.getTopLeft(find.text('Mis reservas'));
      final historia = tester.getTopLeft(find.text('Historia clínica'));
      final novedadesAcceso = tester.getTopLeft(find.text('Novedades'));
      expect(historia.dx, reservas.dx);
      expect(novedadesAcceso.dx, reservas.dx);
      expect(historia.dy, greaterThan(reservas.dy));
      expect(novedadesAcceso.dy, greaterThan(historia.dy));
      // Próxima consulta: badge, especialidad, fecha larga y lugar.
      await tester.ensureVisible(find.text('CONSULTA AGENDADA'));
      expect(find.text('Tu próxima consulta'), findsOneWidget);
      expect(find.text('CONSULTA AGENDADA'), findsOneWidget);
      expect(find.text('Terapia'), findsOneWidget);
      expect(
        find.text(TarjetaConsulta.formatearFechaLarga(proxima.fecha)),
        findsOneWidget,
      );
      expect(
        find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsOneWidget,
      );
      // Orden de las secciones: próxima consulta → ¿qué necesita hacer? →
      // resumen.
      final yConsulta = tester.getTopLeft(find.text('Tu próxima consulta')).dy;
      final yAcciones = tester.getTopLeft(find.text('¿Qué necesitas hacer?')).dy;
      await tester.ensureVisible(find.text('Tu resumen'));
      expect(
        tester.getTopLeft(find.text('Tu próxima consulta')).dy,
        lessThan(tester.getTopLeft(find.text('¿Qué necesitas hacer?')).dy),
      );
      expect(
        tester.getTopLeft(find.text('¿Qué necesitas hacer?')).dy,
        lessThan(tester.getTopLeft(find.text('Tu resumen')).dy),
      );
      expect(yConsulta, lessThan(yAcciones));
      // Las novedades ya no van en el inicio (tienen su pestaña y acceso).
      expect(find.text('Novedades de la institución'), findsNothing);
      expect(find.text('Ver todas las novedades'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('El inicio no muestra novedades aunque la cartelera tenga', (
    tester,
  ) async {
    final modelo = NovedadesViewModel(
      repositorio: _NovedadesFalso([
        Anuncio(
          id: 50,
          titulo: 'Aviso del modelo compartido',
          texto: 'Texto del aviso',
          fechaPublicacion: DateTime(2026, 10, 20),
        ),
      ]),
    );
    addTearDown(modelo.dispose);
    final router = _portalRouter(repo: ReservaRepoMock(), novedades: modelo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    expect(modelo.novedades, isNotEmpty);
    expect(
      find.text('Aviso del modelo compartido', skipOffstage: false),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('El resumen muestra los 4 indicadores de la web', (tester) async {
    final primera = _reserva(74921, 2, 10, numero: 7);
    final segunda = _reserva(74922, 9, 9);
    PasePaciente pase(int id, String estado, {bool vigente = false}) =>
        PasePaciente(
          id: id,
          especialidadId: id,
          especialidad: 'Especialidad $id',
          fechaVencimiento: DateTime(2099, 12, 31),
          estado: estado,
          vigente: vigente,
        );
    final router = _portalRouter(
      repo: _LectorFalso([segunda, primera]),
      // 2 vigentes; el vencido no cuenta.
      pases: _PasesFijos([
        pase(1, PasePaciente.habilitado, vigente: true),
        pase(2, PasePaciente.habilitado, vigente: true),
        pase(3, PasePaciente.habilitado),
      ]),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    Finder valor(String clave, String texto) =>
        find.descendant(of: find.byKey(Key(clave)), matching: find.text(texto));
    expect(find.text('Tu resumen'), findsOneWidget);
    // «Cant. Pases» reemplazó a «Próxima consulta».
    expect(find.text('Próxima consulta'), findsNothing);
    expect(find.text('Pases vigentes'), findsOneWidget);
    expect(valor('indicador-cant-pases', '2'), findsOneWidget);
    expect(valor('indicador-reservas-proximas', '2'), findsOneWidget);
    expect(valor('indicador-ordenes-emitidas', '0'), findsOneWidget);
    // Sin repo de consultas el total queda en «—» (igual que la web).
    expect(valor('indicador-consultas-realizadas', '—'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el inicio observa el modelo compartido tras una reserva nueva', (
    tester,
  ) async {
    final repo = _LectorFalso([]);
    final modelo = InicioPacienteMovilViewModel(
      repositorio: repo,
      ahora: relojFijo,
    );
    final router = _portalRouter(repo: repo, modelo: modelo);
    addTearDown(router.dispose);
    addTearDown(modelo.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    Finder valorReservas(String valor) => find.descendant(
      of: find.byKey(const Key('indicador-reservas-proximas')),
      matching: find.text(valor),
    );
    expect(valorReservas('0'), findsOneWidget);

    repo.reservas = [_reserva(74921, 2, 10)];
    await modelo.refrescar();
    await tester.pumpAndSettle();

    expect(valorReservas('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El resumen entra sin desbordar a 320px', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = _portalRouter(repo: _LectorFalso([_reserva(1, 2, 10)]));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tu resumen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Sin reservas muestra el estado vacío en el resumen; «Mis reservas» '
    'aterriza en la PESTAÑA Reservas (ya no abre ninguna hoja)',
    (tester) async {
      final router = _portalRouter(repo: _LectorFalso(const []));
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Todavía no tienes consultas agendadas.'),
        findsOneWidget,
        reason:
            'el estado vacío SOLO en el resumen: no hay hoja modal '
            'que lo repita (ETA 4: la hoja murió)',
      );
      expect(find.byType(BottomSheet), findsNothing);

      await tester.ensureVisible(find.text('Mis reservas'));
      await tester.tap(find.text('Mis reservas'));
      await tester.pumpAndSettle();
      // Plan móvil 10 (ETA 4, decisión 5 de §5): el acceso navega por la
      // fachada con semántica de TAB (`irATabMovil` = goNamed + pushNamed;
      // NO abrirPantallaMovil): el destino REAL se lee del delegate y el
      // URI del provider queda en /paciente (matiz go+push documentado).
      expect(
        router.routerDelegate.currentConfiguration.last.route.name,
        RutaApp.pacienteReservas.name,
      );
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      // El portal sigue vivo debajo de la pestaña apilada (pila
      // [Inicio, Reservas]) y no quedó ningún sheet abierto.
      expect(
        find.text('¿Qué necesitas hacer?', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('«Mis reservas» va por la fachada a la pestaña Reservas: pila '
      '[Inicio, Reservas] y el back aterriza en Inicio', (tester) async {
    final router = _portalRouter(
      repo: _LectorFalso([
        _reserva(74922, 9, 9),
        _reserva(74921, 2, 10, numero: 7),
      ]),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Mis reservas'));
    await tester.tap(find.text('Mis reservas'));
    await tester.pumpAndSettle();

    // Tab no-raíz: la fachada deja la pila EXACTAMENTE [Inicio, tab] = 2
    // matches (el reset goNamed fabricó la base y el push apiló la
    // pestaña). El URI queda en /paciente; la ruta activa es la pestaña.
    expect(
      router.routerDelegate.currentConfiguration.matches.length,
      equals(2),
      reason:
          'pila de tab no-raíz: Inicio (leaf del goNamed) + la '
          'pestaña apilada (match imperativo) — sin hoja en el medio',
    );
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteReservas.name,
    );
    expect(find.text('Vista Reservas (provisional)'), findsOneWidget);
    expect(
      find.text(
        'Consultorio 3 · Orden MS-74921 · Número 7',
        skipOffstage: false,
      ),
      findsOneWidget,
      reason:
          'la tarjeta de «Tu próxima consulta» sigue en el portal '
          'VIVO debajo de la pestaña (offstage, pila de tab)',
    );

    // Back desde la pestaña: aterriza en Inicio (M5.4: back desde cada
    // tab → Inicio), el portal reaparece y canPop vuelve a false.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
    );
    expect(find.text('Vista Reservas (provisional)'), findsNothing);
    expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);
    expect(tester.element(find.text('¿Qué necesitas hacer?')).canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Los accesos navegan: Historia clínica y Novedades', (
    tester,
  ) async {
    final router = _portalRouter(repo: _LectorFalso(const []));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Historia clínica'));
    await tester.tap(find.text('Historia clínica'));
    await tester.pumpAndSettle();
    // Push por la fachada (M3.1): el URI del provider NO se actualiza;
    // se lee la ruta activa del delegate. Destino EXACTO intacto.
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteHistoriaClinica.name,
    );

    router.goNamed(RutaApp.paciente.name);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Novedades'));
    await tester.tap(find.text('Novedades'));
    await tester.pumpAndSettle();
    // Mismo matiz del push imperativo (el goNamed de arriba sí deja el
    // URI actualizado, pero este tap NO es un goNamed).
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteNovedades.name,
    );

    expect(tester.takeException(), isNull);
  });

  test(
    'cargar() que resuelve tras el dispose no notifica oyentes (guard)',
    () async {
      final repo = _RepoLento();
      final vm = InicioPacienteMovilViewModel(repositorio: repo);
      var avisos = 0;
      vm.addListener(() => avisos++);
      final carga = vm.cargar();
      // Primer aviso (arranque de la carga, cargando = true).
      expect(avisos, 1);
      // El widget (y su VM) se desembarcan antes de que responda el repo;
      // recién después de completar el futuro a mano resuelve la carga.
      vm.dispose();
      expect(vm.cargando, isTrue);
      repo.pendiente.complete(const <Reserva>[]);
      await carga;
      // Sin el guard, el segundo notifyListeners post-dispose crashea con
      // "A ChangeNotifier was used after being disposed": no llegó aviso 2.
      expect(avisos, 1);
    },
  );

  for (final ancho in [320.0, 430.0, 500.0]) {
    testWidgets(
      'El portal con los datos demo del mock no se desborda en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        // Repo mock inyectado explícito (seeds demo deterministas): el
        // fallback de la vista es la fábrica `crearReservaRepo` (HTTP en
        // tests), así que el demo nunca es implícito.
        final router = _portalRouter(repo: ReservaRepoMock());
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);
        expect(find.text('Reservar orden'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
