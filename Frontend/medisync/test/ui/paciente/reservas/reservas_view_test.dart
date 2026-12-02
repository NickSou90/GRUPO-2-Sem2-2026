// Widget tests de la vista web «Reservas» (RF-10, plan §6 M2/M3): tarjeta
// central con título + subtítulo del mockup, solapas Próximas/Pasadas con
// corte de fechas (D2), badge contador (singular/plural), tarjetas con
// nombres por CONTEXTO (D5: nunca hardcodeados), estados como badge,
// banner de error con Reintentar (F5/RNF-09), estados vacíos por pestaña
// y con filtros activos, filtros reconsultan (especialidad, orden por
// pills, Limpiar) y sin overflow en 320px (regla 5).
//
// D10 — el VM llega INYECTADO (convención de las views de escritorio): el
// harness compone el `ReservasViewModel` con los fakes (repo + reloj) y
// la vista solo lo recibe. Además: regresar a la pestaña remontando el
// MISMO VM del shell consulta CERO veces y preserva lista/solapa/filtros;
// cambiar solapa consulta y volver a la servida no (un slot por solapa).
//
// El reloj queda fijo en el mismo corte del test del VM (lunes 10/5/2030
// 09:00): las fechas de las reservas son deterministas y los cortes D2
// (hoy = 10/5, ayer = 9/5) no dependen de la corrida.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/componentes/banner_mensaje.dart';
import 'package:medisync/ui/paciente/componentes/selector_orden_reservas.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/fechas_es.dart';
import 'package:medisync/ui/paciente/reservas/componentes/barra_filtros_reservas.dart';
import 'package:medisync/ui/paciente/reservas/reservas_view.dart';
import 'package:medisync/ui/paciente/reservas/reservas_view_model.dart';

/// «Hoy» del test fijado al 10/5/2030 09:00 (cortes D2 deterministas).
DateTime instanteFijo() => DateTime(2030, 5, 10, 9, 0);
final futura1 = DateTime(2030, 6, 20, 10, 30); // Cardiología próxima
final futura2 = DateTime(2030, 6, 24, 9, 0); // Oftalmología próxima
final pasada1 = DateTime(2029, 12, 2); // medianoche: DEGRADA a fecha sola
final pasada2 = DateTime(2020, 5, 10, 14, 30); // con hora

/// Repo falso con LA SEMÁNTICA DEL BACKEND para historial (RD-10 D2):
/// filta por corte parte-date (`desde`/`hasta` inclusivos), ordena por lo
/// pedido (D3), anota llamadas y puede forzar un «ApiError» tipado. El
/// contexto D5 (catálogo + turnos con nombres) siempre responde.
class RepoFalso implements ReservaRepo {
  RepoFalso({this.reservas = const []});

  List<Reserva> reservas;

  /// Error tipado a lanzar en la próxima consulta del historial.
  ApiError? rechazo;

  /// Si no es null, el historial NO responde todavía: queda en vuelo hasta
  /// que el test complete el `Completer` (patrón del test de «carga en
  /// vuelo» del portal).
  Completer<List<Reserva>>? consultaPendiente;

  /// Si no es null, el CATÁLOGO del contexto D5 tampoco responde todavía
  /// (en vuelo hasta que el test lo complete): permite el test «cero-flash»
  /// del arranque, donde el hueco era la ventana del contexto sin pulso.
  Completer<CatalogoReserva>? catalogoPendiente;

  int llamadas = 0;
  FiltroHistorialReservas? ultimosFiltros;

  static const _catalogo = CatalogoReserva(
    especialidades: [
      ReferenciaEspecialidad(
        id: 3,
        nombre: 'Cardiología',
        requierePase: false,
      ),
      ReferenciaEspecialidad(id: 9, nombre: 'Oftalmología', requierePase: true),
    ],
    consultorios: [],
  );

