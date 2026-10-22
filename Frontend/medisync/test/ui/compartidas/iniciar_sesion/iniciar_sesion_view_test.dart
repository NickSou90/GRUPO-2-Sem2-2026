import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

/// Fake del `SesionRepo` que SIEMPRE responde con la sesión configurada
/// (éxito): para probar el guardado real en `SesionActual` (M3, §7.5).
class _SesionRepoFijo implements SesionRepo {
  const _SesionRepoFijo(this._sesionDeRespuesta);

  final Sesion _sesionDeRespuesta;

  @override
  Future<Sesion> iniciarSesion({required String correo, required String clave}) async =>
      _sesionDeRespuesta;
}

/// Fake del `SesionRepo` para tests de la vista: demora configurable y error
/// configurable. Sin error configurado, lanza fuerte (la prueba no debería
/// llegar al éxito de un fake sin sesión).
class _SesionRepoFalso implements SesionRepo {
  _SesionRepoFalso({this.error, this.espera = Duration.zero});

  final ApiError? error;
  final Duration espera;

  @override
  Future<Sesion> iniciarSesion({required String correo, required String clave}) async {
    await Future<void>.delayed(espera);
    final error = this.error;
    if (error != null) throw error;
    throw StateError('El fake no fue configurado para responder.');
  }
}

FilledButton? _botonDe(WidgetTester tester) {
  final candidatos = find.byWidgetPredicate((w) => w is FilledButton);
  if (candidatos.evaluate().isEmpty) return null;
  return tester.widget<FilledButton>(candidatos.first);
}

