import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/registro_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/registrarse/registrarse_movil_view.dart';

/// Par del padrón demo que el mock conoce (los 4 mensajes exactos del repo
/// están probados en test/data/repositories/registro_repo_mock_test.dart;
/// acá solo hace falta uno válido para los flujos de la vista).
const _cedulaPadron = '3.945.216-8';
const _correoPadron = 'lucia.fernandez@example.com';

/// Mensaje EXACTO del padrón del mock (usuarios.js.registrarPaciente).
const _mensajePadron =
    'No estás habilitado para registrarte. La cédula y el correo deben '
    'coincidir con el padrón de la institución. Comunícate con la '
    'institución para revisar tus datos.';

/// Sesión que devuelve el fake exitoso (perfil PACIENTE, como el repo mock).
const _sesionFake = Sesion(
  tokenAcceso: 'token-acceso-prueba',
  tokenRefresco: null,
  usuarioId: 'paciente-39452168',
  correo: _correoPadron,
  nombreCompleto: 'lucia.fernandez',
  perfil: Perfil.PACIENTE,
);

/// Fake del `RegistroRepo` con contador de llamadas, respuesta y demora
/// configurables (mismo patrón que los fakes de iniciar_sesion_view_test).
class _RegistroRepoFalso implements RegistroRepo {
  _RegistroRepoFalso({this.error, this.espera = Duration.zero});

  int llamadas = 0;
  final Sesion sesion = _sesionFake;
  final ApiError? error;
  final Duration espera;

  @override
  Future<Sesion> registrarPaciente({
    required String cedula,
    required String email,
    required String password,
  }) async {
    llamadas++;
    await Future<void>.delayed(espera);
    final error = this.error;
    if (error != null) throw error;
    return sesion;
  }
}

/// Spy de `SesionActual` (patrón de iniciar_sesion_view_test, §7.5):
/// registra lo guardado sin perder el comportamiento real.
class _SesionActualEspia extends SesionActual {
  final guardadas = <Sesion>[];

  @override
  void guardar(Sesion sesion) {
    guardadas.add(sesion);
    super.guardar(sesion);
  }
}

/// Vista montada con router de prueba: la pantalla vive en la ruta `inicio`
/// (landing pública, como quedará en M3) y existe la ruta de destino
/// `paciente` del portal + una ruta `/otra` para probar la cancelación.
GoRouter _router({
  SesionActual? sesion,
  RegistroRepo? repositorio,
  VoidCallback? alPedirIniciarSesion,
}) =>
    GoRouter(
      initialLocation: RutaApp.inicio.path,
      routes: [
        GoRoute(
          path: RutaApp.inicio.path,
          name: RutaApp.inicio.name,
          builder: (context, state) => RegistrarseMovilView(
            alPedirIniciarSesion: alPedirIniciarSesion ?? () {},
            repositorio: repositorio ?? _RegistroRepoFalso(),
            sesionActual: sesion,
            // Timing de test: no el 1,2 s del mock.
            esperaExito: const Duration(milliseconds: 50),
          ),
        ),
        GoRoute(
          path: RutaApp.paciente.path,
          name: RutaApp.paciente.name,
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('destino-paciente')),
          ),
        ),
        GoRoute(
          path: '/otra',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('otra-ruta'))),
        ),
      ],
    );

/// Envuelve la pantalla en un MaterialApp simple (tests de render/error).
Widget _app({RegistroRepo? repositorio, VoidCallback? alPedirIniciarSesion}) =>
    MaterialApp(
      theme: AppTheme.claro,
      home: RegistrarseMovilView(
        alPedirIniciarSesion: alPedirIniciarSesion ?? () {},
        repositorio: repositorio,
      ),
    );

/// Completa los 3 campos (por defecto, un par del padrón demo).
Future<void> _completarFormulario(
  WidgetTester tester, {
  String cedula = _cedulaPadron,
  String correo = _correoPadron,
}) async {
  await tester.enterText(
    find.byKey(const ValueKey('campo-cedula-registrarse')),
    cedula,
  );
  await tester.enterText(
    find.byKey(const ValueKey('campo-correo-registrarse')),
    correo,
  );
  await tester.enterText(
    find.byKey(const ValueKey('campo-contrasenia-registrarse')),
    '123',
  );
  await tester.pump();
}