  @override
  Future<CatalogoReserva> cargarCatalogo() {
    final futuro = catalogoPendiente;
    if (futuro != null) {
      catalogoPendiente = null;
      return futuro.future;
    }
    return Future<CatalogoReserva>.value(_catalogo);
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async => const [
        TurnoReservable(
          id: 5,
          medicoId: 42,
          especialidadId: 3,
          consultorioId: 8,
          diaSemana: DiaSemana.VIERNES,
          horaInicio: '09:00:00',
          horaFin: '13:00:00',
          estado: EstadoTurno.HABILITADO,
          nombreMedico: 'Dra. Verónica Sosa',
          nombreEspecialidad: 'Cardiología',
          nombreConsultorio: 'Consultorio 8',
        ),
        TurnoReservable(
          id: 6,
          medicoId: 43,
          especialidadId: 9,
          consultorioId: 2,
          diaSemana: DiaSemana.JUEVES,
          horaInicio: '08:00:00',
          horaFin: '12:00:00',
          estado: EstadoTurno.HABILITADO,
          nombreMedico: 'Dr. Felipe Benítez',
          nombreEspecialidad: 'Oftalmología',
          nombreConsultorio: 'Consultorio 2',
        ),
      ];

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
    llamadas++;
    final pendiente = consultaPendiente;
    if (pendiente != null) return pendiente.future;
    ultimosFiltros = filtros;
    final error = rechazo;
    if (error != null) throw error;

    var lista = reservas.where((reserva) {
      final filtro = filtros;
      // Especialidad (M3: el backend filtra por especialidadId del MÉDICO —
      // el falso replica la semántica: el id del filtro DEBE coincidir).
      final especialidadPedida = filtro?.especialidadId;
      if (especialidadPedida != null &&
          reserva.especialidadId != especialidadPedida) {
        return false;
      }
      final desde = filtro?.desde;
      final hasta = filtro?.hasta;
      // Corte parte-date INCLUSIVO (D2): `desde` floor del día; `hasta`
      // ceiling del día siguiente (inclusive).
      if (desde != null &&
          reserva.fecha.isBefore(
            DateTime(desde.year, desde.month, desde.day),
          )) {
        return false;
      }
      if (hasta != null &&
          !reserva.fecha.isBefore(
            DateTime(hasta.year, hasta.month, hasta.day + 1),
          )) {
        return false;
      }
      return true;
    }).toList();

    return lista
      ..sort(
        (a, b) =>
            (filtros?.orden ?? OrdenHistorial.ascendente) ==
                    OrdenHistorial.descendente
                ? b.fecha.compareTo(a.fecha)
                : a.fecha.compareTo(b.fecha),
      );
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
      throw UnimplementedError('la vista web usa solo historial + contexto');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      throw UnimplementedError('la vista web no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('la vista web no pide datos del paciente');

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      throw UnimplementedError('la vista web usa solo historial con filtros');
}

/// VM del harness (D10): la vista ya NO arma el suyo — el VM se compone
/// acá con los fakes (repo + paciente + reloj) y se le INYECTA; montar()
/// (initState de la vista) consulta la primera vez como siempre.
ReservasViewModel vmDe(RepoFalso repo) => ReservasViewModel(
      repositorio: repo,
      pacienteId: 'pac-01',
      ahora: instanteFijo,
    );

/// Vista montada en un router mínimo con el repo falso y el reloj fijo.
class _Harness extends StatelessWidget {
  const _Harness({required this.repo});

  final RepoFalso repo;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
      GoRoute(
        path: '/',
        name: 'reservas',
        // El shell real de ESCRITORIO siempre envuelve la vista en Scaffold
        // (`seleccionarShellPaciente`, rutas_roles.dart): el contorno replica
        // ESE ancesor Material — las InkWells de las solapas/filtros lo
        // exigen (la vista, como todas la casa, se monta dentro del Scaffold).
        builder: (context, state) => Scaffold(
          body: ReservasView(modelo: vmDe(repo)),
        ),
      ),
      ],
    );
    return MaterialApp.router(routerConfig: router);
  }
}

