// Widget tests de «Reservar Orden V2» (CU 2.2 fase visual) — plan §10 M3:
// cascada con visibilidad de secciones, textos exactos del mock, orden de
// médicos por próximo disponible, selección única, banner sin selección con
// CERO llamadas al repo, 409 demo → `mensajeDeBackend` + refresco de
// horarios sin perder la selección, y éxito → navegación capturada con el
// paquete `DatosConfirmacionReserva` como `extra`.
//
// El reloj del mock queda fijo en el mismo instante del test del repo
// (lunes 26/10/2026 08:00): todas las expectations de fechas son
// deterministas. Seed Terapia: turno-1 (Dr. Orlando Fernández, miércoles
// 09:00–12:00, cap. 12, consultorio 3, una reserva demo 28/10 10:30) y
// turno-4 (Dr. Felipe Benítez, jueves 08:00–12:00, cap. 16, consultorio 2).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/componentes/boton_principal.dart';
import 'package:medisync/ui/paciente/componentes/aviso_pase_reserva.dart';
import 'package:medisync/ui/paciente/reservar_orden/componentes/calendario_disponibilidad.dart';
import 'package:medisync/ui/paciente/reservar_orden/componentes/especialidad_selector.dart';
import 'package:medisync/ui/paciente/reservar_orden/componentes/tarjeta_horarios.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Envoltorio del mock que registra llamadas y puede forzar un error
/// tipado en la confirmación — patrón de fake inyectado como `AltaTurnoView`.
class ReservaRepoFalso implements ReservaRepo {
  ReservaRepoFalso({DateTime? instante})
    : _interior = ReservaRepoMock(
        ahora: () => instante ?? DateTime(2026, 10, 26, 8),
      );

  final ReservaRepo _interior;
  int llamadasConfirmar = 0;
  int llamadasHorarios = 0;

  /// Fechas que el fake devuelve COMPLETAS (todo reservado).
  Set<DateTime> fechasCompletas = {};

  /// Error tipado a lanzar en el próximo `confirmarReserva` (null → demo).
  ApiError? errorAForzar;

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
    llamadasHorarios += 1;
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
  }) async {
    llamadasConfirmar += 1;
    final error = errorAForzar;
    if (error != null) throw error;
    return _interior.confirmarReserva(
      turnoId: turnoId,
      fecha: fecha,
      hora: hora,
    );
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

/// Pases que no se pueden leer (sin conexión): el aviso queda «sin datos».
class _PasesQueFallan implements PasesPacienteRepo {
  @override
  Future<List<PasePaciente>> listarMisPases() async =>
      throw const ErrorConexion();
}

/// Router mínimo que hospeda la vista con el repo falso y captura la
/// navegación al destino de confirmación (`pushNamed` con `extra`).
class _Harness extends StatelessWidget {
  const _Harness({
    required this.repo,
    required this.registro,
    this.pases,
    this.alCrearReserva,
  });

  final ReservaRepoFalso repo;
  final Map<String, Object?> registro;
  final PasesPacienteRepo? pases;
  final Future<void> Function()? alCrearReserva;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          name: 'formulario',
          builder: (context, state) => ReservarOrdenView(
            repositorio: repo,
            repositorioPases: pases ?? const _PasesFalsos([]),
            alCrearReserva: alCrearReserva,
          ),
        ),
        GoRoute(
          path: RutaApp.pacienteReservaConfirmada.path,
          name: RutaApp.pacienteReservaConfirmada.name,
          pageBuilder: (context, state) => NoTransitionPage<void>(
            key: state.pageKey,
            child: Builder(
              builder: (context) {
                registro['destino'] = GoRouterState.of(context).uri.path;
                registro['extra'] = state.extra;
                return const Text('Destino de confirmación');
              },
            ),
          ),
        ),
      ],
    );
    return MaterialApp.router(routerConfig: router);
  }
}

/// Pantalla hospedada en un router con la vista real y el repo falso.
Future<void> _pumpFormulario(
  WidgetTester tester,
  ReservaRepoFalso repo, {
  Size tamano = const Size(800, 1200),
  Map<String, Object?>? registro,
  PasesPacienteRepo? pases,
  Future<void> Function()? alCrearReserva,
}) async {
  await tester.binding.setSurfaceSize(tamano);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    _Harness(
      repo: repo,
      registro: registro ?? <String, Object?>{},
      pases: pases,
      alCrearReserva: alCrearReserva,
    ),
  );
  await tester.pumpAndSettle();
}

