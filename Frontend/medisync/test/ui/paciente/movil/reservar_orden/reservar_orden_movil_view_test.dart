import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/datos_demo_reserva.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart' show DiaSemana, EstadoTurno;
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/componentes/aviso_pase_reserva.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/panel_horarios_dia_movil.dart';
import 'package:medisync/ui/paciente/reservar_orden/componentes/calendario_disponibilidad.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/componentes/tarjeta_medico_movil.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Tests widget del wizard MÓVIL contra el CASCADA del repo unificado
/// (M1.4 del plan Móvil 4): la vista no cambia de layout — la agenda la
/// sirve el `ReservaRepo` (mock demo con los seeds re-semillados de la
/// consolidación) y el alta viaja por la firma congelada D-5.
///
/// Reloj fijo: domingo 1/11/2026 08:00 (fechas deterministas; el MS-74921
/// ocupa la franja n.º 7 del 4/11 en el turno-1 de Terapia).

/// Seed base demo (turnos.js re-semillado del móvil) para variantes custom.
DatosDemoReserva seedBase() => DatosDemoReserva.demo(ahora: () => ahoraFija);

/// Variante de test del seed: turnos/ocupación/suspensiones custom.
DatosDemoReserva seedCon({
  List<TurnoReservable>? turnos,
  List<ReservaDemo> reservas = const [],
  Map<int, DateTime> suspensiones = const {},
}) {
  final base = seedBase();
  return DatosDemoReserva(
    especialidades: base.especialidades,
    consultorios: base.consultorios,
    turnos: turnos ?? base.turnos,
    reservasDemo: reservas,
    pases: base.pases,
    suspensiones: suspensiones,
    paciente: base.paciente,
    idPaciente: base.idPaciente,
    idPrimeraReservaNueva: base.idPrimeraReservaNueva,
  );
}

final ahoraFija = DateTime(2026, 11, 1, 8);

/// Repo falso (interfaz unificada): delega la AGENDA en el mock real
/// (con distintos seeds por constructor) y captura cada
/// `confirmarReserva`, pudiendo forzar error tipado o futuro pendiente.
/// CERO llamadas esperadas = la validación va por delante del repo.
class _RepoCreacion implements ReservaRepo {
  _RepoCreacion({this.rechazo, this.pendiente, DatosDemoReserva? datos})
    : _interior = ReservaRepoMock(ahora: () => ahoraFija, datos: datos);

  final ReservaRepo _interior;
  final ApiError? rechazo;
  final Completer<Reserva>? pendiente;

  int llamadas = 0;
  int? turnoIdRecibido;

  /// Fechas que el fake devuelve COMPLETAS (todo reservado).
  Set<DateTime> fechasCompletas = {};
  DateTime? fechaRecibida;
  String? horaRecibida;

  @override
  Future<CatalogoReserva> cargarCatalogo() => _interior.cargarCatalogo();

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      _interior.listarTurnosHabilitados();

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) async => {
    for (final turno in turnos) turno.id: await horariosDeTurno(turno),
  };

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) async {
    final dias = await _interior.horariosDeTurno(turno);
    return [
      for (final dia in dias)
        fechasCompletas.contains(dia.fecha)
            ? DiaDisponible(fecha: dia.fecha, grupos: const [], total: 0)
            : dia,
    ];
  }

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) {
    llamadas++;
    turnoIdRecibido = turnoId;
    fechaRecibida = fecha;
    horaRecibida = hora;
    final rechazoLocal = rechazo;
    if (rechazoLocal != null) throw rechazoLocal;
    final pendienteLocal = pendiente;
    return pendienteLocal != null
        ? pendienteLocal.future
        : Future.value(_reserva());
  }

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _interior.datosDelPaciente();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      _interior.obtenerReservasPaciente(pacienteId);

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
  }) => _interior.historialReservasPaciente(pacienteId, filtros: filtros);
}

Reserva _reserva() => Reserva(
  id: 74990,
  turnoId: 1,
  fecha: DateTime(2026, 11, 4),
  numeroEnTurno: 1,
  estado: EstadoReserva.RESERVADO,
  medicoId: 1,
  especialidadId: 1,
  pacienteId: 1,
);

