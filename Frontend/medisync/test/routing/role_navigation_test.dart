import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/routing/rutas_roles.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/ui/compartidas/cuenta/marco_cuenta.dart';
import 'package:medisync/ui/compartidas/cuenta/preferencias_view.dart';
import 'package:medisync/ui/compartidas/cuenta/seccion_cuenta.dart';
import 'package:medisync/ui/compartidas/cuenta/seguridad_view.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view.dart';
import 'package:medisync/ui/compartidas/perfil/perfil_view.dart';
import 'package:medisync/ui/componentes/pagina_contenido.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';
import 'package:medisync/ui/paciente/movil/novedades/novedades_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservas/reservas_movil_view.dart';
import 'package:medisync/ui/paciente/movil/shell_paciente_movil.dart';

import '../support/acciones_cuenta.dart';

void main() {
  testWidgets('Historia clínica del paciente funciona en la vista web', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: vistaHistoriaClinicaPaciente(
            movil: false,
            repositorio: ConsultasRepoMock(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Historia clínica'), findsOneWidget);
    expect(find.text('Buscar consultas'), findsOneWidget);
    expect(find.text('Especialidad del médico'), findsOneWidget);
    // Historia clínica muestra SOLO consultas: el historial de reservas
    // vive en la pestaña «Reservas».
    expect(find.text('Historial de reservas'), findsNothing);
    expect(
      find.text('Esta funcionalidad está pendiente de implementación.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  final roles = [
    (
      inicio: RutaApp.funcionario,
      perfil: RutaApp.funcionarioPerfil,
      preferencias: RutaApp.funcionarioPreferencias,
      seguridad: RutaApp.funcionarioSeguridad,
      secciones: [
        for (final seccion in SeccionFuncionario.values.where(
          (item) => item.cuenta == null,
        ))
          (texto: seccion.texto, ruta: seccion.ruta),
      ],
    ),
    (
      inicio: RutaApp.medico,
      perfil: RutaApp.medicoPerfil,
      preferencias: RutaApp.medicoPreferencias,
      seguridad: RutaApp.medicoSeguridad,
      secciones: [
        for (final seccion in SeccionMedico.values.where(
          (item) => item.cuenta == null,
        ))
          (texto: seccion.texto, ruta: seccion.ruta),
      ],
    ),
  ];

  for (final ancho in [320.0, 1280.0]) {
    for (final rol in roles) {
      testWidgets('Navegación completa de ${rol.inicio.name} en $ancho', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = crearAppRouter(ubicacionInicial: rol.inicio.path);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();
        for (final seccion in rol.secciones) {
          if (find.byTooltip('Abrir navegación').evaluate().isNotEmpty) {
            await tester.tap(find.byTooltip('Abrir navegación'));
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
          expect(
            router.routeInformationProvider.value.uri.path,
            seccion.ruta.path,
          );
          expect(find.byType(Scaffold), findsOneWidget);
          expect(find.text('Página no encontrada'), findsNothing);
          expect(tester.takeException(), isNull);
        }
        await tocarVerPerfil(tester);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, rol.perfil.path);
        expect(find.byType(PerfilView), findsOneWidget);
        await verificarMenuCuenta(tester);
        expect(find.byType(TextField), findsNothing);
        await recorrerAreaCuenta(
          tester,
          router,
          preferencias: rol.preferencias,
          seguridad: rol.seguridad,
          perfil: rol.perfil,
        );
        await tocarCerrarSesion(tester);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
        expect(tester.takeException(), isNull);
      });
    }

    // Paciente (M3/M5): en host corre el shell MÓVIL; su navegación es por
    // la tab bar inferior (el shell de escritorio del paciente quedó
    // cubierto por las pruebas del selector con `movil: false`).
    testWidgets('Navegación del paciente por tab bar móvil en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Mock demo explícito: desde el swap de la fase de conexión (plan
      // §2.1) el default del shell es `crearReservaRepo` (HTTP) — el portal
      // y el wizard de este recorrido demo leen del mock inyectado.
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.paciente.path,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ShellPacienteMovil), findsOneWidget);
      expect(find.byType(NavbarFuncionario), findsNothing);

      for (final (etiqueta, destino) in [
        // Plan móvil 10 (ETA 2): la 2ª pestaña del tab bar es «Reservas»
        // (el listado) — el wizard dejó de ser pestaña y su ruta solo es
        // reachable por deep-link/atajo (cubierto por el loop de URLs de
        // abajo).
        ('Reservas', RutaApp.pacienteReservas),
        ('Historia', RutaApp.pacienteHistoriaClinica),
        ('Novedades', RutaApp.pacienteNovedades),
      ]) {
        await tester.tap(find.text(etiqueta));
        await tester.pumpAndSettle();
        // Modelo M5.4 de la fachada (irATabMovil): tab NO-raíz ⇒ «reset +
        // apilar» (`goNamed(paciente)` + `pushNamed(destino)`). El URI del
        // provider queda en /paciente (el goNamed lo deja ahí y el
        // pushNamed NO lo actualiza); el destino REAL se lee del
        // currentConfiguration (la ruta del último match) y la aserción
        // de CONTENIDO estricta queda abajo (el widget real del destino).
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.paciente.path,
        );
        expect(
          router.routerDelegate.currentConfiguration.last.route.name,
          destino.name,
        );
        switch (destino) {
          case RutaApp.pacienteReservas:
            // Plan móvil 10 (ETA 2): la pestaña nueva monta el listado
            // real «Reservas» (ReservasMovilView, no provisional).
            expect(find.byType(ReservasMovilView), findsOneWidget);
            expect(find.byType(PaginaProvisional), findsNothing);
          case RutaApp.pacienteHistoriaClinica:
            // RF-12/13: la ruta monta la pantalla real de Historia Clínica.
            expect(find.byType(HistoriaClinicaMovilView), findsOneWidget);
            expect(find.byType(PaginaProvisional), findsNothing);
          case RutaApp.pacienteNovedades:
            // RF-06: la cartelera real del paciente.
            expect(find.byType(NovedadesMovilView), findsOneWidget);
            expect(find.byType(PaginaProvisional), findsNothing);
          default:
            fail('Destino sin verificar: $destino');
        }
        expect(find.text('Página no encontrada'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.text('Inicio'));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('El administrador accede al perfil en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.administrador.path,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tocarVerPerfil(tester);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.adminPerfil.path,
      );
      expect(find.byType(PerfilView), findsOneWidget);
      await verificarMenuCuenta(tester);
      await recorrerAreaCuenta(
        tester,
        router,
        preferencias: RutaApp.adminPreferencias,
        seguridad: RutaApp.adminSeguridad,
        perfil: RutaApp.adminPerfil,
      );
      expect(tester.takeException(), isNull);
    });
  }

  // Rutas que, abiertas directamente (sin contexto), redirigen a propósito:
  // - registrar-consulta y consultas del turno: rutas viejas → «Mis turnos».
  // - consulta / pase: el path literal trae `:reservaId` (no es un id de la
  //   lista de «Crear Consulta») → vuelven a «Crear Consulta».
  // - pases de una consulta: el path literal trae `:consultaId` (no es una
  //   consulta de la lista de «Otorgar pase») → vuelve a «Otorgar pase».
  // - reserva-confirmada: sin los datos de la reserva recién hecha (el
  //   `extra`), el cliente móvil vuelve al wizard (los tests corren como móvil).
  final redireccionesEsperadas = <RutaApp, String>{
    RutaApp.medicoRegistrarConsulta: RutaApp.medicoTurnos.path,
    RutaApp.medicoConsultasTurno: RutaApp.medicoTurnos.path,
    RutaApp.medicoConsulta: RutaApp.medicoCrearConsulta.path,
    RutaApp.medicoPaseConsulta: RutaApp.medicoCrearConsulta.path,
    RutaApp.medicoPasesConsulta: RutaApp.medicoOtorgarPase.path,
    // `:pacienteId` literal no es un id → vuelve a «Mis turnos».
    RutaApp.medicoHistoriaPaciente: RutaApp.medicoTurnos.path,
    RutaApp.pacienteReservaConfirmada: RutaApp.pacienteReservarOrden.path,
  };

  for (final ruta in RutaApp.values) {
    testWidgets('Todas las URLs admiten acceso directo: ${ruta.path}', (
      tester,
    ) async {
      // Mock demo explícito: el loop incluye las rutas del paciente (portal
      // y wizard consumen el repo del shell — default HTTP tras el swap).
      final router = crearAppRouter(
        ubicacionInicial: ruta.path,
        repositorioReservas: ReservaRepoMock(),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('Página no encontrada'), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        redireccionesEsperadas[ruta] ?? ruta.path,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('El acceso anterior a Registrar consulta redirige a Mis turnos', (
    tester,
  ) async {
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.medicoRegistrarConsulta.path,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is ListadoTurnosView && widget.agenda != null,
      ),
      findsOneWidget,
    );
    expect(find.text('Reservas de ese día'), findsOneWidget);
    expect(find.byType(NavbarMedico), findsOneWidget);
    expect(find.text('Mis turnos'), findsWidgets);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Desde «Mi perfil»: abre «Seguridad» desde el menú de la cuenta, pasa a
/// «Preferencias» y vuelve a «Mi perfil» con la navegación del área.
Future<void> recorrerAreaCuenta(
  WidgetTester tester,
  GoRouter router, {
  required RutaApp preferencias,
  required RutaApp seguridad,
  required RutaApp perfil,
}) async {
  String ruta() => router.routeInformationProvider.value.uri.path;

  await tocarOpcionCuenta(tester, SeccionCuenta.seguridad);
  await tester.pumpAndSettle();
  expect(ruta(), seguridad.path);
  expect(find.byType(SeguridadView), findsOneWidget);
  expect(find.byKey(CambiarPasswordView.claveConfirmar), findsOneWidget);

  await tester.tap(
    find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.preferencias)),
  );
  await tester.pumpAndSettle();
  expect(ruta(), preferencias.path);
  expect(find.byType(PreferenciasView), findsOneWidget);

  await tester.tap(find.byKey(MarcoCuenta.claveOpcion(SeccionCuenta.perfil)));
  await tester.pumpAndSettle();
  expect(ruta(), perfil.path);
  expect(find.byType(PerfilView), findsOneWidget);
  expect(tester.takeException(), isNull);
}
