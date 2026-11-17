// Widget tests de la PESTAÑA «Reservas» (ETA 2, plan móvil 10): página
// completa en columna (sin contenedor de 414px — es tab, no modal), VM
// AUTÓNOMO (decisión 4 de §5: UNA consulta `obtenerReservasPaciente` al
// montar, SIN semillas del portal — cero `historialReservasPaciente`
// inicial), estados `cargando → listo / error (banner + reintentar)`,
// recarga `didPopNext` al recobrar visibilidad (la reserva confirmada del
// wizard aparece en Próximas) y el wiring de routing: tab resaltada en la
// barra + web redirige a `pacienteReservasVigentes`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogo_reserva.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/navegacion_movil.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservas/panel_reservas.dart';
import 'package:medisync/ui/paciente/movil/reservas/reservas_movil_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Contexto de nombres del turno 1 (resolución de la presentación, regla 1
/// AGENTS.md — jamás hardcodear: los nombres vienen del turno del repo).
const _turnoTerapia = TurnoReservable(
  id: 1,
  medicoId: 1,
  especialidadId: 1,
  consultorioId: 3,
  diaSemana: DiaSemana.MIERCOLES,
  horaInicio: '09:00:00',
  horaFin: '12:00:00',
  estado: EstadoTurno.HABILITADO,
  capacidadMaxima: 12,
  nombreMedico: 'Dr. Orlando Fernández',
  nombreEspecialidad: 'Terapia',
  nombreConsultorio: 'Consultorio 3',
);

const _catalogoTerapia = CatalogoReserva(
  especialidades: [
    ReferenciaEspecialidad(id: 1, nombre: 'Terapia', requierePase: false),
  ],
  consultorios: [],
);

/// Repo falso con CONTADOR para el modo autónomo: la vista debe montar con
/// UNA consulta `obtenerReservasPaciente` (+ contexto catálogo/turnos del
/// MISMO repo) y SIN `historialReservasPaciente` (los filtros RF-10 son el
/// ÚNICO otro camino HTTP y este test no los toca).
class _RepoFalso implements ReservaRepo {
  _RepoFalso({
    this.resultadoObtener = const <Reserva>[],
    this.pendienteObtener,
  });

  List<Reserva> resultadoObtener;

  /// Si no es null, el montaje lanza tal cual (banner + reintentar).
  ApiError? rechazoObtener;

  /// Si no es null, el montaje queda en vuelo hasta completarlo (frame del
  /// `cargandoInicial`).
  Completer<List<Reserva>>? pendienteObtener;

  int llamadasObtener = 0;
  int llamadasCatalogo = 0;
  int llamadasTurnos = 0;
  int llamadasHistorial = 0;

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) {
    llamadasObtener++;
    final rechazoFijado = rechazoObtener;
    if (rechazoFijado != null) throw rechazoFijado;
    final futuro = pendienteObtener;
    if (futuro != null) return futuro.future;
    return Future.value(resultadoObtener);
  }

  @override
  Future<CatalogoReserva> cargarCatalogo() {
    llamadasCatalogo++;
    return Future.value(_catalogoTerapia);
  }

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() {
    llamadasTurnos++;
    return Future.value(const [_turnoTerapia]);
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
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) => Future.value();

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) =>
      throw UnimplementedError('la pestaña no toca la agenda');

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) => throw UnimplementedError('la pestaña no toca la agenda');

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) =>
      throw UnimplementedError('la pestaña no confirma reservas');

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      throw UnimplementedError('la pestaña no pide datos del paciente');
}

/// `Reserva` futura RESERVADA (próxima real contra el reloj del test).
Reserva futura(int id) => Reserva(
      id: id,
      turnoId: 1,
      fecha: DateTime.now().add(const Duration(days: 30)),
      numeroEnTurno: 1,
      estado: EstadoReserva.RESERVADO,
      medicoId: 1,
      especialidadId: 1,
      pacienteId: 1,
    );

/// `Reserva` EMITIDA de 2020 (pasada real, independiente del reloj).
Reserva pasada(int id, DateTime fecha) => Reserva(
      id: id,
      turnoId: 1,
      fecha: fecha,
      numeroEnTurno: 1,
      estado: EstadoReserva.EMITIDO,
      medicoId: 1,
      especialidadId: 1,
      pacienteId: 1,
    );

