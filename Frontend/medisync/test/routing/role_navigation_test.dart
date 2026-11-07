import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';

void main() {
  final roles = [
    (
      inicio: RutaApp.paciente,
      perfil: RutaApp.pacientePerfil,
      secciones: [
        for (final seccion in SeccionPaciente.values.where(
          (item) => item != SeccionPaciente.perfil,
        ))
          (texto: seccion.texto, ruta: seccion.ruta),
      ],
    ),
    (
      inicio: RutaApp.funcionario,
      perfil: RutaApp.funcionarioPerfil,
      secciones: [
        for (final seccion in SeccionFuncionario.values.where(
          (item) => item != SeccionFuncionario.perfil,
        ))
          (texto: seccion.texto, ruta: seccion.ruta),
      ],
    ),
    (
      inicio: RutaApp.medico,
      perfil: RutaApp.medicoPerfil,
      secciones: [
        for (final seccion in SeccionMedico.values.where(
          (item) => item != SeccionMedico.perfil,
        ))
          (texto: seccion.texto, ruta: seccion.ruta),
      ],
    ),
  ];

  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'La barra de administrador usa el nombre de la sesión en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        const nombre = 'Administración de prueba con nombre extenso';
        final sesion = SesionActual()
          ..guardar(
            const Sesion(
              tokenAcceso: 'token-test',
              tokenRefresco: null,
              usuarioId: 'admin-test',
              correo: 'admin@example.test',
              nombreCompleto: nombre,
              perfil: Perfil.ADMINISTRADOR,
            ),
          );
        addTearDown(sesion.dispose);
        final router = crearAppRouter(
          ubicacionInicial: RutaApp.administrador.path,
          sesion: sesion,
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(find.widgetWithText(TextButton, nombre), findsOneWidget);
        expect(find.text('admin'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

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
          if (ancho < 1120) {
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
        await tester.tap(find.byTooltip('Ver mi perfil'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, rol.perfil.path);
        expect(find.byKey(const Key('boton-cambiar-password')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        await tester.tap(find.byTooltip('Cerrar sesión'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
        expect(tester.takeException(), isNull);
      });
    }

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
      await tester.tap(find.byTooltip('Ver mi perfil'));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.adminPerfil.path,
      );
      expect(find.byKey(const Key('boton-cambiar-password')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ruta in RutaApp.values) {
    testWidgets('Todas las URLs admiten acceso directo: ${ruta.path}', (
      tester,
    ) async {
      final router = crearAppRouter(ubicacionInicial: ruta.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('Página no encontrada'), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        ruta.path.contains(':') || ruta == RutaApp.medicoRegistrarConsulta
            ? RutaApp.medicoTurnos.path
            : ruta.path,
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
    expect(find.text('Consultas del día'), findsOneWidget);
    expect(find.byType(NavbarMedico), findsOneWidget);
    expect(find.text('Mis turnos'), findsWidgets);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
