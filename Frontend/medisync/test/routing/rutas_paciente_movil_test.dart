import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/repositories/perfil_repo.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/componentes/pagina_contenido.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/compartidas/perfil/perfil_view.dart';
import 'package:medisync/domain/models/datos_perfil.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';
import 'package:medisync/ui/paciente/inicio/inicio_paciente_view.dart';
import 'package:medisync/ui/paciente/movil/componentes/barra_navegacion_inferior.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view.dart';
import 'package:medisync/ui/paciente/movil/inicio/inicio_paciente_movil_view_model.dart';
import 'package:medisync/ui/paciente/movil/novedades/novedades_movil_view.dart';
import 'package:medisync/ui/paciente/movil/plataforma_cliente.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservas/reservas_movil_view.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';
import 'package:medisync/ui/paciente/pases/mis_pases_view.dart';

/// Fake del `PerfilRepo` para el PerfilView fusionado (fase HTTP): el VM
/// llama a `obtener()` al montar, así el marcador de perfil renderiza datos
/// sin tocar la red.
class _PerfilRepoFake implements PerfilRepo {
  @override
  Future<DatosPerfil> obtener() async => const DatosPerfil(
    nombre: 'Ana',
    apellido: 'Prueba',
    email: 'ana@dominio.com',
  );

  @override
  Future<DatosPerfil> editar({
    required String usuarioId,
    required String telefono,
    required String domicilio,
    Genero? genero,
  }) => throw UnimplementedError();

  @override
  Future<DatosPerfil> editarNotificacionesEmail({
    required String usuarioId,
    required bool habilitadas,
  }) => throw UnimplementedError();
}

/// Test del selector de shell en la ruta del paciente (plan móvil 0 §5.2/M3).
///
/// `esClienteMovil` es una `const` (en el host de pruebas `kIsWeb == false`
/// → móvil), así la decisión se extrae a helpers con parámetro bool para
/// poder probar el lado web también: `seleccionarShellPaciente` y
/// `vistaInicioPaciente`. En producción se les pasa la constante.
/// Escritorio con la navegación del paciente completa en la barra. La fuente
/// de los tests dibuja cada letra tan ancha como su tamaño, así que los
/// textos ocupan bastante más que en la app: a 1280 px la barra (con la
/// campana de notificaciones) ya pasa al menú hamburguesa, y con «Mis pases»
/// (5 secciones) tampoco entra a 1440 px.
const _tamanoEscritorio = Size(1680, 800);

/// Un pase vigente fijo para «Mis pases».
class _PasesFalsos implements PasesPacienteRepo {
  const _PasesFalsos();

  @override
  Future<List<PasePaciente>> listarMisPases() async => [
    PasePaciente(
      id: 1,
      especialidadId: 3,
      especialidad: 'Cardiología',
      fechaVencimiento: DateTime(2099, 12, 31),
      estado: PasePaciente.habilitado,
      vigente: true,
    ),
  ];
}