/// Repo del Fix review F5: primer envío feliz; los siguientes lanzan el
/// 409 del contrato para verificar que el banner de éxito no conviva.
class _RepoExitoLuegoConflicto implements ReservaRepo {
  _RepoExitoLuegoConflicto()
    : _interior = ReservaRepoMock(ahora: () => ahoraFija);

  final ReservaRepo _interior;
  int llamadas = 0;

  @override
  Future<CatalogoReserva> cargarCatalogo() => _interior.cargarCatalogo();

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      _interior.listarTurnosHabilitados();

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
      _interior.horariosDeTurno(turno);

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) async {
    llamadas++;
    if (llamadas > 1) {
      throw const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      );
    }
    return _reserva();
  }

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _interior.datosDelPaciente();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      _interior.obtenerReservasPaciente(pacienteId);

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
  }) => _interior.historialReservasPaciente(pacienteId, filtros: filtros);
}

/// Pases fijos del paciente para el aviso de pase del wizard.
class _PasesFalsos implements PasesPacienteRepo {
  const _PasesFalsos(this.pases);

  final List<PasePaciente> pases;

  @override
  Future<List<PasePaciente>> listarMisPases() async => pases;
}

/// Router mínimo de prueba (mismo contorno que los tests del plan 0): la
/// vista vive en un `Scaffold` propio y el gancho `alConfirmar` queda a la
/// vista del test — la pantalla de confirmación es parte del M4.
GoRouter _routerWizard({
  required ReservaRepo repo,
  void Function(DatosConfirmacionReserva)? alConfirmar,
  Future<void> Function()? alCrearReserva,
  List<PasePaciente> pases = const [],
}) => GoRouter(
  initialLocation: RutaApp.pacienteReservarOrden.path,
  routes: [
    GoRoute(
      path: RutaApp.pacienteReservarOrden.path,
      name: RutaApp.pacienteReservarOrden.name,
      builder: (_, _) => Scaffold(
        body: SafeArea(
          child: ReservarOrdenMovilView(
            repositorio: repo,
            alConfirmar: alConfirmar,
            alCrearReserva: alCrearReserva,
            repositorioPases: _PasesFalsos(pases),
          ),
        ),
      ),
    ),
  ],
);

/// Rellena la cascada demo hasta el chip [hora]: Terapia → Dr. Orlando
/// Fernández → día del calendario (4/11) → chip.
Future<void> elegirDemo(WidgetTester tester, {String hora = '09:00'}) async {
  await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Terapia').last);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
  await tester.tap(find.text('Dr. Orlando Fernández'));
  await tester.pumpAndSettle();
  await tocarDiaCalendario(tester, DateTime(2026, 11, 4));
  await tester.ensureVisible(find.text(hora));
  await tester.tap(find.text(hora));
  await tester.pumpAndSettle();
}