ColorScheme _esquemaCalendario(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(CalendarioDisponibilidad))).colorScheme;

/// Toca el día en el calendario, avanzando de mes si hace falta.
Future<void> _elegirDia(WidgetTester tester, DateTime fecha) async {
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

/// Elige especialidad en el dropdown y espera el cálculo de la cascada.
Future<void> _elegirEspecialidad(WidgetTester tester, String nombre) async {
  // Se toca el campo completo (no el hint): el menú abre igual y sin
  // avisos de hit-test sobre el texto flotante.
  await tester.tap(find.byType(SelectorEspecialidad));
  await tester.pumpAndSettle();
  // `textContaining`: las que exigen pase llevan « · requiere pase».
  await tester.tap(find.textContaining(nombre).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Pantalla inicial: textos del mock y cascada oculta', (
    tester,
  ) async {
    await _pumpFormulario(tester, ReservaRepoFalso());

    expect(find.text('Reservar orden'), findsOneWidget);
    expect(
      find.text('V2'),
      findsNothing,
    ); // la insignia del mock se quitó (afe9001)
    expect(find.text('Selecciona tu consulta médica'), findsOneWidget);
    expect(find.text('Especialidad'), findsOneWidget);
    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    expect(find.text('Confirmar reserva'), findsOneWidget);
    // Secciones ocultas hasta elegir (mock).
    expect(find.text('Médico'), findsNothing);
    expect(find.text('Horarios disponibles'), findsNothing);
    expect(find.text('Fecha y horario elegidos'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El dropdown solo lista especialidades con turnos habilitados', (
    tester,
  ) async {
    await _pumpFormulario(tester, ReservaRepoFalso());

    await tester.tap(find.text('Seleccionar especialidad'));
    await tester.pumpAndSettle();

    for (final conTurnos in [
      'Terapia',
      'Oftalmología',
      'Pediatría',
      'Psiquiatría',
      'Psicología',
      'Urología',
    ]) {
      // Las que exigen pase llevan la marca « · requiere pase».
      expect(find.textContaining(conTurnos), findsWidgets);
    }
    expect(find.text('Psiquiatría · requiere pase'), findsWidgets);
    expect(find.text('Terapia'), findsWidgets);
    // «Cardiología» no tiene turnos: el mock la deja fuera del menú.
    expect(find.textContaining('Cardiología'), findsNothing);
  });

  testWidgets('Confirmar sin selección: banner del mock y CERO llamadas', (
    tester,
  ) async {
    final repo = ReservaRepoFalso();
    await _pumpFormulario(tester, repo);

    await tester.tap(find.text('Confirmar reserva'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Selecciona especialidad, médico y horario para confirmar la reserva.',
      ),
      findsOneWidget,
    );
    expect(repo.llamadasConfirmar, 0);
  });

  testWidgets('Cascada: médicos de Terapia ordenados por próximo disponible', (
    tester,
  ) async {
    await _pumpFormulario(tester, ReservaRepoFalso());

    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();

    expect(find.text('Médico'), findsOneWidget);
    // Orlando (miércoles 28/10, próximo 09:00) antes que Felipe (jueves 29/10):
    // con ancho 580 la grilla queda en una sola columna (el primero arriba).
    final cimaOrlando = tester.getTopLeft(find.text('Dr. Orlando Fernández'));
    final cimaFelipe = tester.getTopLeft(find.text('Dr. Felipe Benítez'));
    expect(cimaOrlando.dy, lessThan(cimaFelipe.dy));
    // Próximo disponible del primero con el formato del mock (sin año).
    expect(
      find.textContaining(
        'Próximo disponible: Miércoles 28 de octubre · 09:00 h',
      ),
      findsOneWidget,
    );
    // Consultorio de presentación y contador de franjas del mock.
    expect(find.text('Consultorio 3'), findsOneWidget);
    expect(find.text('46 horarios libres'), findsOneWidget); // 11+11+12+12
    expect(find.text('64 horarios libres'), findsOneWidget); // 16×4
  });

  testWidgets('Horarios: calendario, día elegido con total y selección única', (
    tester,
  ) async {
    await _pumpFormulario(tester, ReservaRepoFalso());
    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    // Calendario en el mes del primer día disponible; sin día elegido no
    // hay chips todavía.
    expect(find.text('Horarios disponibles'), findsOneWidget);
    expect(find.byType(CalendarioDisponibilidad), findsOneWidget);
    expect(find.text('Octubre 2026'), findsOneWidget);
    expect(
      find.text('Elige un día en verde para ver sus horarios.'),
      findsOneWidget,
    );
    expect(find.text('09:15'), findsNothing);

    // Elegir el día: cabecera con el total real del 28/10 (12 franjas menos
    // la demo 10:30); la franja ocupada demo (10:30) NO está en la lista.
    await _elegirDia(tester, DateTime(2026, 10, 28));
    expect(
      find.text('Miércoles 28 de octubre de 2026 · 11 horarios'),
      findsOneWidget,
    );
    expect(find.text('09:15'), findsOneWidget);
    expect(find.text('10:30'), findsNothing);

    // Selección única: resumen + badge reflejan el último chip elegido.
    await tester.tap(find.text('09:15'));
    await tester.pumpAndSettle();
    expect(find.text('Miércoles 28 de octubre de 2026, 09:15'), findsOneWidget);
    expect(find.text('28 de octubre de 2026, 09:15'), findsOneWidget);

    await tester.tap(find.text('11:45'));
    await tester.pumpAndSettle();
    expect(find.text('Miércoles 28 de octubre de 2026, 11:45'), findsOneWidget);
    expect(find.text('Miércoles 28 de octubre de 2026, 09:15'), findsNothing);
  });

  testWidgets('Confirmar con selección: navegación con el paquete del 201', (
    tester,
  ) async {
    final registro = <String, Object?>{};
    final repo = ReservaRepoFalso();
    var reservasRefrescadas = 0;
    await _pumpFormulario(
      tester,
      repo,
      registro: registro,
      alCrearReserva: () async => reservasRefrescadas++,
    );
    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();
    // Fechas 28/10 y 04/11 del turno-1 tienen reservas DEMO DEL PACIENTE
    // (duplicado en vivo del mock): la confirmación de éxito usa una fecha
    // sin reserva propia — 11/11 (12 franjas, ninguna ocupada).
    await _elegirDia(tester, DateTime(2026, 11, 11));
    await tester.tap(find.text('10:15'));
    await tester.pumpAndSettle();
    expect(
      find.text('Miércoles 11 de noviembre de 2026, 10:15'),
      findsOneWidget,
    );

    // El botón queda bajo el pliegue con la cascada desplegada: el tester
    // no hace scroll solo.
    await tester.ensureVisible(find.text('Confirmar reserva'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar reserva'));
    await tester.pumpAndSettle();

    expect(find.text('Destino de confirmación'), findsOneWidget);
    expect(reservasRefrescadas, 1);
    expect(registro['destino'], '/paciente/reserva-confirmada');
    final extra = registro['extra']! as DatosConfirmacionReserva;
    expect(extra.reserva.id, 74924); // primera reserva nueva del seed
    expect(extra.reserva.estado, EstadoReserva.RESERVADO);
    expect(extra.horaInicioTurno, '10:15');
    expect(extra.nombreEspecialidad, 'Terapia');
    expect(extra.nombreMedico, 'Dr. Orlando Fernández');
    expect(extra.nombreConsultorio, 'Consultorio 3');
    expect(extra.datosPaciente?.nombre, 'Romina Oliveira');
  });

  testWidgets(
    '409 demo (pase de Psiquiatría): banner exacto + horarios refrescados',
    (tester) async {
      final repo = ReservaRepoFalso();
      repo.errorAForzar = ErrorConflicto(
        'La especialidad requiere un pase habilitado y vigente.',
        409,
      );
      // Sin datos de pases (falló su lectura) el front no bloquea: el
      // backend sigue siendo el árbitro y responde 409.
      await _pumpFormulario(tester, repo, pases: _PasesQueFallan());
      await _elegirEspecialidad(tester, 'Psiquiatría');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dr. Andrés Silva'));
      await tester.pumpAndSettle();
      await _elegirDia(tester, DateTime(2026, 10, 30));
      final llamadasAntes = repo.llamadasHorarios;
      await tester.tap(find.text('09:00'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Confirmar reserva'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar reserva'));
      await tester.pumpAndSettle();

      expect(
        find.text('La especialidad requiere un pase habilitado y vigente.'),
        findsOneWidget,
      );
      // El flujo refrescó los horarios del médico tras el error (plan M3).
      expect(repo.llamadasHorarios, greaterThan(llamadasAntes));
      // Sin perder la selección (plan §11): el resumen sigue en pantalla.
      expect(find.text('Viernes 30 de octubre de 2026, 09:00'), findsOneWidget);
    },
  );

  testWidgets('Días sin disponibilidad: grises y no seleccionables', (
    tester,
  ) async {
    await _pumpFormulario(tester, ReservaRepoFalso());
    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    final esquema = _esquemaCalendario(tester);
    // El turno del médico es los miércoles: el jueves 29/10 queda en gris.
    final jueves = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 10, 29)),
    );
    final miercoles = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 10, 28)),
    );
    expect(
      tester.widget<Material>(jueves).color,
      PaletaInicio.clara.fondoControl,
    );
    expect(tester.widget<Material>(miercoles).color, esquema.tertiaryContainer);

    await tester.ensureVisible(jueves);
    await tester.tap(jueves);
    await tester.pumpAndSettle();
    expect(
      find.text('Elige un día en verde para ver sus horarios.'),
      findsOneWidget,
    );

    // El mes siguiente también tiene agenda; el anterior no existe.
    expect(
      tester
          .widget<IconButton>(
            find.byKey(CalendarioDisponibilidad.claveMesAnterior),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(CalendarioDisponibilidad.claveMesSiguiente));
    await tester.pumpAndSettle();
    expect(find.text('Noviembre 2026'), findsOneWidget);
  });

  testWidgets('Día con todos los turnos reservados: rojo y no seleccionable', (
    tester,
  ) async {
    final repo = ReservaRepoFalso()..fechasCompletas = {DateTime(2026, 11, 4)};
    await _pumpFormulario(tester, repo);
    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();

    // El total del médico ya no cuenta el 04/11 (11+12+12 en vez de 46).
    expect(find.text('35 horarios libres'), findsOneWidget);
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(CalendarioDisponibilidad.claveMesSiguiente));
    await tester.pumpAndSettle();

    final esquema = _esquemaCalendario(tester);
    final completo = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 11, 4)),
    );
    expect(tester.widget<Material>(completo).color, esquema.errorContainer);
    expect(find.text('Sin cupos disponibles'), findsOneWidget);

    await tester.ensureVisible(completo);
    await tester.tap(completo);
    await tester.pumpAndSettle();
    expect(find.byType(PanelHorariosDia), findsNothing);
  });

  testWidgets('Al elegir un día la pantalla baja hasta sus horarios', (
    tester,
  ) async {
    await _pumpFormulario(
      tester,
      ReservaRepoFalso(),
      tamano: const Size(800, 700),
    );
    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();

    // Se lleva la celda a la vista SIN tocarla y se mide el desplazamiento.
    final celda = find.byKey(
      CalendarioDisponibilidad.claveDia(DateTime(2026, 10, 28)),
    );
    await tester.ensureVisible(celda);
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final antes = scroll.position.pixels;

    await tester.tap(celda);
    await tester.pumpAndSettle();

    // La pantalla bajó y los horarios del día quedan enteros a la vista.
    expect(scroll.position.pixels, greaterThan(antes));
    final panel = tester.getRect(find.byType(PanelHorariosDia));
    expect(panel.top, greaterThanOrEqualTo(0));
    expect(panel.bottom, lessThanOrEqualTo(700));
  });

  testWidgets('320px: la pantalla renderiza sin overflows en la cascada', (
    tester,
  ) async {
    final repo = ReservaRepoFalso();
    await _pumpFormulario(tester, repo, tamano: const Size(320, 900));
    await _elegirEspecialidad(tester, 'Terapia');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Orlando Fernández'));
    await tester.pumpAndSettle();
    await _elegirDia(tester, DateTime(2026, 10, 28));

    expect(tester.takeException(), isNull);
  });

  group('Aviso de pase (RN-02)', () {
    PasePaciente pase({
      required int especialidadId,
      String estado = PasePaciente.habilitado,
      bool vigente = true,
      DateTime? vence,
    }) => PasePaciente(
      id: 1,
      especialidadId: especialidadId,
      especialidad: 'Psiquiatría',
      fechaVencimiento: vence ?? DateTime(2099, 12, 31),
      estado: estado,
      vigente: vigente,
    );

    Future<int> idDe(String nombre) async {
      final catalogo = await ReservaRepoFalso().cargarCatalogo();
      return catalogo.especialidades.firstWhere((e) => e.nombre == nombre).id;
    }

    testWidgets('Especialidad sin pase: lo indica', (tester) async {
      await _pumpFormulario(tester, ReservaRepoFalso());
      await _elegirEspecialidad(tester, 'Terapia');

      expect(find.byKey(AvisoPaseReserva.clave), findsOneWidget);
      expect(find.text(AvisoPaseReserva.textoNoRequiere), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Requiere pase y no tiene ninguno: lo advierte', (
      tester,
    ) async {
      await _pumpFormulario(tester, ReservaRepoFalso());
      await _elegirEspecialidad(tester, 'Psiquiatría');

      expect(find.text(AvisoPaseReserva.textoSinPase), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Requiere pase y tiene uno vigente: muestra su vencimiento', (
      tester,
    ) async {
      final id = await tester.runAsync(() => idDe('Psiquiatría'));
      await _pumpFormulario(
        tester,
        ReservaRepoFalso(),
        pases: _PasesFalsos([pase(especialidadId: id!)]),
      );
      await _elegirEspecialidad(tester, 'Psiquiatría');

      expect(
        find.text(AvisoPaseReserva.textoTienePase(DateTime(2099, 12, 31))),
        findsOneWidget,
      );
      expect(find.text(AvisoPaseReserva.textoSinPase), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Sin pase: «Confirmar» bloqueado, «Ver mis pases» y días en morado con '
      'la leyenda',
      (tester) async {
        final repo = ReservaRepoFalso();
        await _pumpFormulario(tester, repo);
        await _elegirEspecialidad(tester, 'Psiquiatría');

        expect(find.byKey(AvisoPaseReserva.claveVerPases), findsOneWidget);
        final boton = tester.widget<BotonPrincipal>(
          find.byType(BotonPrincipal),
        );
        expect(boton.onPressed, isNull);

        await tester.tap(find.text('Dr. Andrés Silva'));
        await tester.pumpAndSettle();
        expect(
          find.text(CalendarioDisponibilidad.textoSinPaseValido),
          findsOneWidget,
        );
        final esquema = _esquemaCalendario(tester);
        // Ningún día se puede elegir: todos los días con cupo están en
        // morado.
        final celdas = tester.widgetList<Material>(
          find.descendant(
            of: find.byType(CalendarioDisponibilidad),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Material &&
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'dia-calendario-',
                  ),
            ),
          ),
        );
        expect(
          celdas.where((m) => m.color == esquema.secondaryContainer),
          isNotEmpty,
        );
        expect(
          celdas.where((m) => m.color == esquema.tertiaryContainer),
          isEmpty,
        );
        expect(repo.llamadasConfirmar, 0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('El selector pone primero las que se pueden reservar', (
      tester,
    ) async {
      await _pumpFormulario(tester, ReservaRepoFalso());
      await tester.tap(find.byType(SelectorEspecialidad));
      await tester.pumpAndSettle();

      final psiquiatria = tester.getTopLeft(
        find.text('Psiquiatría · requiere pase').last,
      );
      for (final libre in ['Terapia', 'Pediatría']) {
        expect(
          tester.getTopLeft(find.text(libre).last).dy,
          lessThan(psiquiatria.dy),
          reason: '$libre no exige pase: va antes que las bloqueadas',
        );
      }
    });

    testWidgets('Pase de otra especialidad no cuenta', (tester) async {
      final id = await tester.runAsync(() => idDe('Terapia'));
      await _pumpFormulario(
        tester,
        ReservaRepoFalso(),
        pases: _PasesFalsos([pase(especialidadId: id!)]),
      );
      await _elegirEspecialidad(tester, 'Psiquiatría');

      expect(find.text(AvisoPaseReserva.textoSinPase), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
