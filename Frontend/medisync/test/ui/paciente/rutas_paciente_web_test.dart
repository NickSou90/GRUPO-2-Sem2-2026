// Tests de routing WEB/escritorio del paciente (RF-10 web, plan §6 M4):
// navegar a `/paciente/reservas-vigentes` en ESCRITORIO monta la vista REAL
// `ReservasView` (ya NO cae en `PaginaProvisional`) y el `NavbarPaciente`
// marca la pestaña «Reservas» como activa. El mapeo
// `RutaApp.pacienteReservasVigentes => SeccionPaciente.reservasVigentes`
// queda CONGELADO (D1: ni el id ni la ruta cambian — solo la etiqueta, M0).
// Los tests llaman los helpers públicos `vistaDeSeccionPaciente` con
// `movil: false` porque en el host de pruebas `esClienteMovil` es `const`
// móvil (mismo patrón del espejo web de `rutas_paciente_movil_test.dart`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/consultas_repo.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historia_clinica.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/componentes/pagina_contenido.dart';
import 'package:medisync/ui/compartidas/novedades/grilla_novedades.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view_model.dart';
import 'package:medisync/ui/paciente/novedades/novedades_paciente_view.dart';
import 'package:medisync/ui/paciente/reservas/reservas_view.dart';
import 'package:medisync/ui/paciente/reservas/reservas_view_model.dart';

/// Fake del repo de CONSULTAS (Historia Clínica): la pestaña «Reservas» no
/// lo toca (es requisito de composición de `vistaDeSeccionPaciente`).
class _ConsultasFalso implements ConsultasRepo {
  // Interfaz EVOLUCIONADA en Frontend (RF-12/13: filtros + orden y catálogo
  // de especialidades); el fake mantiene la promesa del original: la
  // pestaña «Reservas» no toca el historial, así que cualquier llamada
  // revienta.
  @override
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  }) => throw UnimplementedError('el camino «Reservas» no consulta historial');

  @override
  Future<List<Especialidad>> listarEspecialidades() =>
      throw UnimplementedError('el camino «Reservas» no lista especialidades');

  @override
  Future<String?> marcarNotificacionLeida(String pacienteId) =>
      throw UnimplementedError('el camino «Reservas» no marca leídas');

  @override
  Future<ConsultaClinica> detalleConsulta(String consultaId) =>
      throw UnimplementedError('el camino «Reservas» no abre detalle');
}

/// Fake del repo de RESERVAS: historial VACÍO determinista (a la vista solo
/// le importa que monte real: la cobertura de su contenido vive en
/// `reservas_view_test.dart`) y contexto del mock demo (D5). D10: anota el
/// contador de llamas AL HISTORIAL — la métrica del test de ida y vuelta.
/// D10-portal (M5): anota TAMBIÉN las llamadas de la tarjeta «Próxima
/// consulta» del portal (`obtenerReservasPaciente`) — la ida y vuelta por
/// «Inicio» reataca la tarjeta servida con CERO llamadas nuevas.
class _ReservasFalso implements ReservaRepo {
  final ReservaRepo _contexto = ReservaRepoMock();

  /// Consultas al historial vivas en el VM compartido del shell (D10:
  /// 1 en la primera visita a «Reservas», 0 en las siguientes).
  int llamadasHistorial = 0;

  /// Consultas del portal (`obtenerReservasPaciente`) del VM compartido
  /// del shell (D10-portal: 1 en la primera visita al inicio del
  /// ESCRITORIO, 0 en los remontajes).
  int llamadasPortal = 0;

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
    llamadasHistorial++;
    return const [];
  }

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) async {
    llamadasPortal++;
    return const [];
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
  }) =>
      _contexto.confirmarReserva(turnoId: turnoId, fecha: fecha, hora: hora);

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _contexto.datosDelPaciente();
}

