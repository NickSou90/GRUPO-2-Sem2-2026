import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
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
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) async => _sesionDeRespuesta;

  @override
  Future<void> cerrarSesion() async {}
}

/// Fake del `SesionRepo` para tests de la vista: demora configurable y error
/// configurable. Sin error configurado, lanza fuerte (la prueba no debería
/// llegar al éxito de un fake sin sesión).
class _SesionRepoFalso implements SesionRepo {
  _SesionRepoFalso({this.error, this.espera = Duration.zero});

  final ApiError? error;
  final Duration espera;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) async {
    await Future<void>.delayed(espera);
    final error = this.error;
    if (error != null) throw error;
    throw StateError('El fake no fue configurado para responder.');
  }

  @override
  Future<void> cerrarSesion() async {}
}

/// Spy de `SesionActual`: registra qué sesiones recibió `guardar` (§7.5) sin
/// perder el comportamiento real (notifica a sus listeners).
class _SesionActualEspia extends SesionActual {
  final guardadas = <Sesion>[];

  @override
  void guardar(Sesion sesion) {
    guardadas.add(sesion);
    super.guardar(sesion);
  }
}

/// Destinos por perfil, espejo de `rutaInicioDePerfil` (§8.2). El router de
/// prueba los registra para comprobar el redirect tras el login.
const _destinos = {
  Perfil.PACIENTE: RutaApp.paciente,
  Perfil.MEDICO: RutaApp.medico,
  Perfil.FUNCIONARIO: RutaApp.funcionario,
  Perfil.ADMINISTRADOR: RutaApp.administrador,
};

/// Monta la vista DENTRO de un `Dialog`, igual que el app real, usando el
/// helper de producción [mostrarIniciarSesion] (incluye el ✕ y el scroll).
class _LanzadorDialogo extends StatefulWidget {
  const _LanzadorDialogo({this.sesion, this.repositorio});

  final SesionActual? sesion;
  final SesionRepo? repositorio;

  @override
  State<_LanzadorDialogo> createState() => _LanzadorDialogoState();
}

class _LanzadorDialogoState extends State<_LanzadorDialogo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        mostrarIniciarSesion(
          context,
          sesion: widget.sesion,
          repositorio: widget.repositorio,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.shrink());
}

Future<void> _pumpEnDialogo(
  WidgetTester tester, {
  SesionActual? sesion,
  SesionRepo? repositorio,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: _LanzadorDialogo(sesion: sesion, repositorio: repositorio),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(Dialog), findsOneWidget);
}

/// El botón «Iniciar sesión»: el título de la ventana dice lo mismo, así que
/// se busca dentro del botón y no solo por el texto.
final _botonIniciar = find.widgetWithText(FilledButton, 'Iniciar sesión');

FilledButton? _botonDe(WidgetTester tester) {
  final candidatos = find.byWidgetPredicate((w) => w is FilledButton);
  if (candidatos.evaluate().isEmpty) return null;
  return tester.widget<FilledButton>(candidatos.first);
}