/// Historial de prueba: r8/r9 futuras (una cancelada — la regla D2: muestra
/// badge «Cancelada» en Próximas), r6/r5 pasadas (una medianoche — degradación).
List<Reserva> historialDePrueba() => [
      Reserva(
        id: 8,
        turnoId: 5,
        fecha: futura1,
        numeroEnTurno: 7,
        estado: EstadoReserva.RESERVADO,
        medicoId: 42,
        especialidadId: 3,
        pacienteId: 1,
      ),
      Reserva(
        id: 9,
        turnoId: 6,
        fecha: futura2,
        numeroEnTurno: 4,
        estado: EstadoReserva.CANCELADO,
        medicoId: 43,
        especialidadId: 9,
        pacienteId: 1,
      ),
      Reserva(
        id: 6,
        turnoId: 5,
        fecha: pasada1,
        numeroEnTurno: 11,
        estado: EstadoReserva.RESERVADO,
        medicoId: 42,
        especialidadId: 3,
        pacienteId: 1,
      ),
      Reserva(
        id: 5,
        turnoId: 6,
        fecha: pasada2,
        numeroEnTurno: 9,
        estado: EstadoReserva.EMITIDO,
        medicoId: 43,
        especialidadId: 9,
        pacienteId: 1,
      ),
    ];

/// Monta la vista al tamaño [tamano] y espera el asentamiento.
Future<void> _pump(
  WidgetTester tester,
  RepoFalso repo, {
  Size tamano = const Size(900, 1200),
}) async {
  await tester.binding.setSurfaceSize(tamano);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_Harness(repo: repo));
  await tester.pumpAndSettle();
}

/// Elige una especialidad del dropdown de la barra de filtros (menú del
/// `DropdownButtonFormField`): se toca el campo, se espera la ruta del
/// menú y se elige por NOMBRE (nunca índices).
Future<void> _elegirEspecialidad(
  WidgetTester tester,
  String nombre, {
  bool cerrar = true,
}) async {
  await tester.tap(find.byKey(BarraFiltrosReservas.claveEspecialidad));
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre).last);
  await tester.pumpAndSettle();
  if (!cerrar) return;
}