void main() {
  Widget appPrueba(Widget Function(BuildContext context) armar) => MaterialApp(
    theme: AppTheme.claro,
    home: Builder(builder: (context) => armar(context)),
  );

  testWidgets('seleccionarShellPaciente (movil: true) monta el shell móvil', (
    tester,
  ) async {
    await tester.pumpWidget(
      appPrueba(
        (context) => seleccionarShellPaciente(
          context,
          movil: true,
          seccionActual: SeccionPaciente.inicio,
          destinoActual: RutaApp.paciente,
          child: const Text('Contenido de la ruta'),
        ),
      ),
    );

    expect(find.byType(ShellPacienteMovil), findsOneWidget);
    expect(find.byType(BarraNavegacionInferior), findsOneWidget);
    // Encabezado del portal (M5.4): eyebrow + saludo del paciente demo.
    expect(find.text('PORTAL DEL PACIENTE'), findsOneWidget);
    expect(find.text('Hola, Romina'), findsOneWidget);
    expect(find.text('Contenido de la ruta'), findsOneWidget);
    expect(find.byType(NavbarPaciente), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seleccionarShellPaciente (movil: false) conserva el shell web', (
    tester,
  ) async {
    await tester.pumpWidget(
      appPrueba(
        (context) => seleccionarShellPaciente(
          context,
          movil: false,
          seccionActual: SeccionPaciente.inicio,
          destinoActual: RutaApp.paciente,
          child: const Text('Contenido de la ruta'),
        ),
      ),
    );

    // El Scaffold de SIEMPRE con la barra de escritorio, sin cambios.
    expect(find.byType(NavbarPaciente), findsOneWidget);
    expect(find.text('Contenido de la ruta'), findsOneWidget);
    expect(find.byType(ShellPacienteMovil), findsNothing);
    expect(find.text('PORTAL DEL PACIENTE'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vistaInicioPaciente elige la vista por plataforma', (
    tester,
  ) async {
    final modelo = NovedadesViewModel();
    addTearDown(modelo.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: vistaInicioPaciente(movil: true, novedades: modelo),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InicioPacienteMovilView), findsOneWidget);
    expect(find.byType(InicioPacienteView), findsNothing);

    // RF-10/M5: la vista de escritorio hidrata la tarjeta «Próxima
    // consulta» con el MISMO VM del portal (D8), que llega COMPARTIDO del
    // shell (D10-portal). Acá se lo inyecta armado con el mock demo
    // explícito (el fallback del VM es la fábrica `crearReservaRepo`,
    // HTTP en tests — el demo nunca es implícito).
    final modeloPortal = InicioPacienteMovilViewModel(
      repositorio: ReservaRepoMock(),
      novedades: modelo,
    );
    addTearDown(modeloPortal.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: vistaInicioPaciente(
            movil: false,
            novedades: modelo,
            modeloPortal: modeloPortal,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InicioPacienteView), findsOneWidget);
    expect(find.byType(InicioPacienteMovilView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'En runtime (const móvil) /paciente monta el shell móvil con el portal',
    (tester) async {
      expect(esClienteMovil, isTrue); // host de pruebas: kIsWeb == false
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      // Fase de conexión (plan §2.1): el default del shell es la fábrica
      // `crearReservaRepo` (HTTP) — el recorrido demo del test inyecta el
      // mock explícito por constructor (regla del doc: los tests SIEMPRE
      // inyectan sus fakes).
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        novedades: modelo,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/paciente');
      expect(find.byType(ShellPacienteMovil), findsOneWidget);
      expect(find.byType(NavbarPaciente), findsNothing);
      expect(find.text('PORTAL DEL PACIENTE'), findsOneWidget);
      expect(find.text('Hola, Romina'), findsOneWidget);
      // Secciones del portal (los datos vienen de los seeds demo).
      expect(find.text('¿Qué necesitas hacer?'), findsOneWidget);
      expect(find.text('Mis reservas'), findsOneWidget);
      expect(find.text('Historia clínica'), findsOneWidget);
      // «Mi perfil» y «Cerrar sesión» ya no están en el portal (viven en el
      // menú del avatar de la cabecera); «Perfil» ya no es pestaña.
      expect(find.text('Mi perfil'), findsNothing);
      expect(find.text('Cerrar sesión'), findsNothing);
      expect(find.text('Perfil'), findsNothing);
      // Resumen con los 4 indicadores de la web.
      expect(find.text('Tu resumen'), findsOneWidget);
      expect(find.byKey(const Key('indicador-cant-pases')), findsOneWidget);
      expect(
        find.byKey(const Key('indicador-consultas-realizadas')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('CONSULTA AGENDADA'));
      expect(
        find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsOneWidget,
      );
      // Las novedades no van en el inicio (tienen su pestaña y acceso).
      expect(find.text('Novedades de la institución'), findsNothing);
      expect(find.text('Nuevo horario de atención en recepción'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('«Mis pases» del portal abre la lista con su cabecera', (
    tester,
  ) async {
    final modelo = NovedadesViewModel();
    addTearDown(modelo.dispose);
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.paciente.path,
      novedades: modelo,
      repositorioReservas: ReservaRepoMock(),
      repositorioPases: const _PasesFalsos(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Mis pases'));
    await tester.tap(find.text('Mis pases'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacientePases.name,
    );
    expect(find.byType(MisPasesView), findsOneWidget);
    // Cabecera del shell móvil con el título de la pantalla.
    expect(find.text('Mis pases'), findsOneWidget);
    expect(find.text('Cardiología'), findsOneWidget);
    expect(find.text('Vence el 31/12/2099'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La tab Novedades navega y marca su destino', (tester) async {
    final modelo = NovedadesViewModel();
    addTearDown(modelo.dispose);
    // Misma inyección del mock demo que el portal de arriba (default HTTP
    // desde el swap de la fase de conexión).
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.paciente.path,
      novedades: modelo,
      repositorioReservas: ReservaRepoMock(),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    // La pestaña "Novedades" del tab bar (el portal también tiene un acceso
    // con ese texto; se apunta a la pestaña por su estilo inactivo).
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.data == 'Novedades' &&
            widget.style == AppTheme.textoTabMovilInactiva,
      ),
    );
    await tester.pumpAndSettle();
    // La pestaña monta la cartelera real del paciente (RF-06).
    expect(find.byType(NovedadesMovilView), findsOneWidget);
    expect(find.byType(PaginaProvisional), findsNothing);
    // La pestaña marcada quedó en Novedades (texto primario + negrita) y
    // la de Inicio volvió a inactiva.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.style == AppTheme.textoTabMovilActiva &&
            widget.data == 'Novedades',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.style == AppTheme.textoTabMovilInactiva &&
            widget.data == 'Inicio',
      ),
      findsOneWidget,
    );

    // Vuelta al inicio por el tab bar.
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/paciente');
    expect(tester.takeException(), isNull);
  });

  // ---- Pestaña «Reservas» (plan móvil 10, ETA 2) ----

  testWidgets(
    'Deep-link /paciente/reservas en runtime (móvil) monta ReservasMovilView '
    'con la cabecera del shell y la tab «Reservas» activa',
    (tester) async {
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteReservas.path,
        novedades: modelo,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservas.path,
      );
      expect(find.byType(ReservasMovilView), findsOneWidget);
      // Cabecera del shell (mismo patrón que Historia): título «Mis
      // reservas» + subtítulo; la vista NO repite encabezado.
      expect(find.text('Mis reservas'), findsOneWidget);
      expect(
        find.text('Gestiona tus consultas agendadas y realizadas.'),
        findsOneWidget,
      );
      // El cuerpo es el panel (solapas de siempre, key del mockup).
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      // La tab «Reservas» quedó activa (y Inicio inactiva).
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data == 'Reservas' &&
              widget.style == AppTheme.textoTabMovilActiva,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data == 'Inicio' &&
              widget.style == AppTheme.textoTabMovilInactiva,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Deep-link /paciente/reservar-orden (runtime móvil): el wizard YA NO es '
    'pestaña pero SU RUTA sigue montando ReservarOrdenMovilView — resalta '
    '«Reservas» (mapeo destinoTab de la ETA 2)',
    (tester) async {
      final modelo = NovedadesViewModel();
      addTearDown(modelo.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.pacienteReservarOrden.path,
        novedades: modelo,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservarOrden.path,
      );
      // El wizard sigue vivo en su ruta (el deep-link de la confirmación y
      // los resets dependen de ella).
      expect(find.byType(ReservarOrdenMovilView), findsOneWidget);
      expect(find.text('Seleccionar especialidad'), findsOneWidget);
      expect(find.byType(ReservasMovilView), findsNothing);
      // La tab activa es «Reservas» (el wizard ya no es pestaña).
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

  // ---- Espejo de navegación WEB de escritorio del paciente ----
  //
  // Los loops generales de app_router/role_navigation ya no incluyen al
  // paciente (en host corre el shell móvil); el reemplazo solo probaba la
  // presencia del NavbarPaciente con `movil: false`. Acá se restaura la
  // cobertura: un GoRouter de prueba que monta el shell de escritorio vía
  // `seleccionarShellPaciente(movil: false, ...)` y verifica que tocar una
  // sección del navbar navega a su RutaApp, que "Ver mi perfil" llega a
  // perfil y que el deep-link `/paciente` monta el shell desktop.

  /// Router de prueba con el shell de escritorio del paciente: replica el
  /// contorno de `crearRutasPaciente` con `movil: false` fijo.
  GoRouter routerPacienteEscritorio() => GoRouter(
    initialLocation: RutaApp.paciente.path,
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
              builder: (context, state) => switch (seccion) {
                // En escritorio el portal no es el móvil (la vista real
                // tiene su propia cobertura; acá basta un marcador claro).
                SeccionPaciente.inicio => const Text(
                  'Portal de escritorio (prueba)',
                ),
                SeccionPaciente.perfil => PerfilView(
                  repositorioPerfil: _PerfilRepoFake(),
                ),
                // Igual que el router real: áreas sin pantalla quedan
                // provisionales (planes 1–3 las completan).
                _ => PaginaProvisional(titulo: seccion.texto),
              },
            ),
        ],
      ),
    ],
  );

  testWidgets(
    'Navegación completa del paciente con NavbarPaciente (escritorio)',
    (tester) async {
      await tester.binding.setSurfaceSize(_tamanoEscritorio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = routerPacienteEscritorio();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // Deep-link por URL /paciente: shell desktop montado (NavbarPaciente
      // con menú extendido a 1280px, sin el shell móvil).
      expect(router.routeInformationProvider.value.uri.path, '/paciente');
      expect(find.byType(NavbarPaciente), findsOneWidget);
      expect(find.byType(ShellPacienteMovil), findsNothing);
      expect(find.byType(BarraNavegacionInferior), findsNothing);
      expect(find.byType(InicioPacienteMovilView), findsNothing);
      expect(find.text('Portal de escritorio (prueba)'), findsOneWidget);

      // Tocar cada sección del navbar navega a su RutaApp.
      for (final seccion in SeccionPaciente.values.where(
        (item) => item.cuenta == null,
      )) {
        if (seccion != SeccionPaciente.inicio) {
          final menu = find.byTooltip('Abrir navegación');
          if (menu.evaluate().isNotEmpty) {
            await tester.tap(menu);
            await tester.pumpAndSettle();
            await tester.tap(
              find.widgetWithText(CheckedPopupMenuItem<int>, seccion.texto),
            );
          } else {
            final opcion = find.widgetWithText(TextButton, seccion.texto);
            await tester.ensureVisible(opcion);
            await tester.tap(opcion);
          }
          await tester.pumpAndSettle();
        }
        expect(
          router.routeInformationProvider.value.uri.path,
          seccion.ruta.path,
        );
        expect(find.text('Página no encontrada'), findsNothing);
        expect(tester.takeException(), isNull);
        if (seccion != SeccionPaciente.inicio) {
          expect(find.byType(PaginaProvisional), findsOneWidget);
          router.goNamed(RutaApp.paciente.name);
          await tester.pumpAndSettle();
        }
      }

      // «Mi perfil» (menú de la cuenta de la barra del panel) llega a
      // pacientePerfil.
      await tester.tap(find.byKey(BarraPanel.claveCuenta));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BarraPanel.textoMiPerfil));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacientePerfil.path,
      );
      expect(find.byType(PerfilView), findsOneWidget);
      // El PerfilView fusionado (fase HTTP) con el repo fake muestra los
      // datos del perfil: hay acción de edición disponible.
      expect(find.text('Modificar información'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Deep-link /paciente con marcador del portal de escritorio montado',
    (tester) async {
      await tester.binding.setSurfaceSize(_tamanoEscritorio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = routerPacienteEscritorio();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/paciente');
      expect(find.byType(NavbarPaciente), findsOneWidget);
      // La sección Inicio quedó marcada como seleccionada en el navbar.
      expect(
        tester.widget<NavbarPaciente>(find.byType(NavbarPaciente)).seccionActual,
        SeccionPaciente.inicio,
      );
      expect(find.byType(ShellPacienteMovil), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