void main() {
  group('IniciarSesionView', () {
    testWidgets('render completo de la página del mock-up', (tester) async {
      await _pumpEnDialogo(tester);

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
      expect(
        find.text('Ingresa tus datos para iniciar sesión'),
        findsOneWidget,
      );
      // Los accesos rápidos de prueba del mock-up se quitaron (0d9e18b).
      expect(find.byType(ActionChip), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
      expect(find.text('Regístrate'), findsOneWidget);
      final boton = _botonDe(tester);
      expect(boton, isNotNull);
      expect(boton!.onPressed, isNotNull);
      expect(_botonIniciar, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'submit vacío: validación local, CERO llamadas de red (sin banner demo)',
      (tester) async {
        await _pumpEnDialogo(tester, repositorio: _SesionRepoFalso());

        await tester.ensureVisible(_botonIniciar);
        await tester.tap(_botonIniciar);
        await tester.pumpAndSettle();

        expect(find.text('Ingresa un correo válido.'), findsOneWidget);
        expect(find.text('Ingresa una contraseña.'), findsOneWidget);
        // El VM NUNCA se invocó: ni banner ni spinner de cargando.
        expect(find.byType(BannerErrorSesion), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'banner demo 401 con mensaje exacto, campos preservados y re-habilitado',
      (tester) async {
        await _pumpEnDialogo(
          tester,
          repositorio: _SesionRepoFalso(
            error: const ErrorSesion(
              'El correo o la contraseña son incorrectos.',
              401,
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).first,
          'error@prueba.com',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'clave-incorrecta',
        );
        await tester.ensureVisible(_botonIniciar);
        await tester.tap(_botonIniciar);
        await tester.pumpAndSettle();

        expect(find.byType(BannerErrorSesion), findsOneWidget);
        expect(
          find.text('El correo o la contraseña son incorrectos.'),
          findsOneWidget,
        );
        final campos = tester.widgetList<TextField>(find.byType(TextField));
        expect(campos.first.controller!.text, 'error@prueba.com');
        expect(campos.last.controller!.text, 'clave-incorrecta');
        final boton = _botonDe(tester);
        expect(boton!.onPressed, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'el banner desaparece al escribir (mock-up: alertError d-none)',
      (tester) async {
        await _pumpEnDialogo(
          tester,
          repositorio: _SesionRepoFalso(
            error: const ErrorSesion(
              'El correo o la contraseña son incorrectos.',
              401,
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).first,
          'error@prueba.com',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'clave-incorrecta',
        );
        await tester.ensureVisible(_botonIniciar);
        await tester.tap(_botonIniciar);
        await tester.pumpAndSettle();
        expect(find.byType(BannerErrorSesion), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'otro@prueba.com',
        );
        await tester.pumpAndSettle();
        expect(find.byType(BannerErrorSesion), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'estado cargando con repo demorado (spinner, botón deshabilitado)',
      (tester) async {
        await _pumpEnDialogo(
          tester,
          repositorio: _SesionRepoFalso(
            espera: const Duration(milliseconds: 400),
            error: const ErrorSesion(
              'El correo o la contraseña son incorrectos.',
              401,
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).first,
          'alguien@prueba.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'clave');
        await tester.ensureVisible(_botonIniciar);
        await tester.tap(_botonIniciar);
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
      },
    );

    for (final ancho in [320.0, 1280.0]) {
      testWidgets(
        'éxito del repositorio redirige por perfil a /medico en $ancho',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(ancho, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final router = _routerConDialogo(
            repositorio: _SesionRepoFijo(
              const Sesion(
                tokenAcceso: 'jwt-de-prueba',
                tokenRefresco: null,
                usuarioId: 'usr-medico',
                correo: 'medico@prueba.com',
                nombreCompleto: 'Médico de prueba',
                perfil: Perfil.MEDICO,
              ),
            ),
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
          );
          await tester.pumpAndSettle();
          expect(find.byType(Dialog), findsOneWidget);
          expect(find.text('Te damos la bienvenida'), findsOneWidget);

          await tester.enterText(
            find.byType(TextFormField).first,
            'medico@prueba.com',
          );
          await tester.enterText(find.byType(TextFormField).at(1), 'clave');

          await tester.ensureVisible(_botonIniciar);
          await tester.tap(_botonIniciar);
          await tester.pumpAndSettle();

          expect(
            router.routeInformationProvider.value.uri.path,
            RutaApp.medico.path,
          );
          expect(find.text('destino-medico'), findsOneWidget);
          expect(find.text('Te damos la bienvenida'), findsNothing);
          expect(find.byType(Dialog), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  // ---- M3: wiring real de la sesión (§7.5) --------------------------------
  //
  // El router de prueba monta el pop-up real en la landing y registra las
  // rutas de cada perfil. Con un spy de `SesionActual` + repo fake exitoso se
  // comprueba el orden completo del §3.1: guardar → cerrar dialog → redirigir.
  group(
    'IniciarSesionView · M3: guarda la sesión del app y redirige (§7.5)',
    () {
      for (final destino in _destinos.entries) {
        testWidgets(
          'éxito → guardar en sesion y navegar a ${destino.value.path}',
          (tester) async {
            final sesionApp = _SesionActualEspia();
            addTearDown(sesionApp.dispose);

            final sesionEsperada = Sesion(
              tokenAcceso: 'jwt-acceso-de-prueba',
              tokenRefresco: null,
              usuarioId: 'usr-0001',
              correo: 'usuario.de.prueba@dominio.com',
              nombreCompleto: 'Usuario de Prueba',
              perfil: destino.key,
            );
            final repo = _SesionRepoFijo(sesionEsperada);

            final router = _routerConDialogo(
              sesion: sesionApp,
              repositorio: repo,
            );
            addTearDown(router.dispose);
            await tester.pumpWidget(
              MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
            );
            await tester.pumpAndSettle();
            expect(find.byType(Dialog), findsOneWidget);
            expect(find.text('Te damos la bienvenida'), findsOneWidget);

            await tester.enterText(
              find.byType(TextFormField).first,
              'usuario.de.prueba@dominio.com',
            );
            await tester.enterText(
              find.byType(TextFormField).at(1),
              'clave-123',
            );
            await tester.ensureVisible(_botonIniciar);
            await tester.tap(_botonIniciar);
            await tester.pumpAndSettle();

            // ① El éxito guardó la sesión REAL del app vía `SesionActual.guardar`.
            expect(sesionApp.guardadas, hasLength(1));
            expect(sesionApp.guardadas.single, same(sesionEsperada));
            expect(sesionApp.sesion, same(sesionEsperada));
            // ② El pop-up se cerró.
            expect(find.byType(Dialog), findsNothing);
            // ③ Redirección por perfil REAL (§8.2).
            expect(
              router.routeInformationProvider.value.uri.path,
              destino.value.path,
            );
            expect(
              find.text('destino-${destino.key.name.toLowerCase()}'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    },
  );

  group('IniciarSesionView · verificación en dos pasos', () {
    // El éxito (guardar y navegar) lo cubren los tests del ViewModel: acá
    // no hay router. Se prueba el paso del código con un código rechazado.
    testWidgets('pide el código en la misma ventana y muestra el rechazo',
        (tester) async {
      final repo = _RepoConCodigo();
      await _pumpEnDialogo(tester, repositorio: repo);

      await tester.enterText(find.byType(TextFormField).first, 'ana@prueba.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'clave');
      await tester.ensureVisible(_botonIniciar);
      await tester.tap(_botonIniciar);
      await tester.pumpAndSettle();

      expect(find.text('Verificación en dos pasos'), findsOneWidget);
      expect(find.textContaining('a***@prueba.com'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('campo-codigo-verificacion')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('boton-verificar-codigo')));
      await tester.pumpAndSettle();

      expect(repo.codigos, [null, '123456']);
      expect(find.text('El código es incorrecto.'), findsOneWidget);
      expect(find.text('Verificación en dos pasos'), findsOneWidget);
    });

    testWidgets('«Volver» regresa al formulario', (tester) async {
      await _pumpEnDialogo(tester, repositorio: _RepoConCodigo());

      await tester.enterText(find.byType(TextFormField).first, 'ana@prueba.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'clave');
      await tester.ensureVisible(_botonIniciar);
      await tester.tap(_botonIniciar);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('boton-volver-login')));
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Verificación en dos pasos'), findsNothing);
    });
  });
}

GoRouter _routerConDialogo({SesionActual? sesion, SesionRepo? repositorio}) =>
    GoRouter(
      initialLocation: RutaApp.inicio.path,
      routes: [
        GoRoute(
          path: RutaApp.inicio.path,
          name: RutaApp.inicio.name,
          builder: (context, state) =>
              _LanzadorDialogo(sesion: sesion, repositorio: repositorio),
        ),
        for (final destino in _destinos.entries)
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

/// Sin código responde «falta el código»; con código, lo rechaza.
class _RepoConCodigo implements SesionRepo {
  final codigos = <String?>[];

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) async {
    codigos.add(codigo);
    if (codigo == null) {
      throw const CodigoVerificacionRequerido('a***@prueba.com');
    }
    throw const ErrorDatosInvalidos('El código es incorrecto.');
  }

  @override
  Future<void> cerrarSesion() async {}
}
