import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/repositories/sesion_repo_demo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/iniciar_sesion/iniciar_sesion_movil_view.dart';
import 'package:medisync/ui/paciente/movil/iniciar_sesion/textos_iniciar_sesion_movil.dart';

/// Mensaje EXACTO del repo demo para `error@…` (401), según SesionRepoDemo
/// (§8.3).
const _mensajeCredenciales = 'El correo o la contraseña son incorrectos.';

/// Sesión del fake exitoso (perfil configurable en el constructor).
Sesion _sesion(Perfil perfil) => Sesion(
  tokenAcceso: 'token-acceso-prueba',
  tokenRefresco: null,
  usuarioId: 'usuario-1',
  correo: 'usuario.de.prueba@medisync.com',
  nombreCompleto: 'usuario.de.prueba',
  perfil: perfil,
);

/// Fake del `SesionRepo` con contador de llamadas, respuesta y demora
/// configurables (mismo patrón que `registrarse_movil_view_test`).
class _SesionRepoFalso implements SesionRepo {
  _SesionRepoFalso({
    this.error,
    this.sesion,
    this.espera = Duration.zero,
  });

  int llamadas = 0;
  final ApiError? error;
  final Sesion? sesion;
  final Duration espera;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String clave,
    String? codigo,
  }) async {
    llamadas++;
    await Future<void>.delayed(espera);
    final error = this.error;
    if (error != null) throw error;
    return sesion ?? _sesion(Perfil.PACIENTE);
  }

  @override
  Future<void> cerrarSesion() async {}
}

/// Spy de `SesionActual` (§7.5): registra lo guardado sin perder el
/// comportamiento real.
class _SesionActualEspia extends SesionActual {
  final guardadas = <Sesion>[];

  @override
  void guardar(Sesion sesion) {
    guardadas.add(sesion);
    super.guardar(sesion);
  }
}

/// Router de prueba: pantalla en `/iniciar-sesion` + los destinos de la
/// redirección por perfil (§8.2) y del link de registro.
GoRouter _router({
  SesionActual? sesion,
  SesionRepo? repositorio,
}) =>
    GoRouter(
      initialLocation: RutaApp.iniciarSesion.path,
      routes: [
        GoRoute(
          path: RutaApp.iniciarSesion.path,
          name: RutaApp.iniciarSesion.name,
          builder: (context, state) =>
              IniciarSesionMovilView(sesion: sesion, repositorio: repositorio),
        ),
        GoRoute(
          path: RutaApp.registrarse.path,
          name: RutaApp.registrarse.name,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('destino-registrarse'))),
        ),
        GoRoute(
          path: RutaApp.paciente.path,
          name: RutaApp.paciente.name,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('destino-paciente'))),
        ),
        GoRoute(
          path: RutaApp.medico.path,
          name: RutaApp.medico.name,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('destino-medico'))),
        ),
        GoRoute(
          path: RutaApp.funcionario.path,
          name: RutaApp.funcionario.name,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('destino-funcionario'))),
        ),
        GoRoute(
          path: RutaApp.administrador.path,
          name: RutaApp.administrador.name,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('destino-administrador'))),
        ),
      ],
    );

/// Envuelve la pantalla en un MaterialApp simple (tests de render local).
Widget _app({SesionRepo? repositorio, SesionActual? sesion}) => MaterialApp(
  theme: AppTheme.claro,
  home: IniciarSesionMovilView(
    sesion: sesion,
    repositorio: repositorio,
  ),
);

/// Completa los 2 campos directamente (sin validar el form).
Future<void> _completar(
  WidgetTester tester, {
  String correo = 'usuario.de.prueba@medisync.com',
  String clave = 'secreta123',
}) async {
  await tester.enterText(
    find.byKey(const ValueKey('campo-correo-login-movil')),
    correo,
  );
  await tester.enterText(
    find.byKey(const ValueKey('campo-contrasenia-login-movil')),
    clave,
  );
  await tester.pump();
}

/// Toca el botón llevándolo a la vista primero (la auth card puede quedar
/// fuera de pantalla en el eje Y).
Future<void> _tocarIniciarSesion(WidgetTester tester) async {
  await tester.ensureVisible(
    find.byKey(const ValueKey('boton-iniciar-sesion-movil')),
  );
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('boton-iniciar-sesion-movil')));
}