void main() {
  testWidgets('Arranque en Próximas: título, badge contador y contexto D5',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo);

    expect(find.text('Reservas'), findsOneWidget);
    expect(
      find.text(
        'Todo el historial de tus consultas ordenadas '
        'por fecha, con filtros de especialidad y orden.',
      ),
      findsOneWidget,
    );
    expect(find.text('Próximas'), findsOneWidget);
    expect(find.text('Pasadas'), findsOneWidget);
    // Badge contador del heading con PLURAL (r8 y r9 futuras).
    expect(find.text('2 reservas'), findsOneWidget);
    // Las tarjetas existen por su código (formato «MS-<id>` de la vista).
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-9')), findsOneWidget);
    // Las pasadas NO aparecen en Próximas (corte D2 del backend).
    expect(find.byKey(const ValueKey('reserva-MS-6')), findsNothing);

    // Contexto D5: los NOMBRES vienen de turno/catálogo (regla 1).
    expect(find.text('Dra. Verónica Sosa'), findsOneWidget);
    expect(find.text('Cardiología'), findsOneWidget);
    expect(find.text('Consultorio 8'), findsOneWidget);
    // La futura cancelada FIGURA con badge (D2: sin re-segmentación propia).
    expect(find.text('Dr. Felipe Benítez'), findsOneWidget);
    expect(find.text('Oftalmología'), findsOneWidget);
  });

  testWidgets('Badge contador singular cuando hay UNA reserva', (tester) async {
    final repo = RepoFalso(
      reservas: [historialDePrueba().first],
    ); // solo r8
    await _pump(tester, repo);
    expect(find.text('1 reserva'), findsOneWidget);
  });

  testWidgets('Cambio a Pasadas: corte D2 con hasta=ayer y fechas pasadas',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo);

    await tester.tap(find.text('Pasadas'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('reserva-MS-6')), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-5')), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsNothing);
    expect(find.text('2 reservas'), findsOneWidget);

    // Las fechas pasadas: la DE MEDIANOCHE degrada a fecha sola (sin la
    // coma + hora, igual criterio de `TarjetaReserva`) y la de la tarde
    // incluye la hora.
    expect(
      find.text(
        '${nombreDiaSemana(pasada1)} ${fechaLarga(pasada1)}',
      ),
      findsOneWidget,
      reason: '00:00 → solo fecha',
    );
    expect(
      find.text(diaYHora(pasada2)),
      findsOneWidget,
      reason: 'hora no medianoche → fecha con hora',
    );
  });

  testWidgets('Filtro por especialidad reconsulta (una llamada por cambio)',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo);

    await _elegirEspecialidad(tester, 'Oftalmología');

    expect(find.byKey(const ValueKey('reserva-MS-9')), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsNothing);
    expect(find.text('1 reserva'), findsOneWidget);
    expect(repo.llamadas, 2, reason: 'arranque + cambio de filtro');
    expect(repo.ultimosFiltros?.especialidadId, 9);
  });

  testWidgets('«Limpiar filtros» vuelve al default de la pestaña',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo);

    await _elegirEspecialidad(tester, 'Oftalmología');
    expect(find.text('1 reserva'), findsOneWidget);

    await tester.tap(find.byKey(BarraFiltrosReservas.claveLimpiar));
    await tester.pumpAndSettle();

    expect(find.text('2 reservas'), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
    expect(repo.ultimosFiltros?.especialidadId, isNull);
    expect(repo.ultimosFiltros?.orden, OrdenHistorial.ascendente,
        reason: 'vuelve al default D3 de la pestaña');
  });

  testWidgets('Pills de orden (D3): el usuario sobreescribe el default',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo);

    await tester.tap(find.byKey(SelectorOrdenReservas.claveDireccion));
    await tester.pumpAndSettle();

    expect(repo.ultimosFiltros?.orden, OrdenHistorial.descendente);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
  });

  testWidgets('Error F5: banner con mensajeDeBackend + Reintentar funciona',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba())
      ..rechazo = const ErrorServidor();
    await _pump(tester, repo);

    expect(find.text('Ocurrió un problema del servidor.'), findsOneWidget);
    expect(find.byType(BannerMensaje), findsOneWidget);
    expect(repo.llamadas, 1);

    repo.rechazo = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Ocurrió un problema del servidor.'), findsNothing);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
    expect(repo.llamadas, 2);
  });

  testWidgets('Próximas vacía: mensaje propio de la pestaña', (tester) async {
    final repo = RepoFalso(reservas: []);
    await _pump(tester, repo);
    expect(find.text('Todavía no tienes reservas próximas.'), findsOneWidget);
  });

  testWidgets('Pasadas vacía: mensaje propio de la pestaña', (tester) async {
    final repo = RepoFalso(
      reservas: [historialDePrueba().first], // solo la futura r8
    );
    await _pump(tester, repo);

    await tester.tap(find.text('Pasadas'));
    await tester.pumpAndSettle();

    expect(find.text('No hay reservas pasadas todavía.'), findsOneWidget);
  });

  testWidgets('Vacío con filtros activos: mensaje del rango', (tester) async {
    // Solo reservas de Cardiología: la PESTAÑA «Pasadas» con filtro de
    // Oftalmología deja el rango sin resultado CON filtros activos (el copy
    // del rango es el de la pestaña Pasadas según M2; en Próximas el vacío
    // propio no menciona el rango).
    final repo = RepoFalso(reservas: [historialDePrueba().first]);
    await _pump(tester, repo);

    await tester.tap(find.text('Pasadas'));
    await tester.pumpAndSettle();
    await _elegirEspecialidad(tester, 'Oftalmología');

    expect(find.text('No hay reservas en el rango seleccionado.'),
        findsOneWidget);
  });

  testWidgets('D10: remontar con el MISMO VM del shell = 0 llamadas y '
      'estado preservado; cada solapa consulta UNA vez su composición',
      (tester) async {
    // Historial con conteo DISTINTO por pestaña (2 próximas, 1 pasada):
    // los badges del heading delatan qué solapa está servida tras el
    // remontaje (2 reservas = Próximas, 1 reserva = Pasadas).
    final repo = RepoFalso(
      reservas: [
        historialDePrueba()[0], // r8 futura Cardiología
        historialDePrueba()[1], // r9 futura Oftalmología
        historialDePrueba()[2], // r6 pasada (medianoche)
      ],
    );

    // El VM vive FUERA de la vista: es la única instancia del shell (la
    // vista de este router lo recibe en cada montaje del builder real).
    // Construir NO consulta (D10: constructor sin efectos).
    final modelo = vmDe(repo);
    expect(repo.llamadas, 0, reason: 'construir el VM es gratis');

    final router = GoRouter(
      initialLocation: '/reservas',
      routes: [
        GoRoute(
          path: '/reservas',
          name: 'reservas',
          builder: (context, state) => Scaffold(
            body: ReservasView(modelo: modelo),
          ),
        ),
        GoRoute(
          path: '/otra',
          name: 'otra',
          // Otra sección del shell: la vista se DESMONTA (dispose) y el
          // VM compartido sobrevive (no hay dispose del VM en la vista).
          builder: (context, state) =>
              const Scaffold(body: Text('Otra sección')),
        ),
      ],
    );
    addTearDown(router.dispose);

    // 1) Primer montaje: UNA consulta (arranque en Próximas).
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp.router(
      routerConfig: router,
    ));
    await tester.pumpAndSettle();
    expect(repo.llamadas, 1, reason: 'el primer montaje consulta UNA vez');
    expect(find.text('2 reservas'), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);

    // 2) Cambio de solapa: consulta (2) y ahora «Pasadas» está servida.
    await tester.tap(find.text('Pasadas'));
    await tester.pumpAndSettle();
    expect(repo.llamadas, 2, reason: 'cambiar solapa re-consulta como hoy');
    expect(find.text('1 reserva'), findsOneWidget);
    expect(find.byKey(const ValueKey('reserva-MS-6')), findsOneWidget);

    // 3) Navegar a OTRA sección: la vista se desmonta, el VM sobrevive.
    router.go('/otra');
    await tester.pumpAndSettle();
    expect(find.byType(ReservasView), findsNothing);

    // 4) Volver a «Reservas»: el shell REMONTA la vista con el MISMO VM →
    //    CERO llamadas nuevas y el estado intacto (solapa Pasadas, badge,
    //    listado de pasadas).
    router.go('/reservas');
    await tester.pumpAndSettle();
    expect(repo.llamadas, 2, reason: 'regresar a la pestaña = 0 llamadas');
    expect(find.byType(ReservasView), findsOneWidget);
    expect(find.text('Reservas pasadas'), findsOneWidget,
        reason: 'solapa activa preservada');
    expect(find.text('1 reserva'), findsOneWidget,
        reason: 'badge/listado de «Pasadas» preservado');
    expect(find.byKey(const ValueKey('reserva-MS-6')), findsOneWidget,
        reason: 'lista preservada sin reconsultar');

    // 5) Volver a «Próximas»: composición ya servida → 0 llamadas.
    await tester.tap(find.text('Próximas'));
    await tester.pumpAndSettle();
    expect(repo.llamadas, 2,
        reason: 'la composición Próximas+sin-filtros ya estaba servida');
    expect(find.text('2 reservas'), findsOneWidget);
  });

  testWidgets('Sin overflow en 320px (regla 5)', (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo, tamano: const Size(320, 900));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
  });

  testWidgets(
      'Carga en vuelo de la PRIMERA consulta: mensaje «Buscando tus '
      'reservas…» + spinner, NUNCA el falso vacío; al resolver, tarjetas',
      (tester) async {
    // Historial del repo EN VUELO (Completer pendiente, patrón del test
    // del portal): la tarjeta arranca hidratándose sin responder aún.
    final pendiente = Completer<List<Reserva>>();
    final repo = RepoFalso(reservas: [])..consultaPendiente = pendiente;

    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_Harness(repo: repo));
    // Con el spinner girando NO hay `pumpAndSettle` todavía: bombeo un
    // frame y la consulta sigue sin responder (cargando en vuelo).
    await tester.pump();

    // Estado «cargando» sin lista previa: bloque centrado con spinner y
    // copy de contexto; ni el estado vacío (mentiría la verdad) ni datos.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Buscando tus reservas…'), findsOneWidget);
    expect(find.text('Todavía no tienes reservas próximas.'), findsNothing);
    expect(find.text('No hay reservas pasadas todavía.'), findsNothing);
    expect(find.text('No hay reservas en el rango seleccionado.'),
        findsNothing);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsNothing);
    expect(tester.takeException(), isNull);

    // Carga resuelta: tarjetas de siempre, sin bloque de carga ni vacío.
    // (El `Completer` bypasea el corte del falso repo: el «backend» del
    // test entrega directamente LAS PRÓXIMAS, como haría el real por D2.)
    pendiente.complete(historialDePrueba().take(2).toList());
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Buscando tus reservas…'), findsNothing);
    expect(find.text('Todavía no tienes reservas próximas.'), findsNothing);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
    expect(find.text('2 reservas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Cero-flash del ARRANQUE: con el catálogo del contexto Y la consulta '
      'del historial aún PENDIENTES, el PRIMER frame ya muestra «Buscando '
      'tus reservas…» y jamás los estados vacíos (el falso «Todavía no '
      'tenés reservas…» no se ve nunca)',
      (tester) async {
    // El hueco fixado: `_cargarContexto()` (catálogo + turnos) corre
    // ANTES de la primera consulta del historial — sin el pulso temprano
    // la vista pintaba el vacío durante esa ventana (el catálogo con
    // rabbit real es lo primero que demora).
    final catalogoEnVuelo = Completer<CatalogoReserva>();
    final historialEnVuelo = Completer<List<Reserva>>();
    final repo = RepoFalso(reservas: historialDePrueba())
      ..catalogoPendiente = catalogoEnVuelo
      ..consultaPendiente = historialEnVuelo;

    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_Harness(repo: repo));
    // UN solo frame: `initState → montar → cargar` dejó `cargando = true`
    // SINCRÓNICAMENTE (antes de CUALQUIER await), así que el primer build
    // ya cae en el guard `cargando && reservas.isEmpty → _bloqueCargaInicial`.
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Buscando tus reservas…'), findsOneWidget);
    // Los tres estados vacíos JAMÁS en ese primer frame:
    expect(find.text('Todavía no tienes reservas próximas.'), findsNothing);
    expect(find.text('No hay reservas pasadas todavía.'), findsNothing);
    expect(find.text('No hay reservas en el rango seleccionado.'),
        findsNothing);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsNothing);
    expect(tester.takeException(), isNull);

    // Ahora sí: contexto e historial resuelven y la tarjeta queda «listo»
    // con las tarjetas de siempre (el Completer del historial bypasea el
    // corte del falso — entrega directamente LAS PRÓXIMAS, como el real).
    catalogoEnVuelo.complete(const CatalogoReserva(
      especialidades: [],
      consultorios: [],
    ));
    historialEnVuelo.complete(historialDePrueba().take(2).toList());
    await tester.pumpAndSettle();

    expect(find.text('Buscando tus reservas…'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
    expect(find.text('2 reservas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Refresco CON lista previa en vuelo: la lista SIGUE visible con la '
      'barra fina y SIN el bloque de mensaje (D4: los previos no se tiran)',
      (tester) async {
    final repo = RepoFalso(reservas: historialDePrueba());
    await _pump(tester, repo); // primera consulta servida: 2 tarjetas

    // Segunda consulta por filtro (orden ▼) EN VUELO: en vez del bloque
    // centrado, la lista previa queda en pantalla + barra fina de refresco.
    final pendiente = Completer<List<Reserva>>();
    repo.consultaPendiente = pendiente;
    await tester.tap(find.byKey(SelectorOrdenReservas.claveDireccion));
    await tester.pump(); // sin `pumpAndSettle`: el spinner sigue girando

    expect(repo.llamadas, 2, reason: 'el filtro reconsulta como hoy');
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget,
        reason: 'la lista previa NO se descarta (D4)');
    expect(find.byType(LinearProgressIndicator), findsOneWidget,
        reason: 'la barra fina queda como señal de refresco');
    expect(find.text('Buscando tus reservas…'), findsNothing,
        reason: 'sin bloque de carga duplicado: no tapa la lista');
    expect(tester.takeException(), isNull);

    // El refresco resuelve: lista nueva (misma data, otra orden según la
    // query del falso), la barra fina desaparece.
    pendiente.complete(historialDePrueba());
    await tester.pumpAndSettle();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('reserva-MS-8')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