void main() {
  group('IniciarSesionView', () {
    testWidgets('render completo de la página del mock-up', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.claro, home: const IniciarSesionView()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.text('Ingresa tus datos para iniciar sesión'), findsOneWidget);
      expect(find.text('Acceso rápido de prueba:'), findsOneWidget);
      expect(find.byType(ActionChip), findsNWidgets(4));
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
      expect(find.text('Registrate'), findsOneWidget);
      final boton = _botonDe(tester);
      expect(boton, isNotNull);
      expect(boton!.onPressed, isNotNull);
      expect(find.text('Iniciar Sesión'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('submit vacío: validación local, CERO llamadas de red (sin banner demo)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: IniciarSesionView(repositorio: _SesionRepoFalso()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(find.text('Ingresá una contraseña.'), findsOneWidget);
      // El VM NUNCA se invocó: ni banner ni spinner de cargando.
      expect(find.byType(BannerErrorSesion), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chip rellena el formulario y esconde la alerta', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: IniciarSesionView(
            repositorio: _SesionRepoFalso(
              error: const ErrorSesion('El correo o la contraseña son incorrectos.', 401),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Primero provoca la alerta del demo (401).
      await tester.enterText(find.byType(TextFormField).first, 'error@prueba.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'clave-incorrecta');
      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsOneWidget);

      // Presionar un chip rellena los campos y esconde la alerta (mock-up).
      await tester.tap(find.text('Paciente'));
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsNothing);
      final campos = tester.widgetList<TextField>(find.byType(TextField));
      expect(campos.first.controller!.text, 'paciente@medisync.com');
      expect(campos.last.controller!.text, '123');
      expect(tester.takeException(), isNull);
    });

    testWidgets('banner demo 401 con mensaje exacto, campos preservados y re-habilitado',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: IniciarSesionView(
            repositorio: _SesionRepoFalso(
              error: const ErrorSesion('El correo o la contraseña son incorrectos.', 401),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'error@prueba.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'clave-incorrecta');
      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();

      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(find.text('El correo o la contraseña son incorrectos.'), findsOneWidget);
      final campos = tester.widgetList<TextField>(find.byType(TextField));
      expect(campos.first.controller!.text, 'error@prueba.com');
      expect(campos.last.controller!.text, 'clave-incorrecta');
      final boton = _botonDe(tester);
      expect(boton!.onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el banner desaparece al escribir (mock-up: alertError d-none)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: IniciarSesionView(
            repositorio: _SesionRepoFalso(
              error: const ErrorSesion('El correo o la contraseña son incorrectos.', 401),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'error@prueba.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'clave-incorrecta');
      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'otro@prueba.com');
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('estado cargando con repo demorado (spinner, botón deshabilitado)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: IniciarSesionView(
            repositorio: _SesionRepoFalso(
              espera: const Duration(milliseconds: 400),
              error: const ErrorSesion('El correo o la contraseña son incorrectos.', 401),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'alguien@prueba.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'clave');
      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pump();

      // En vuelo: spinner visible y botón deshabilitado.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_botonDe(tester)!.onPressed, isNull);

      await tester.pump(const Duration(milliseconds: 500));

      // Terminó en error: banner + botón re-habilitado, sin spinner.
      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_botonDe(tester)!.onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    for (final ancho in [320.0, 1280.0]) {
      testWidgets('éxito demo redirige por perfil a /medico en $ancho', (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = crearAppRouter(ubicacionInicial: RutaApp.iniciarSesion.path);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bienvenido'), findsOneWidget);

        // Chip del mock-up rellena el formulario (demo: medico@medisync.com/123).
        final chip = find.text('Médico');
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        final campos = tester.widgetList<TextField>(find.byType(TextField));
        expect(campos.first.controller!.text, 'medico@medisync.com');

        await tester.ensureVisible(find.text('Iniciar Sesión'));
        await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
        await tester.pumpAndSettle();

        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.medico.path,
        );
        expect(find.text('Inicio de médico'), findsOneWidget);
        expect(find.text('Bienvenido'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  // ---- M3: wiring real de la sesión (§7.5) --------------------------------
  //
  // `crearAppRouter(sesion: …)` entrega a la vista la sesión del app; acá no
  // se usa porque entonces el initState elegiría el repo HTTP REAL. Un router
  // MÍNIMO test-local permite pasar `sesion` + repo fake SIMULTÁNEAMENTE para
  // probar el guardado real en `SesionActual` y la redirección por perfil.
  group('IniciarSesionView · M3: guarda la sesión del app y redirige (§7.5)', () {
    const destinos = {
      Perfil.PACIENTE: RutaApp.paciente,
      Perfil.MEDICO: RutaApp.medico,
      Perfil.FUNCIONARIO: RutaApp.funcionario,
      Perfil.ADMINISTRADOR: RutaApp.administrador,
    };

    GoRouter routerDelTest(SesionActual sesionApp, _SesionRepoFijo repo) => GoRouter(
          initialLocation: RutaApp.iniciarSesion.path,
          routes: [
            GoRoute(
              path: RutaApp.iniciarSesion.path,
              name: RutaApp.iniciarSesion.name,
              builder: (context, state) =>
                  IniciarSesionView(sesion: sesionApp, repositorio: repo),
            ),
            for (final destino in destinos.entries)
              GoRoute(
                path: destino.value.path,
                name: destino.value.name,
                builder: (context, state) => Scaffold(
                  body: Center(
                    child: Text('destino-${destino.key.name.toLowerCase()}'),
                  ),
                ),
              ),
          ],
        );

    for (final destino in destinos.entries) {
      testWidgets('éxito → guardar en sesion y navegar a ${destino.value.path}',
          (tester) async {
        final sesionApp = SesionActual();
        addTearDown(sesionApp.dispose);
        var notificaciones = 0;
        sesionApp.addListener(() => notificaciones++);

        final sesionEsperada = Sesion(
          tokenAcceso: 'jwt-acceso-de-prueba',
          tokenRefresco: null,
          usuarioId: 'usr-0001',
          correo: 'usuario.de.prueba@dominio.com',
          nombreCompleto: 'Usuario de Prueba',
          perfil: destino.key,
        );
        final repo = _SesionRepoFijo(sesionEsperada);

        final router = routerDelTest(sesionApp, repo);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bienvenido'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'usuario.de.prueba@dominio.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'clave-123');
        await tester.ensureVisible(find.text('Iniciar Sesión'));
        await tester.tap(find.text('Iniciar Sesión'));
        await tester.pumpAndSettle();

        // El éxito guardó la sesión REAL del app (identidad + listener).
        expect(sesionApp.sesion, same(sesionEsperada));
        expect(notificaciones, 1);
        // Redirección por perfil REAL (§8.2).
        expect(
          router.routeInformationProvider.value.uri.path,
          destino.value.path,
        );
        expect(
          find.text('destino-${destino.key.name.toLowerCase()}'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