/// Marca la casilla de la política de privacidad (sin ella el botón queda
/// deshabilitado).
Future<void> _aceptarPrivacidad(WidgetTester tester) async {
  final casilla = find.byKey(const ValueKey('casilla-politica-privacidad'));
  if (tester.widget<Checkbox>(casilla).value == true) return;
  await tester.ensureVisible(casilla);
  await tester.pump();
  await tester.tap(casilla);
  await tester.pump();
}

/// Toca el botón "Crear cuenta" llevándolo a la vista primero (la auth card
/// puede desbordar la pantalla de prueba en el eje Y). Antes acepta la
/// política de privacidad.
Future<void> _tocarCrearCuenta(WidgetTester tester) async {
  await _aceptarPrivacidad(tester);
  await tester.ensureVisible(
    find.byKey(const ValueKey('boton-crear-cuenta')),
  );
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('boton-crear-cuenta')));
}

void main() {
  group('RegistrarseMovilView', () {
    testWidgets('render completo de la auth card del mock F1', (tester) async {
      await tester.pumpWidget(_app());

      // Logo + títulos de la tarjeta.
      expect(find.byKey(const ValueKey('medisync-logo-auth')), findsOneWidget);
      expect(find.text('Crea tu cuenta'), findsOneWidget);
      expect(
        find.text(
          'Regístrate con la cédula y el correo dados de alta en la institución',
        ),
        findsOneWidget,
      );
      // 3 campos con etiqueta/hint/placeholder del mock.
      expect(find.byType(TextFormField), findsNWidgets(3));
      expect(find.text('Cédula'), findsOneWidget);
      expect(
        find.text(
          'Complétala, incluido el dígito verificador. Puedes usar puntos y guion.',
        ),
        findsOneWidget,
      );
      expect(find.text('4.821.934-2'), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('tunombre@dominio.com'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('••••••••'), findsOneWidget);
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.text('¿Ya tienes cuenta?'), findsOneWidget);
      expect(find.text('Inicia sesión'), findsOneWidget);
      // Auth FUERA del shell: nada de tab bar.
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);
      // La cédula usa teclado numérico (inputmode=numeric del mock).
      final campos = tester.widgetList<TextField>(find.byType(TextField));
      expect(campos.first.keyboardType, TextInputType.number);
      // La contraseña va oculta.
      expect(campos.last.obscureText, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'submit vacío: validación local con mensaje del mock y CERO llamadas '
        'al repo', (tester) async {
      final repo = _RegistroRepoFalso();
      await tester.pumpWidget(_app(repositorio: repo));

      await _tocarCrearCuenta(tester);
      await tester.pumpAndSettle();

      // El VM validó localmente: mensaje EXACTO del mockup + ni un byte al repo.
      expect(
        find.text('Completa todos los campos obligatorios.'),
        findsOneWidget,
      );
      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(repo.llamadas, 0);

      // El error se esconde al reescribir (mock: alertError d-none on input).
      await tester.enterText(
        find.byKey(const ValueKey('campo-cedula-registrarse')),
        '3',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Completa todos los campos obligatorios.'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'spinner de enviando: botón deshabilitado mientras el repo demora',
        (tester) async {
      final repo = _RegistroRepoFalso(
        espera: const Duration(milliseconds: 200),
        error: const ErrorSesion(_mensajePadron, 403),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _completarFormulario(tester);
      await _tocarCrearCuenta(tester);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final boton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('boton-crear-cuenta')),
      );
      expect(boton.onPressed, isNull);

      await tester.pump(const Duration(milliseconds: 300));
      // Terminó en error: banner + botón re-habilitado, sin spinner.
      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final botonRehabilitado = tester.widget<FilledButton>(
        find.byKey(const ValueKey('boton-crear-cuenta')),
      );
      expect(botonRehabilitado.onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error del repo: banner con el mensaje EXACTO del mock y '
        'campos preservados', (tester) async {
      final repo = _RegistroRepoFalso(
        error: const ErrorSesion(_mensajePadron, 403),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _completarFormulario(
        tester,
        cedula: '7.625.041-8',
        correo: 'alguien.desconocido@example.com',
      );
      await _tocarCrearCuenta(tester);
      await tester.pumpAndSettle();

      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(find.text(_mensajePadron), findsOneWidget);
      // El mock no limpia el formulario ante errores.
      final campos = tester.widgetList<TextField>(find.byType(TextField));
      expect(campos.first.controller!.text, '7.625.041-8');
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'link "Iniciá sesión" delega en el caller (la ruta M3 aún no existe)',
        (tester) async {
      var pedido = 0;
      await tester.pumpWidget(_app(alPedirIniciarSesion: () => pedido++));

      await tester.ensureVisible(
        find.byKey(const ValueKey('link-iniciar-sesion-registrarse')),
      );
      await tester.tap(
        find.byKey(const ValueKey('link-iniciar-sesion-registrarse')),
      );
      await tester.pump();
      expect(pedido, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'link "Iniciá sesión" deshabilitado mientras enviando (B1: '
        'atomicidad de submit, mismo criterio que el botón Crear cuenta)',
        (tester) async {
      var pedido = 0;
      final repo = _RegistroRepoFalso(
        espera: const Duration(milliseconds: 200),
        error: const ErrorSesion(_mensajePadron, 403),
      );
      await tester.pumpWidget(
        _app(repositorio: repo, alPedirIniciarSesion: () => pedido++),
      );

      await _completarFormulario(tester);
      await _tocarCrearCuenta(tester);
      await tester.pump(); // frame `enviando`

      // Mientras corre el registro: el InkWell no tiene onTap (no navega).
      const link = ValueKey('link-iniciar-sesion-registrarse');
      await tester.ensureVisible(find.byKey(link));
      expect(tester.widget<InkWell>(find.byKey(link)).onTap, isNull);
      await tester.tap(find.byKey(link));
      await tester.pump();
      expect(pedido, 0); // el toque en el link deshabilitado NO llamó al caller

      // Resuelto en error: el link queda habilitado de nuevo.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.widget<InkWell>(find.byKey(link)).onTap, isNotNull);
      // El banner empuja el link: hay que hacerlo visible antes del toque.
      await tester.ensureVisible(find.byKey(link));
      await tester.pump();
      await tester.tap(find.byKey(link));
      await tester.pump();
      expect(pedido, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320px: render completo sin overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app());

      expect(find.byType(TextFormField), findsNWidgets(3));
      expect(find.byType(BannerErrorSesion), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('RegistrarseMovilView · flujo feliz con router de prueba', () {
    for (final ancho in [320.0, 414.0]) {
      testWidgets(
          'éxito → cartel verde → guardar en SesionActual → goNamed(paciente) '
          'tras la espera en ${ancho.round()}px', (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final sesionApp = _SesionActualEspia();
        addTearDown(sesionApp.dispose);
        final router = _router(sesion: sesionApp);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        // Registro con un par del padrón demo + correo nuevo.
        await _completarFormulario(tester);
        await _tocarCrearCuenta(tester);
        // Sin pumpAndSettle: el Timer de la espera arrancaría en el primer
        // frame y navegaría antes de verificar la secuencia del mock.
        await tester.pump(); // frame `enviando`
        await tester.pump(const Duration(milliseconds: 10)); // frame `exito`
        // (10ms < esperaExito=50ms: el Timer de la redirección NO corrió)

        // ① Cartel verde con el mensaje EXACTO del mock (script.js).
        expect(
          find.text('¡Cuenta creada con éxito! Redirigiendo…'),
          findsOneWidget,
        );
        // ② La sesión de registro quedó en SesionActual (§7.5, F4).
        expect(sesionApp.guardadas, hasLength(1));
        expect(sesionApp.guardadas.single.perfil, Perfil.PACIENTE);
        expect(sesionApp.sesion!.correo, _correoPadron);

        // ③ Aún NO redirige: el mock espera ~1,2 s (setTimeout).
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.inicio.path,
        );

        // ④ Termina la espera (50ms en test) → portal del paciente.
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.paciente.path,
        );
        expect(find.text('destino-paciente'), findsOneWidget);
        expect(find.text('Crea tu cuenta'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'si la vista se descarta durante la espera, el Timer se cancela y no '
        'navega (guard de mounted)', (tester) async {
      // Contenedor que puede DESCARTAR la vista en un mismo frame (sin
      // animación de ruta: con GoRouter la salida demora >50ms y el Timer
      // de la redirección dispararía antes del dispose).
      final interruptor = ValueNotifier<bool>(false);
      addTearDown(interruptor.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: _Interruptor(
            signal: interruptor,
            hijo: RegistrarseMovilView(
              alPedirIniciarSesion: () {},
              repositorio: _RegistroRepoFalso(),
              esperaExito: const Duration(milliseconds: 50),
            ),
            otro: const Scaffold(
              body: Center(child: Text('otro-contenido')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _completarFormulario(tester);
      await _tocarCrearCuenta(tester);
      await tester.pump(); // frame `enviando`
      await tester.pump(const Duration(milliseconds: 10)); // frame `exito`
      expect(
        find.text('¡Cuenta creada con éxito! Redirigiendo…'),
        findsOneWidget,
      );

      // Descartar la vista durante la espera (dispose → Timer.cancel).
      interruptor.value = true;
      await tester.pump(); // swap SIN avanzar el reloj
      expect(find.text('otro-contenido'), findsOneWidget);

      // Sobrepasar la espera: si el Timer NO se canceló, el callback de
      // redirección fallaría (no hay GoRouter en este árbol).
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('otro-contenido'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    /// Regresión del centrado vertical del rótulo: el `SizedBox` de 32px que
    /// fija el botón en 48px de altura NO debe aplastar al `Text` (sus glifos
    /// se pintarían pegados al tope de la caja y quedarían ~7px arriba del
    /// medio del botón). El `Center` del botón le devuelve su altura natural.
    testWidgets('sin aceptar la política de privacidad no se puede crear '
        'la cuenta', (tester) async {
      final repo = _RegistroRepoFalso();
      await tester.pumpWidget(_app(repositorio: repo));
      await _completarFormulario(tester);

      FilledButton boton() => tester.widget<FilledButton>(
            find.byKey(const ValueKey('boton-crear-cuenta')),
          );
      expect(boton().onPressed, isNull);

      await _aceptarPrivacidad(tester);
      expect(boton().onPressed, isNotNull);
      expect(repo.llamadas, 0);
    });

    testWidgets('el rótulo del botón primario queda centrado verticalmente', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      final botonTarjeta = find.byKey(const ValueKey('boton-crear-cuenta'));
      await tester.ensureVisible(botonTarjeta);
      await tester.pump();

      final boton = tester.getRect(botonTarjeta);
      final parrafo = tester.renderObject<RenderParagraph>(
        find.descendant(of: botonTarjeta, matching: find.byType(Text)),
      );

      // El rótulo no debe heredar la altura apurada del SizedBox (32px):
      // tiene que ocupar su altura natural de renglón.
      expect(parrafo.size.height, lessThan(24));

      final seleccion = TextSelection(
        baseOffset: 0,
        extentOffset: parrafo.text.toPlainText().length,
      );
      final glifos = parrafo
          .getBoxesForSelection(seleccion)
          .map(
            (caja) => Rect.fromLTWH(
              parrafo.localToGlobal(Offset(caja.left, caja.top)).dx,
              parrafo.localToGlobal(Offset(caja.left, caja.top)).dy,
              caja.right - caja.left,
              caja.bottom - caja.top,
            ),
          )
          .reduce((a, b) => a.expandToInclude(b));

      final deltaArriba = glifos.top - boton.top;
      final deltaAbajo = boton.bottom - glifos.bottom;
      expect(
        (deltaArriba - deltaAbajo).abs(),
        lessThan(4),
        reason:
            'glifos a ${deltaArriba.toStringAsFixed(1)}px del tope y '
            '${deltaAbajo.toStringAsFixed(1)}px del pie: deberían coincidir '
            '(rótulo centrado en el eje Y del botón)',
      );
    });
  });
}

/// Contenedor de prueba que puede descartar su hijo [hijo] en un mismo
/// frame, sin animación de ruta (el desmonte del caller en producción).
class _Interruptor extends StatelessWidget {
  const _Interruptor({
    required this.signal,
    required this.hijo,
    required this.otro,
  });

  final ValueListenable<bool> signal;
  final Widget hijo;
  final Widget otro;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: signal,
        builder: (context, usarOtro, _) => usarOtro ? otro : hijo,
      );
}