/// Router de prueba que replica el contorno de `crearRutasPaciente` con el
/// shell de ESCRITORIO (`movil: false` fijo en el build) y los builders
/// reales: `seleccionarShellPaciente` + `vistaDeSeccionPaciente` con los
/// repos falso COMPARTIDOS del shell (única instancia por route builder,
/// igual que el shell real le pasa `reservas` a todas las vistas) y el VM
/// de «Reservas» COMPARTIDO del shell (D10) — [reservasFalso] inyectable
/// para que el test de ida y vuelta lea su contador.
GoRouter _routerPacienteWeb({
  required String ubicacionInicial,
  _ReservasFalso? reservasFalso,
}) {
  final novedades = NovedadesViewModel();
  final reservas = reservasFalso ?? _ReservasFalso();
  // D10: la ÚNICA instancia del VM «Reservas» del shell (construcción
  // gratuita; solo `montar()` consulta y lo hace la vista web). D10-portal
  // (M5): igual criterio para la ÚNICA instancia del VM de la tarjeta
  // «Próxima consulta» (solo `montar()` consulta y lo hace la vista de
  // escritorio del inicio).
  final modeloReservas = ReservasViewModel(repositorio: reservas);
  final modeloPortal = InicioPacienteMovilViewModel(
    repositorio: reservas,
    novedades: novedades,
  );
  return GoRouter(
    initialLocation: ubicacionInicial,
    routes: [
      ShellRoute(
        builder: (context, state, nav) => seleccionarShellPaciente(
          context,
          movil: false,
          seccionActual: SeccionPaciente.values.firstWhere(
            (seccion) => seccion.ruta.name == state.topRoute?.name,
          ),
          child: nav,
        ),
        routes: [
          for (final seccion in SeccionPaciente.values)
            GoRoute(
              path: seccion.ruta.path,
              name: seccion.ruta.name,
              builder: (context, state) => vistaDeSeccionPaciente(
                context,
                seccion: seccion,
                movil: false,
                novedades: novedades,
                reservas: reservas,
                modeloReservas: modeloReservas,
                modeloPortal: modeloPortal,
                consultasHistoria: _ConsultasFalso(),
                pacienteId: null, // sin sesión (demo) — RN-08
              ),
            ),
        ],
      ),
    ],
  );
}

/// Pestaña del `NavbarPaciente` marcada ACTIVA (semántica del shell).
Finder _pestaanaActiva(String etiqueta) => find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.selected == true &&
          widget.child is Text &&
          (widget.child as Text).data == etiqueta,
    );

/// Escritorio con la navegación del paciente completa en la barra. La fuente
/// de los tests dibuja cada letra tan ancha como su tamaño, así que los
/// textos ocupan bastante más que en la app: a 1280 px la barra (con la
/// campana de notificaciones) ya pasa al menú hamburguesa, y con «Mis pases»
/// (5 secciones) tampoco entra a 1440 px.
const _tamanoEscritorio = Size(1680, 1000);

