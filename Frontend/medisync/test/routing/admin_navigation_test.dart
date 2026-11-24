import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/administrador/componentes_admin/seccion_admin_view.dart';
import 'package:medisync/ui/administrador/inicio/inicio_admin_view.dart';
import 'package:medisync/ui/administrador/navegacion/admin_shell.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

import '../support/acciones_cuenta.dart';

const _modulos = [
  (titulo: 'Alta de Consultorios', ruta: RutaApp.adminAltaConsultorios),
  (
    titulo: 'Alta de Especialidades Médicas',
    ruta: RutaApp.adminAltaEspecialidades,
  ),
  (titulo: 'Alta de Pacientes', ruta: RutaApp.adminAltaPacientes),
  (titulo: 'Alta de Usuarios', ruta: RutaApp.adminAltaUsuarios),
  (
    titulo: 'Listado de Especialidades Médicas',
    ruta: RutaApp.adminListadoEspecialidades,
  ),
  (titulo: 'Listado de Usuarios', ruta: RutaApp.adminListadoUsuarios),
  (titulo: 'Listado de Consultorios', ruta: RutaApp.adminListadoConsultorios),
  (titulo: 'Estadísticas', ruta: RutaApp.adminEstadisticas),
  (titulo: 'Registro de Auditoría', ruta: RutaApp.adminAuditoria),
  (titulo: 'Ver novedades', ruta: RutaApp.adminNovedades),
];

Future<GoRouter> _abrirAdmin(WidgetTester tester, String path) async {
  final router = crearAppRouter(ubicacionInicial: path);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _seleccionarMenu(WidgetTester tester, String texto) async {
  final seccion = SeccionAdmin.values.firstWhere((item) => item.texto == texto);
  final opcion = find.byKey(ValueKey('admin-nav-${seccion.name}'));
  final menu = find.byTooltip('Abrir navegación');
  if (menu.evaluate().isNotEmpty && opcion.evaluate().isEmpty) {
    await tester.tap(menu);
    await tester.pumpAndSettle();
  }
  if (texto.startsWith('Alta de ')) {
    final altas = find.byKey(const ValueKey('admin-nav-altas'));
    if (altas.evaluate().isNotEmpty) {
      await tester.tap(altas);
      await tester.pumpAndSettle();
    }
  }
  await tester.tap(opcion);
  await tester.pumpAndSettle();
}

void main() {
  for (final ancho in [320.0, 1280.0]) {
    for (final modulo in _modulos) {
      testWidgets('URL directa ${modulo.ruta.path} en $ancho', (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await _abrirAdmin(tester, modulo.ruta.path);

        final contenido = find.byType(SeccionAdminView);
        expect(
          find.descendant(of: contenido, matching: find.text(modulo.titulo)),
          findsOneWidget,
        );
        expect(find.text('Pantalla en construcción'), findsNothing);
        expect(find.byType(Scaffold), findsOneWidget);
        final barra = tester.widget<NavbarAdmin>(find.byType(NavbarAdmin));
        expect(barra.seccionActual.ruta, modulo.ruta);
        // sin sesión (test) se muestra el rol; con sesión, el nombre real
        expect(
          find.descendant(
            of: find.byType(NavbarAdmin),
            matching: find.text('Administrador'),
          ),
          findsOneWidget,
        );
        final route = ModalRoute.of(tester.element(contenido))!;
        expect(route.transitionDuration, Duration.zero);
        expect(route.reverseTransitionDuration, Duration.zero);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Las tarjetas y el menú navegan en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = await _abrirAdmin(tester, RutaApp.administrador.path);
      final shell = tester.element(find.byType(AdminShell));
      final barra = tester.element(find.byType(NavbarAdmin));

      for (final modulo in _modulos) {
        final tarjeta = find.descendant(
          of: find.byType(InicioAdminView),
          matching: find.widgetWithText(Card, modulo.titulo),
        );
        await tester.ensureVisible(tarjeta);
        await tester.tap(tarjeta);
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          modulo.ruta.path,
        );
        expect(find.byType(InicioAdminView), findsNothing);
        expect(
          identical(shell, tester.element(find.byType(AdminShell))),
          isTrue,
        );
        expect(
          identical(barra, tester.element(find.byType(NavbarAdmin))),
          isTrue,
        );
        await _seleccionarMenu(tester, 'Inicio');
        expect(
          router.routeInformationProvider.value.uri.path,
          '/administrador',
        );
        await _seleccionarMenu(tester, modulo.titulo);
        expect(
          router.routeInformationProvider.value.uri.path,
          modulo.ruta.path,
        );
        await _seleccionarMenu(tester, 'Inicio');
      }
      await _seleccionarMenu(tester, 'Listado de Usuarios');
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.adminListadoUsuarios.path,
      );
      await tocarCerrarSesion(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Atrás y Adelante actualizan vista y menú y limpian el scroll', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = await _abrirAdmin(tester, RutaApp.administrador.path);
    final scroll = find.descendant(
      of: find.byType(InicioAdminView),
      matching: find.byType(Scrollable),
    );
    final estadoInicial = tester.state<ScrollableState>(scroll);
    await tester.drag(scroll, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(estadoInicial.position.pixels, greaterThan(0));
    await _seleccionarMenu(tester, 'Alta de Pacientes');
    expect(estadoInicial.mounted, isFalse);
    await _seleccionarMenu(tester, 'Listado de Usuarios');

    // Eventos de URL que entrega el navegador al recorrer su historial.
    for (final ruta in [
      RutaApp.adminAltaPacientes,
      RutaApp.administrador,
      RutaApp.adminAltaPacientes,
      RutaApp.adminListadoUsuarios,
    ]) {
      await router.routeInformationProvider.didPushRouteInformation(
        RouteInformation(uri: Uri.parse(ruta.path)),
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, ruta.path);
      expect(
        tester.widget<NavbarAdmin>(find.byType(NavbarAdmin)).seccionActual.ruta,
        ruta,
      );
      if (ruta == RutaApp.administrador) {
        final estadoNuevo = tester.state<ScrollableState>(scroll);
        expect(identical(estadoInicial, estadoNuevo), isFalse);
        expect(estadoNuevo.position.pixels, 0);
      } else {
        expect(find.byType(InicioAdminView), findsNothing);
        expect(find.text('Pantalla en construcción'), findsNothing);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('La sección activa acepta barra final y parámetros de URL', (
    tester,
  ) async {
    await _abrirAdmin(tester, '/administrador/alta-usuarios/?origen=directo');
    expect(find.text('Pantalla en construcción'), findsNothing);
    expect(
      tester.widget<NavbarAdmin>(find.byType(NavbarAdmin)).seccionActual,
      SeccionAdmin.altaUsuarios,
    );
    expect(tester.takeException(), isNull);
  });
}