/// Toca el día [fecha] del calendario de disponibilidad, avanzando de mes
/// si hace falta.
Future<void> tocarDiaCalendario(WidgetTester tester, DateTime fecha) async {
  final celda = find.byKey(CalendarioDisponibilidad.claveDia(fecha));
  for (var i = 0; i < 12 && celda.evaluate().isEmpty; i++) {
    final siguiente = find.byKey(CalendarioDisponibilidad.claveMesSiguiente);
    await tester.ensureVisible(siguiente);
    await tester.tap(siguiente);
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(celda);
  await tester.pumpAndSettle();
  await tester.tap(celda);
  await tester.pumpAndSettle();
}

Finder get _botonConfirmar =>
    find.widgetWithText(FilledButton, 'Confirmar reserva');

/// Los turnos del lunes de Sofía en dos consultorios (agrupación).
List<TurnoReservable> _turnosPsicologiaDosConsultorios() => [
  const TurnoReservable(
    id: 31,
    medicoId: 7,
    especialidadId: 5,
    consultorioId: 2,
    diaSemana: DiaSemana.LUNES,
    horaInicio: '08:00:00',
    horaFin: '10:00:00',
    estado: EstadoTurno.HABILITADO,
    capacidadMaxima: 4,
    nombreMedico: 'Dra. Sofía Castro',
    nombreEspecialidad: 'Psicología',
    nombreConsultorio: 'Consultorio 2',
  ),
  const TurnoReservable(
    id: 32,
    medicoId: 7,
    especialidadId: 5,
    consultorioId: 5,
    diaSemana: DiaSemana.LUNES,
    horaInicio: '09:00:00',
    horaFin: '11:00:00',
    estado: EstadoTurno.HABILITADO,
    capacidadMaxima: 4,
    nombreMedico: 'Dra. Sofía Castro',
    nombreEspecialidad: 'Psicología',
    nombreConsultorio: 'Consultorio 5',
  ),
];

/// Los dos turnos de Terapia suspendidos DESDE HOY (sin disponibilidad).
List<TurnoReservable> _turnosTerapiaSuspendidos() => [
  const TurnoReservable(
    id: 21,
    medicoId: 1,
    especialidadId: 1,
    consultorioId: 3,
    diaSemana: DiaSemana.MARTES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    estado: EstadoTurno.HABILITADO,
    capacidadMaxima: 8,
    nombreMedico: 'Dr. Orlando Fernández',
    nombreEspecialidad: 'Terapia',
    nombreConsultorio: 'Consultorio 3',
  ),
  const TurnoReservable(
    id: 22,
    medicoId: 2,
    especialidadId: 1,
    consultorioId: 2,
    diaSemana: DiaSemana.MIERCOLES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    estado: EstadoTurno.HABILITADO,
    capacidadMaxima: 8,
    nombreMedico: 'Dr. Felipe Benítez',
    nombreEspecialidad: 'Terapia',
    nombreConsultorio: 'Consultorio 2',
  ),
];

void main() {
  testWidgets('Render inicial: selector y confirmar sin cascada abierta', (
    tester,
  ) async {
    final router = _routerWizard(repo: _RepoCreacion());
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    // La cascada no abrió ninguna sección todavía.
    expect(find.text('Médico'), findsNothing);
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(find.text('Confirmar reserva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Aviso de pase (RN-02)', () {
    Future<void> elegir(WidgetTester tester, String etiqueta) async {
      await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(etiqueta).last);
      await tester.pumpAndSettle();
    }

    testWidgets('El menú marca las que requieren pase y el aviso lo explica', (
      tester,
    ) async {
      final router = _routerWizard(repo: _RepoCreacion());
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await elegir(tester, 'Terapia');
      expect(find.text(AvisoPaseReserva.textoNoRequiere), findsOneWidget);

      // Sin pase: marca en cursiva y color ámbar.
      await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
      await tester.pumpAndSettle();
      final marca =
          (tester
                          .widget<Text>(
                            find.text('Psiquiatría · requiere pase').last,
                          )
                          .textSpan!
                      as TextSpan)
                  .children!
                  .single
              as TextSpan;
      expect(marca.style, AppTheme.textoMarcaRequierePase);
      expect(marca.style!.fontStyle, FontStyle.italic);
      expect(marca.style!.color, AppTheme.colorRequierePase);
      await tester.tap(find.text('Psiquiatría · requiere pase').last);
      await tester.pumpAndSettle();
      // El campo muestra el nombre limpio; el aviso dice que no tiene pase.
      expect(find.text('Psiquiatría'), findsOneWidget);
      expect(find.text(AvisoPaseReserva.textoSinPase), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Con pase vigente muestra hasta cuándo vale', (tester) async {
      final catalogo = await tester.runAsync(
        () => _RepoCreacion().cargarCatalogo(),
      );
      final psiquiatria = catalogo!.especialidades.firstWhere(
        (e) => e.nombre == 'Psiquiatría',
      );
      final router = _routerWizard(
        repo: _RepoCreacion(),
        pases: [
          PasePaciente(
            id: 1,
            especialidadId: psiquiatria.id,
            especialidad: 'Psiquiatría',
            fechaVencimiento: DateTime(2099, 12, 31),
            estado: PasePaciente.habilitado,
            vigente: true,
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // Con pase vigente el menú la resalta como « · tienes pase» (verde).
      await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
      await tester.pumpAndSettle();
      expect(find.text('Psiquiatría · requiere pase'), findsNothing);
      final opcion = find.text('Psiquiatría · tienes pase');
      expect(opcion, findsOneWidget);
      final marca =
          (tester.widget<Text>(opcion).textSpan! as TextSpan).children!.single
              as TextSpan;
      expect(marca.style, AppTheme.textoMarcaTienePase);
      expect(marca.style!.fontStyle, FontStyle.italic);
      await tester.tap(opcion);
      await tester.pumpAndSettle();

      expect(
        find.text(AvisoPaseReserva.textoTienePase(DateTime(2099, 12, 31))),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Paso 2 · elegir especialidad muestra los médicos ordenados '
      'con su próximo disponible', (tester) async {
    final router = _routerWizard(repo: _RepoCreacion());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();

    // Médicos derivados de los turnos demo, ordenados por próximo: el Dr.
    // Fernández arranca el miércoles 4/11 a las 09:00 y Benítez el
    // jueves 5/11 a las 08:00.
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    await tester.ensureVisible(find.text('Dr. Felipe Benítez'));
    expect(find.text('Dr. Felipe Benítez'), findsOneWidget);
    final arriba = tester.getTopLeft(find.text('Dr. Orlando Fernández')).dy;
    final abajo = tester.getTopLeft(find.text('Dr. Felipe Benítez')).dy;
    expect(arriba, lessThan(abajo));
    // Líneas del mockup: «Próximo disponible: …» + meta de consultorios.
    expect(
      find.text('Próximo disponible: Miércoles 4 de noviembre · 09:00 h'),
      findsOneWidget,
    );
    expect(find.text('Consultorio 3 · 46 horarios libres'), findsOneWidget);
    expect(
      find.text('Próximo disponible: Jueves 5 de noviembre · 08:00 h'),
      findsOneWidget,
    );
    expect(find.text('Consultorio 2 · 64 horarios libres'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Paso 3 · elegir médico muestra las fechas («Horarios '
      'disponibles») y el check en la tarjeta elegida', (tester) async {
    final router = _routerWizard(repo: _RepoCreacion());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    expect(find.text('Horarios disponibles'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    // El check vive en la tarjeta DEL ELEGIDO (resto sin check).
    final tarjetaElegida = find
        .byType(TarjetaMedicoMovil)
        .evaluate()
        .map((elemento) => elemento.widget as TarjetaMedicoMovil)
        .where((tarjeta) => tarjeta.seleccionado)
        .single;
    expect(tarjetaElegida.medico.nombre, 'Dr. Orlando Fernández');
    // Calendario sin día elegido: todavía no hay horarios a la vista.
    expect(find.byType(CalendarioDisponibilidad), findsOneWidget);
    expect(
      find.text('Elige un día en verde para ver sus horarios.'),
      findsOneWidget,
    );
    // Primer día: 12 números del turno menos la franja del seed MS-74921
    // (número 7, 10:30).
    await tocarDiaCalendario(tester, DateTime(2026, 11, 4));
    expect(find.text('Miércoles 4 de noviembre · 11 horarios'), findsOneWidget);
    await tocarDiaCalendario(tester, DateTime(2026, 11, 11));
    expect(
      find.text('Miércoles 11 de noviembre · 11 horarios'),
      findsOneWidget,
    );
    await tocarDiaCalendario(tester, DateTime(2026, 11, 25));
    expect(
      find.text('Miércoles 25 de noviembre · 12 horarios'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cascada en avance: nueva especialidad borra médico, horario '
      'y resumen', (tester) async {
    final router = _routerWizard(repo: _RepoCreacion());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    // Estado intermedio: resumen conforme al slot elegido.
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );

    // El selector volvió a lo alto de la página ante el scroll de la demo.
    await tester.ensureVisible(
      find.byKey(const ValueKey('selector-especialidad')),
    );
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pediatría').last);
    await tester.pumpAndSettle();

    // Reset del mockup: médico/horario ya no valen; hay médicos nuevos.
    expect(find.text('Dr. Orlando Fernández'), findsNothing);
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(find.text('Miércoles 4 de noviembre de 2026, 09:00'), findsNothing);
    expect(find.text('Fecha y horario elegidos'), findsNothing);
    expect(find.text('Dr. Enrique Ramírez'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Acordeón y chips: abrir, elegir hora y cambiarla (selección '
      'única actualiza badge y resumen)', (tester) async {
    final router = _routerWizard(repo: _RepoCreacion());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    // Con horario seleccionado: badge, resumen y tarjeta del día marcada.
    expect(find.text('4 de noviembre de 2026, 09:00'), findsOneWidget);
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:00'),
      findsOneWidget,
    );
    final panel = tester.widget<PanelHorariosDiaMovil>(
      find.byType(PanelHorariosDiaMovil),
    );
    expect(panel.horarioElegido, isNotNull);

    // Cambiar de hora pisa la selección anterior (aria-pressed del mock).
    await tester.ensureVisible(find.text('09:15'));
    await tester.tap(find.text('09:15'));
    await tester.pumpAndSettle();

    expect(find.text('4 de noviembre de 2026, 09:15'), findsOneWidget);
    expect(
      find.text('Miércoles 4 de noviembre de 2026, 09:15'),
      findsOneWidget,
    );
    expect(find.text('Miércoles 4 de noviembre de 2026, 09:00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Médico sin disponibilidad: leyenda del mock sin acordeones', (
    tester,
  ) async {
    // Ambos turnos suspendidos DESDE HOY: nada reservable en 28 días.
    final router = _routerWizard(
      repo: _RepoCreacion(
        datos: seedCon(
          turnos: _turnosTerapiaSuspendidos(),
          suspensiones: {21: DateTime(2026, 11, 1), 22: DateTime(2026, 11, 1)},
        ),
      ),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Sin disponibilidad en las próximas cuatro semanas'),
      findsNWidgets(2),
    );
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Agrupación por consultorio: hint de consultorio cuando el '
      'día trae más de un grupo', (tester) async {
    final router = _routerWizard(
      repo: _RepoCreacion(
        datos: seedCon(turnos: _turnosPsicologiaDosConsultorios()),
      ),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Psicología').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dra. Sofía Castro'));
    await tester.tap(find.text('Dra. Sofía Castro'));
    await tester.pumpAndSettle();

    // Los turnos del lunes en dos consultorios se unen en UNA fecha.
    await tocarDiaCalendario(tester, DateTime(2026, 11, 2));
    expect(find.text('Lunes 2 de noviembre · 8 horarios'), findsOneWidget);
    expect(find.text('Consultorio 2'), findsOneWidget);
    expect(find.text('Consultorio 5'), findsOneWidget);
    // Horas asc dentro de cada grupo (el 09:00 aparece en los dos).
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('09:00'), findsNWidgets(2));
    expect(find.text('10:30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Submit sin selección: banner del mockup y CERO llamadas', (
    tester,
  ) async {
    final repo = _RepoCreacion();
    final router = _routerWizard(repo: repo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    // Texto EXACTO del mockup y el repositorio sin toquetearse.
    expect(
      find.text(
        'Selecciona especialidad, médico y horario para confirmar la reserva.',
      ),
      findsOneWidget,
    );
    expect(repo.llamadas, 0);
  });

  testWidgets('Submit feliz: el repo recibe el horario elegido (firma D-5) '
      'y la vista entrega el paquete de confirmación', (tester) async {
    DatosConfirmacionReserva? entregada;
    var refrescos = 0;
    final repo = _RepoCreacion();
    final router = _routerWizard(
      repo: repo,
      alConfirmar: (datos) => entregada = datos,
      alCrearReserva: () async => refrescos++,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    expect(repo.llamadas, 1);
    expect(repo.turnoIdRecibido, 1); // turno-1 → id int del contrato
    expect(repo.horaRecibida, '09:00:00'); // transporte 'HH:mm:ss' (D-5)
    expect(repo.fechaRecibida, DateTime(2026, 11, 4));
    expect(entregada!.reserva.id, 74990);
    expect(entregada!.reserva.fecha, DateTime(2026, 11, 4));
    expect(entregada!.horaInicioTurno, '09:00');
    expect(entregada!.nombreEspecialidad, 'Terapia');
    expect(entregada!.nombreConsultorio, 'Consultorio 3');
    expect(refrescos, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Doble envío: botón deshabilitado mientras va el alta', (
    tester,
  ) async {
    final pendiente = Completer<Reserva>();
    var entregas = 0;
    final repo = _RepoCreacion(pendiente: pendiente);
    final router = _routerWizard(repo: repo, alConfirmar: (_) => entregas++);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pump(); // un frame: el alta sigue pendiente
    expect(repo.llamadas, 1);
    expect(entregas, 0);
    expect(tester.widget<FilledButton>(_botonConfirmar).onPressed, isNull);

    pendiente.complete(_reserva());
    await tester.pumpAndSettle();

    // Una única entrega y el botón desbloqueado.
    expect(entregas, 1);
    expect(tester.widget<FilledButton>(_botonConfirmar).onPressed, isNotNull);
  });

  testWidgets('409: banner con mensajeDeBackend, horario limpio y chips de '
      'nuevo disponibles', (tester) async {
    final repo = _RepoCreacion(
      rechazo: const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      ),
    );
    final router = _routerWizard(repo: repo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    expect(
      find.text('La hora seleccionada ya no está disponible para esa fecha.'),
      findsOneWidget,
    );
    // La elección se descarta: el resumen desaparece.
    expect(find.text('Fecha y horario elegidos'), findsNothing);
    // La agenda sigue servida (re-render post-409) y el botón vuelve.
    expect(find.text('Miércoles 4 de noviembre · 11 horarios'), findsOneWidget);
    expect(tester.widget<FilledButton>(_botonConfirmar).onPressed, isNotNull);
    expect(repo.llamadas, 1);
  });

  testWidgets('404: banner con el detalle del contrato', (tester) async {
    final repo = _RepoCreacion(
      rechazo: const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      ),
    );
    final router = _routerWizard(repo: repo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await elegirDemo(tester);

    await tester.ensureVisible(_botonConfirmar);
    await tester.tap(_botonConfirmar);
    await tester.pumpAndSettle();

    expect(
      find.text('El turno no está disponible para la fecha indicada.'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(_botonConfirmar).onPressed, isNotNull);
    expect(repo.llamadas, 1);
  });

  testWidgets(
    'Fix review F5: el banner de éxito del fallback NO convive con el error '
    'de un nuevo envío',
    (tester) async {
      final repo = _RepoExitoLuegoConflicto();
      final router = _routerWizard(repo: repo);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await elegirDemo(tester);

      // Primer envío feliz SIN alConfirmar → banner de éxito del fallback.
      await tester.ensureVisible(_botonConfirmar);
      await tester.tap(_botonConfirmar);
      await tester.pumpAndSettle();
      expect(find.text('Reserva MS-74990 confirmada.'), findsOneWidget);

      // Segundo envío (la selección sigue en el VM): el banner de éxito se
      // limpia al (re)enviar y aparece SOLO el banner del error del 409.
      await tester.ensureVisible(_botonConfirmar);
      await tester.tap(_botonConfirmar);
      await tester.pumpAndSettle();

      expect(find.text('Reserva MS-74990 confirmada.'), findsNothing);
      expect(
        find.text('La hora seleccionada ya no está disponible para esa fecha.'),
        findsOneWidget,
      );
      // El error no consumió llamadas extra del repo (2 en total).
      expect(repo.llamadas, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('El wizard demo completo no se desborda en 320 y 430', (
    tester,
  ) async {
    for (final ancho in [320.0, 430.0]) {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = _routerWizard(repo: _RepoCreacion());
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await elegirDemo(tester);
      // Cascada completa desplegada con chips: sin overflows.
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Calendario: día con todo reservado en rojo y no seleccionable', (
    tester,
  ) async {
    final repo = _RepoCreacion()..fechasCompletas = {DateTime(2026, 11, 11)};
    final router = _routerWizard(repo: repo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    final completo = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 11, 11)),
    );
    expect(tester.widget<Material>(completo).color, AppTheme.fondoDiaCompleto);
    final libre = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 11, 4)),
    );
    expect(tester.widget<Material>(libre).color, AppTheme.fondoDiaDisponible);

    await tester.ensureVisible(completo);
    await tester.tap(completo);
    await tester.pumpAndSettle();
    expect(find.byType(PanelHorariosDiaMovil), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Calendario: al elegir un día la pantalla baja a sus horarios', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = _routerWizard(repo: _RepoCreacion());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selector-especialidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapia').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dr. Orlando Fernández'));
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    // Se lleva la celda a la vista SIN tocarla y se mide el desplazamiento.
    final celda = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 11, 4)),
    );
    await tester.ensureVisible(celda);
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final antes = scroll.position.pixels;

    await tester.tap(celda);
    await tester.pumpAndSettle();

    expect(scroll.position.pixels, greaterThan(antes));
    final panel = tester.getRect(find.byType(PanelHorariosDiaMovil));
    expect(panel.top, greaterThanOrEqualTo(0));
    expect(panel.top, lessThan(640));
    expect(tester.takeException(), isNull);
  });
}