/// Líneas de lugar de las tarjetas, EN ORDEN de aparición.
List<String> ordenEnArbol(WidgetTester tester) => tester
    .widgetList<Text>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text && (widget.data ?? '').startsWith('Consultorio '),
      ),
    )
    .map((text) => text.data!)
    .toList();

/// App mínima de la pestaña (sin shell: la cabecera «Mis reservas» vive en
/// el shell, cubierta por los tests de routing).
Future<void> montarVista(
  WidgetTester tester, {
  required ReservaRepo repo,
  String? pacienteId,
}) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ReservasMovilView(repositorio: repo, pacienteId: pacienteId),
        ),
      ),
    );

void main() {
  testWidgets(
    'Pestaña a página completa: arranque autónomo cargando→listo (UNA '
    'consulta al repo, SIN semillas del portal ni historial inicial)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pendiente = Completer<List<Reserva>>();
      final repo = _RepoFalso(
        pendienteObtener: pendiente,
        resultadoObtener: [
          futura(74921),
          pasada(74170, DateTime(2020, 5, 10, 9)),
        ],
      );

      await montarVista(tester, repo: repo, pacienteId: 'pac-01');
      // Primer frame: cargando del montaje autónomo (spinner), SIN panel.
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(PanelReservas), findsNothing);

      // El montaje resuelve: el cuerpo monta el PANEL (página completa —
      // sin contenedor de ancho 414px, que es de la hoja modal).
      pendiente.complete([futura(74921), pasada(74170, DateTime(2020, 5, 10, 9))]);
      await tester.pumpAndSettle();
      expect(find.byType(PanelReservas), findsOneWidget);
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      // La vista NO trae cabecera propia: el título «Mis reservas» lo
      // repite el shell (`seleccionarShellPaciente`, patrón Historia).
      expect(find.text('Mis reservas'), findsNothing);

      // Próximas ASC con badge del estado y nombres por contexto.
      expect(
        ordenEnArbol(tester),
        ['Consultorio 3 · Orden MS-74921 · Número 1'],
      );
      expect(find.text('CONSULTA AGENDADA'), findsOneWidget);

      // ARRANQUE AUTÓNOMO: UNA consulta `obtenerReservasPaciente` + el
      // contexto del MISMO repo; el historial de FILTROS (RF-10) jamás
      // corrió al abrir (los datos NO son semillas de otro VM).
      expect(repo.llamadasObtener, 1);
      expect(repo.llamadasCatalogo, 1);
      expect(repo.llamadasTurnos, 1);
      expect(repo.llamadasHistorial, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pestaña a página completa: la solapa Pasadas muestra la segmentación '
    'F4 del propio montaje (resto, desc) sin nueva consulta',
    (tester) async {
      final repo = _RepoFalso(
        resultadoObtener: [
          futura(74921),
          pasada(74170, DateTime(2020, 5, 10, 9)),
          pasada(73152, DateTime(2021, 3, 2, 9)),
        ],
      );
      await montarVista(tester, repo: repo);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      // Desc: la más reciente primero (segmentación del montaje, sin
      // re-consulta — la solapa confía en el VM).
      expect(
        ordenEnArbol(tester),
        [
          'Consultorio 3 · Orden MS-73152 · Número 1',
          'Consultorio 3 · Orden MS-74170 · Número 1',
        ],
      );
      expect(repo.llamadasHistorial, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cargando→error: banner con mensajeDeBackend (RNF-09) + Reintentar '
    're-ejecuta el montaje autónomo',
    (tester) async {
      final repo = _RepoFalso()..rechazoObtener = const ErrorServidor();
      await montarVista(tester, repo: repo);
      await tester.pumpAndSettle();

      expect(find.byType(PanelReservas), findsNothing);
      expect(
        find.text('Ocurrió un problema del servidor.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      expect(repo.llamadasObtener, 1);

      // Reintentar (botón del banner): el montaje vuelve a correr y el
      // panel aparece con las listas.
      repo
        ..rechazoObtener = null
        ..resultadoObtener = [futura(74921)];
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.byType(PanelReservas), findsOneWidget);
      expect(find.text('Ocurrió un problema del servidor.'), findsNothing);
      expect(repo.llamadasObtener, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'didPopNext (RouteAware con observadorRutasApp): al volver de un '
    'destino apilado el montaje RECARGA — la reserva nueva entra en '
    'Próximas',
    (tester) async {
      final repo = _RepoFalso(resultadoObtener: [futura(74921)]);
      final router = GoRouter(
        initialLocation: '/pestana-reservas',
        // El MISMO observador global que el app real (`crearAppRouter`):
        // la vista es RouteAware y recarga su VM en `didPopNext`.
        observers: [observadorRutasApp],
        routes: [
          GoRoute(
            path: '/pestana-reservas',
            name: 'pestana',
            builder: (_, _) => Scaffold(
              body: ReservasMovilView(repositorio: repo),
            ),
          ),
          GoRoute(
            path: '/otra',
            name: 'otra',
            builder: (_, _) => const Scaffold(body: Text('OTRA PANTALLA')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PanelReservas), findsOneWidget);
      expect(repo.llamadasObtener, 1);

      // Apilar una pantalla (como el wizard de la ETA 3) y popear de
      // vuelta: la pestaña recobra visibilidad ⇒ didPopNext ⇒ montar().
      router.pushNamed('otra');
      await tester.pumpAndSettle();
      expect(find.text('OTRA PANTALLA'), findsOneWidget);
      repo.resultadoObtener = [futura(74921), futura(74999)];
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('OTRA PANTALLA'), findsNothing);
      // Segunda lectura del repo (recarga) y la reserva nueva visible.
      expect(repo.llamadasObtener, 2);
      expect(
        find.text('Consultorio 3 · Orden MS-74999 · Número 1'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Runtime móvil: la tab «Reservas» queda activa y el shell repite la '
    'cabecera «Mis reservas»',
    (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteReservas.path,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReservasMovilView), findsOneWidget);
      expect(find.text('Mis reservas'), findsOneWidget);
      // Tab activa (estilo primario del token de la barra).
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data == 'Reservas' &&
              widget.style == AppTheme.textoTabMovilActiva,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Web: /paciente/reservas redirige a reservas-vigentes (la pestaña '
    'nueva es SOLO móvil)',
    (tester) async {
      // Helper puro de la casa (mismo patrón que guardPortalPaciente).
      expect(
        redirectReservasPaciente(clienteMovil: false),
        RutaApp.pacienteReservasVigentes.path,
      );
      expect(redirectReservasPaciente(clienteMovil: true), isNull);

      // Router de prueba con el CAMINO web fijo (`esClienteMovil` es const
      // móvil en el host): mismo redirect que la ruta real.
      final router = GoRouter(
        initialLocation: RutaApp.pacienteReservas.path,
        routes: [
          GoRoute(
            path: RutaApp.pacienteReservas.path,
            name: RutaApp.pacienteReservas.name,
            redirect: (_, _) => redirectReservasPaciente(clienteMovil: false),
            builder: (_, _) =>
                const Text('pestaña móvil (inalcanzable en web)'),
          ),
          GoRoute(
            path: RutaApp.pacienteReservasVigentes.path,
            name: RutaApp.pacienteReservasVigentes.name,
            builder: (_, _) => const Text('Reservas (web)'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          RutaApp.pacienteReservasVigentes.path);
      expect(find.text('Reservas (web)'), findsOneWidget);
      expect(find.text('pestaña móvil (inalcanzable en web)'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ETA 3: en la pestaña Reservas (runtime móvil) el shell monta el FAB '
    'extendido «Crear nueva reserva» con los tokens de AppTheme',
    (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteReservas.path,
        repositorioReservas: ReservaRepoMock(),
        repositorioConsultas: ConsultasRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // El FAB extendido existe, con la key congelada del plan y el label
      // LITERAL del pedido (§5 decisión 2).
      final fab = tester.widget<FloatingActionButton>(
        find.byKey(const Key('reservas-fab-crear')),
      );
      expect(find.text('Crear nueva reserva'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(fab.tooltip, 'Crear nueva reserva');

      // Estilo SOLO con tokens (regla 2 de AGENTS.md): fondo primario,
      // icono/label superficie, label con el estilo propio del FAB.
      expect(fab.backgroundColor, AppTheme.primario);
      expect(fab.foregroundColor, AppTheme.superficie);
      expect(fab.elevation, AppTheme.elevacionAccionFlotante);
      final label = tester.widget<Text>(find.text('Crear nueva reserva'));
      expect(label.style, AppTheme.textoAccionFlotante);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ETA 3: el FAB NO aparece en el resto de las pestañas — Inicio, '
    'Historia y Perfil van sin acción flotante',
    (tester) async {
      final pestanas = [
        RutaApp.paciente,
        RutaApp.pacienteHistoriaClinica,
        RutaApp.pacientePerfil,
      ];
      for (final ruta in pestanas) {
        final router = crearAppRouter(
          ubicacionInicial: ruta.path,
          repositorioReservas: ReservaRepoMock(),
          repositorioConsultas: ConsultasRepoMock(),
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('reservas-fab-crear')),
          findsNothing,
          reason: 'en ${ruta.path} no hay FAB (solo vive en la pestaña '
              'Reservas)',
        );
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'ETA 3: en WEB no hay FAB ni siquiera con el destino de la pestaña '
    'Reservas (la FAB es exclusiva del cliente móvil)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Builder(
            builder: (context) => seleccionarShellPaciente(
              context,
              movil: false,
              destinoActual: RutaApp.pacienteReservas,
              child: const Text('Shell web del paciente'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shell web del paciente'), findsOneWidget);
      expect(find.byKey(const Key('reservas-fab-crear')), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ETA 3 (fix FAB sobre apiladas): con el router real de móvil, el tap '
    'del FAB apila el wizard y el FAB DESAPARECE de la pantalla visible; '
    'el back devuelve a la pestaña y el FAB reaparece',
    (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteReservas.path,
        repositorioReservas: ReservaRepoMock(),
        repositorioConsultas: ConsultasRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // Precondición (congelada por los tests de ETA 3 de arriba): en la
      // pestaña Reservas el FAB está.
      expect(find.byKey(const Key('reservas-fab-crear')), findsOneWidget);

      // Tap del FAB: apila el wizard con `apilar: true` — la ruta REAL
      // encima del stack deja de ser la pestaña (el shell la sigue
      // MAPEANDO a «Reservas» para la pestaña activa y la cabecera, pero
      // el FAB depende de la ruta sin mapear).
      await tester.tap(find.byKey(const Key('reservas-fab-crear')));
      await tester.pumpAndSettle();

      // El wizard está REALMENTE encima (visible en el stage)…
      expect(find.byType(ReservarOrdenMovilView), findsOneWidget);
      // …y el FAB ya no existe NI offstage: el shell es UNO solo para toda
      // la pila (cabecera «Mis reservas» persiste encima del wizard por el
      // mapeo — intencional) y su slot de acción flotante queda vacío
      // cuando la pantalla visible no es la pestaña.
      expect(
        find.byKey(const Key('reservas-fab-crear'), skipOffstage: false),
        findsNothing,
      );
      expect(find.byType(FloatingActionButton), findsNothing);

      // Back (botón atrás del sistema): regresa a la pestaña con su
      // estado y el FAB vuelve a estar.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ReservasMovilView), findsOneWidget);
      expect(find.byKey(const Key('reservas-fab-crear')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ETA 3 (fix FAB sobre apiladas): en la ruta de confirmación '
    '(pacienteReservaConfirmada) el FAB tampoco está — es otra pantalla '
    'apilada sobre la pestaña; el back a la pestaña lo restaura',
    (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteReservas.path,
        repositorioReservas: ReservaRepoMock(),
        repositorioConsultas: ConsultasRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reservas-fab-crear')), findsOneWidget);

      // La confirmación navega CON datos (state.extra, paquete del
      // wizard): mismo guard de la ruta real (`DatosConfirmacionReserva`
      // sin datos redirige al wizard).
      router.pushNamed(
        RutaApp.pacienteReservaConfirmada.name,
        extra: DatosConfirmacionReserva(
          reserva: futura(74921),
          horaInicioTurno: '09:00',
        ),
      );
      await tester.pumpAndSettle();

      // La confirmación está encima y el FAB no existe ni offstage (la
      // ruta real apilada no es la pestaña, aunque el shell la MAPEE a
      // «Reservas» para la cabecera/pestaña activa).
      expect(find.byType(ConfirmacionReservaMovilView), findsOneWidget);
      expect(
        find.byKey(const Key('reservas-fab-crear'), skipOffstage: false),
        findsNothing,
      );
      expect(find.byType(FloatingActionButton), findsNothing);

      // Back: de vuelta a la pestaña, el FAB reaparece.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ReservasMovilView), findsOneWidget);
      expect(find.byKey(const Key('reservas-fab-crear')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