void main() {
  group('IniciarSesionMovilView', () {
    testWidgets('render completo de la auth card (mock L/F2 + plan 0)', (
      tester,
    ) async {
      await tester.pumpWidget(_app());

      // Tarjeta: logo + títulos del mock ("Bienvenido…").
      expect(find.byKey(const ValueKey('medisync-logo-auth')), findsOneWidget);
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
      expect(
        find.text('Ingresa tus datos para iniciar sesión'),
        findsOneWidget,
      );
      // Campos con etiqueta en bloque + placeholder del mock.
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('tunombre@dominio.com'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('••••••••'), findsOneWidget);
      // Correo con teclado email; contraseña oculta.
      final campos = tester.widgetList<TextField>(find.byType(TextField));
      expect(campos.first.keyboardType, TextInputType.emailAddress);
      expect(campos.last.obscureText, isTrue);
      // Botón primario + link de registro (par del registro móvil).
      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(find.text('¿Primera vez?'), findsOneWidget);
      expect(find.text('Crear cuenta'), findsOneWidget);
      // Auth FUERA del shell: nada de tab bar.
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'submit vacío: validación local del CORREO y CERO llamadas al repo',
        (tester) async {
      final repo = _SesionRepoFalso();
      await tester.pumpWidget(_app(repositorio: repo));

      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();

      // Validador del form (port del web view): mensaje exacto + banner.
      expect(find.text('Ingresa un correo válido.'), findsOneWidget);
      expect(find.byType(BannerErrorSesion), findsNothing);
      expect(repo.llamadas, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('correo con formato inválido: mensaje del validador', (
      tester,
    ) async {
      final repo = _SesionRepoFalso();
      await tester.pumpWidget(_app(repositorio: repo));

      await _completar(tester, correo: 'no-es-un-correo');
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();

      expect(find.text('Ingresa un correo válido.'), findsOneWidget);
      expect(repo.llamadas, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('contraseña vacía: mensaje del validador, cero repo', (
      tester,
    ) async {
      final repo = _SesionRepoFalso();
      await tester.pumpWidget(_app(repositorio: repo));

      await _completar(tester, clave: '');
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();

      expect(find.text('Ingresa una contraseña.'), findsOneWidget);
      expect(repo.llamadas, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('validación local pasa: el repo recibió los valores escritos',
        (tester) async {
      final repo = _SesionRepoFalso(
        error: const ErrorSesion(_mensajeCredenciales, 401),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _completar(tester);
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();

      // La prevención del VM ya corrió: 1 llamada con los valores escritos.
      expect(repo.llamadas, 1);
      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(find.text(_mensajeCredenciales), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'spinner de ingresando: botón deshabilitado mientras el repo demora',
        (tester) async {
      final repo = _SesionRepoFalso(
        espera: const Duration(milliseconds: 200),
        error: const ErrorSesion(_mensajeCredenciales, 401),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _completar(tester);
      await _tocarIniciarSesion(tester);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final boton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('boton-iniciar-sesion-movil')),
      );
      expect(boton.onPressed, isNull);

      await tester.pump(const Duration(milliseconds: 300));
      // Terminó en error: banner + botón re-habilitado, sin spinner.
      expect(find.byType(BannerErrorSesion), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final botonRehabilitado = tester.widget<FilledButton>(
        find.byKey(const ValueKey('boton-iniciar-sesion-movil')),
      );
      expect(botonRehabilitado.onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el banner de error no interfiere con los campos (mock)', (
      tester,
    ) async {
      final repo = _SesionRepoFalso(
        error: const ErrorSesion(_mensajeCredenciales, 401),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _completar(tester, correo: 'error@medisync.com', clave: '123');
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsOneWidget);

      // Los campos conservan lo escrito (sin bloqueo por el error).
      final campos = tester.widgetList<TextField>(find.byType(TextField));
      expect(campos.first.controller!.text, 'error@medisync.com');
      expect(campos.last.controller!.text, '123');
      expect(tester.takeException(), isNull);
    });

    testWidgets('escribir sobre el error lo esconde (descartarBanner)', (
      tester,
    ) async {
      final repo = _SesionRepoFalso(
        error: const ErrorSesion(_mensajeCredenciales, 401),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _completar(tester, correo: 'error@medisync.com');
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('campo-correo-login-movil')),
        'error@medisync.com ',
      );
      await tester.pumpAndSettle();
      expect(find.byType(BannerErrorSesion), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320px: render completo sin overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _SesionRepoFalso(
        error: const ErrorSesion(_mensajeCredenciales, 401),
      );
      await tester.pumpWidget(_app(repositorio: repo));

      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.byType(BannerErrorSesion), findsNothing);
      expect(find.text('Te damos la bienvenida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('IniciarSesionMovilView · flujos con router de prueba', () {
    testWidgets('éxito PACIENTE → guardar SesionActual → portal del paciente',
        (tester) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      final router = _router(
        sesion: sesionApp,
        repositorio: _SesionRepoFalso(sesion: _sesion(Perfil.PACIENTE)),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await _completar(tester);
      await _tocarIniciarSesion(tester);

      // Éxito: la sesión queda en SesionActual (§7.5) y el §8.2 redirige al
      // portal del paciente (el shell real del router lo monta; acá el
      // router de prueba muestra el marcador).
      await tester.pump(); // frame `ingresando`
      // El futuro del repo (Duration.zero) resuelve al avanzar el reloj; el
      // frame que sigue corre el callback post-frame (guardar + goNamed).
      await tester.pump(const Duration(milliseconds: 50));
      expect(sesionApp.guardadas, hasLength(1));
      expect(sesionApp.guardadas.single.perfil, Perfil.PACIENTE);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      expect(find.text('destino-paciente'), findsOneWidget);
      expect(find.text('Te damos la bienvenida'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final (perfil, marcador) in [
      (Perfil.MEDICO, 'destino-medico'),
      (Perfil.FUNCIONARIO, 'destino-funcionario'),
      (Perfil.ADMINISTRADOR, 'destino-administrador'),
    ]) {
      testWidgets('${perfil.name} en móvil → rechazado: banner, sin guardar ni '
          'navegar', (tester) async {
        final sesionApp = _SesionActualEspia();
        addTearDown(sesionApp.dispose);
        final router = _router(
          sesion: sesionApp,
          repositorio: _SesionRepoFalso(sesion: _sesion(perfil)),
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        await _completar(tester);
        await _tocarIniciarSesion(tester);
        await tester.pumpAndSettle();

        // La app móvil es exclusiva de pacientes: queda en el login.
        expect(
          router.routeInformationProvider.value.uri.path,
          RutaApp.iniciarSesion.path,
        );
        expect(find.text(marcador), findsNothing);
        expect(find.byType(BannerErrorSesion), findsOneWidget);
        expect(
          find.text(TextosIniciarSesionMovil.bannerSoloPacientes),
          findsOneWidget,
        );
        expect(sesionApp.guardadas, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('éxito demo paciente → portal (repo demo real)', (tester) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      // Repo DEMO real (prefijo paciente@… → PACIENTE) con demora cero.
      final router = _router(
        sesion: sesionApp,
        repositorio: const SesionRepoDemo(milisegundosLatencia: 0),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      // Credencial demo del paciente (familia `accesosRapidoDemo`,
      // antes en chips: el repo demo mapea por PREFIJO del correo).
      await _completar(
        tester,
        correo: 'paciente@medisync.com',
        clave: '123',
      );
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/paciente');
      expect(find.text('destino-paciente'), findsOneWidget);
      expect(find.text('Te damos la bienvenida'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error demo con error@…: banner del repo demo y sin navegar',
        (tester) async {
      final sesionApp = _SesionActualEspia();
      addTearDown(sesionApp.dispose);
      final router = _router(
        sesion: sesionApp,
        repositorio: const SesionRepoDemo(milisegundosLatencia: 0),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await _completar(tester, correo: 'error@medisync.com');
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();

      expect(find.text(_mensajeCredenciales), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      // Sin sesión guardada (§7.5: solo el éxito guarda).
      expect(sesionApp.guardadas, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('éxito sin sesion de app (null): navega, nada que guardar', (
      tester,
    ) async {
      final router = _router(
        repositorio: _SesionRepoFalso(sesion: _sesion(Perfil.PACIENTE)),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await _completar(tester);
      await _tocarIniciarSesion(tester);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.paciente.path,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('el link "Crear cuenta" lleva a /registrarse', (tester) async {
      final router = _router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('link-crear-cuenta-movil')),
      );
      await tester.tap(find.byKey(const ValueKey('link-crear-cuenta-movil')));
      await tester.pumpAndSettle();
      // M3.2 del plan «botón atrás»: el link va por la FACHADA
      // (abrirPantallaMovil = pushNamed) y el URI del provider NO refleja
      // push imperativo — la lectura va por la configuración del delegate.
      // El destino esperado sigue EXACTO (no hay shell, pero el matiz aplica
      // igual en rutas top-level: el match imperativo no modifica el URI).
      expect(
        router.routerDelegate.currentConfiguration.last.route.name,
        RutaApp.registrarse.name,
      );
      expect(find.text('destino-registrarse'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    /// Regresión del centrado vertical del rótulo: el `SizedBox` de 32px que
    /// fija el botón en 48px de altura NO debe aplastar al `Text` (sus glifos
    /// se pintarían pegados al tope de la caja y quedarían ~7px arriba del
    /// medio del botón). El `Center` del botón le devuelve su altura natural.
    testWidgets('el rótulo del botón primario queda centrado verticalmente', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      final botonTarjeta = find.byKey(
        const ValueKey('boton-iniciar-sesion-movil'),
      );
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