void main() {
  testWidgets(
    'Web: «Novedades» de la barra abre su propia página con la grilla de '
    'tarjetas y queda marcada',
    (tester) async {
      await tester.binding.setSurfaceSize(_tamanoEscritorio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = _routerPacienteWeb(
        ubicacionInicial: RutaApp.pacienteNovedades.path,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NovedadesPacienteView), findsOneWidget);
      expect(find.byType(GrillaNovedades), findsOneWidget);
      expect(find.text(NovedadesPacienteView.titulo), findsOneWidget);
      expect(_pestaanaActiva('Novedades'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Deep-link /paciente/reservas-vigentes en escritorio monta ReservasView '
    'REAL (no PaginaProvisional) y marca «Reservas» activa en el navbar',
    (tester) async {
      await tester.binding.setSurfaceSize(_tamanoEscritorio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = _routerPacienteWeb(
        ubicacionInicial: RutaApp.pacienteReservasVigentes.path,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservasVigentes.path,
      );
      // La vista REAL está montada (RF-10/M4)…
      expect(find.byType(ReservasView), findsOneWidget);
      // …NO la página provisional (regresión del plan: el case de escritorio
      // `reservasVigentes` ya no cae en el default).
      expect(find.byType(PaginaProvisional), findsNothing);
      // Su tarjeta blanca con el título del mockup (el MISMO literal
      // «Reservas» es la etiqueta del navbar M0 — dos Text en pantalla).
      expect(find.text('Reservas'), findsWidgets);
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      // El navbar marca la pestaña «Reservas» (SOLO ella).
      expect(_pestaanaActiva('Reservas'), findsOneWidget);
      expect(_pestaanaActiva('Inicio'), findsNothing);
      expect(find.byType(NavbarPaciente), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tocar «Reservas» en el navbar de escritorio navega a '
    '/paciente/reservas-vigentes y monta la vista real con la instancia '
    'COMPARTIDA del repo del shell',
    (tester) async {
      await tester.binding.setSurfaceSize(_tamanoEscritorio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = _routerPacienteWeb(
        ubicacionInicial: RutaApp.paciente.path,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // Partida: portal de escritorio del paciente.
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      expect(find.byType(ReservasView), findsNothing);

      // El botón del navbar «Reservas» (M0: etiqueta nueva, id congelado).
      final opcion = find.widgetWithText(TextButton, 'Reservas');
      await tester.ensureVisible(opcion);
      await tester.tap(opcion);
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservasVigentes.path,
      );
      expect(find.byType(ReservasView), findsOneWidget);
      expect(find.byType(PaginaProvisional), findsNothing);
      expect(find.text('Próximas'), findsOneWidget);
      expect(_pestaanaActiva('Reservas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'D10: ida y vuelta a /paciente/reservas-vigentes — el repo compartido '
    'del shell consultó el historial UNA vez (la vuelta reusa el VM '
    'compartido, CERO llamadas en el remontaje)',
    (tester) async {
      await tester.binding.setSurfaceSize(_tamanoEscritorio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final reservas = _ReservasFalso();
      final router = _routerPacienteWeb(
        ubicacionInicial: RutaApp.pacienteReservasVigentes.path,
        reservasFalso: reservas,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // IDA: primera visita al pestaña «Reservas» → 1 consulta del
      // historial del VM compartido.
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservasVigentes.path,
      );
      expect(find.byType(ReservasView), findsOneWidget);
      expect(reservas.llamadasHistorial, 1,
          reason: 'el primer montaje consulta UNA vez');

      // A OTRA sección: la vista se desmonta; el VM del shell sobrevive.
      final inicio = find.widgetWithText(TextButton, 'Inicio');
      await tester.ensureVisible(inicio);
      await tester.tap(inicio);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      expect(find.byType(ReservasView), findsNothing);

      // VUELTA: remontaje de «Reservas» con el MISMO VM → 0 llamadas.
      final reservasLink = find.widgetWithText(TextButton, 'Reservas');
      await tester.ensureVisible(reservasLink);
      await tester.tap(reservasLink);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservasVigentes.path,
      );
      expect(find.byType(ReservasView), findsOneWidget);
      expect(find.byType(PaginaProvisional), findsNothing);
      expect(reservas.llamadasHistorial, 1,
          reason: 'regresar a la pestaña NO reconsulta el historial');

      // D10-portal (M5): IDA por «Inicio» — el remontaje del portal de
      // ESCRITORIO reataca la tarjeta «Próxima consulta» con EL MISMO VM
      // del shell. La primera visita (la leg «A OTRA sección» de arriba)
      // consultó UNA vez (`obtenerReservasPaciente`); esta VUELTA es un
      // REMONTAJE: 0 nuevas llamadas y el estado de la tarjeta (vacío del
      // repo falso) queda tal cual servido.
      final inicioLink = find.widgetWithText(TextButton, 'Inicio');
      await tester.ensureVisible(inicioLink);
      await tester.tap(inicioLink);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      expect(
        find.text('No hay próximas consultas disponibles.'),
        findsOneWidget,
      );
      expect(
        reservas.llamadasPortal,
        1,
        reason: 'volver al portal NO reconsulta la tarjeta (0 en el remontaje)',
      );

      // Y «Reservas» una vez más: su contador tampoco se mueve (el VM de
      // la pestaña y el de la tarjeta comparten SOLO el repo, nunca datos).
      final reservasDeNuevo = find.widgetWithText(TextButton, 'Reservas');
      await tester.ensureVisible(reservasDeNuevo);
      await tester.tap(reservasDeNuevo);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservasVigentes.path,
      );
      expect(reservas.llamadasHistorial, 1,
          reason: 'la pestaña sigue sin reconsultar en los remontajes');
      expect(tester.takeException(), isNull);
    },
  );
}
