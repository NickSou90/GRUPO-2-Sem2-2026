import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/repositories/sesion_repo_demo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/recuperar_password/recuperar_password_view.dart';
import 'package:medisync/ui/compartidas/recuperar_password/recuperar_password_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/iniciar_sesion/iniciar_sesion_movil_view.dart';
import 'package:medisync/ui/paciente/movil/recuperar_password/recuperar_password_movil_view.dart';

class _CuentaRepoFake implements CuentaRepo {
  _CuentaRepoFake({this.error});

  final ApiError? error;
  final correos = <String>[];

  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) => throw UnimplementedError();

  @override
  Future<void> solicitarRecuperacion({required String correo}) async {
    correos.add(correo);
    if (error != null) throw error!;
  }

  @override
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();

  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(Key(clave)),
  matching: find.byType(EditableText),
);

Future<void> _tamano(WidgetTester tester, double ancho) async {
  await tester.binding.setSurfaceSize(Size(ancho, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pumpAndSettle();
}

/// Router mínimo: login móvil ↔ recuperar contraseña (mismo wiring que
/// `crearAppRouter`: el correo del login viaja en `extra`).
GoRouter _router(CuentaRepo repo) => GoRouter(
  initialLocation: RutaApp.iniciarSesion.path,
  routes: [
    GoRoute(
      path: RutaApp.iniciarSesion.path,
      name: RutaApp.iniciarSesion.name,
      builder: (context, state) =>
          const IniciarSesionMovilView(repositorio: SesionRepoDemo()),
    ),
    GoRoute(
      path: RutaApp.recuperarPassword.path,
      name: RutaApp.recuperarPassword.name,
      builder: (context, state) => RecuperarPasswordMovilView(
        repositorio: repo,
        correoInicial: state.extra is String ? state.extra! as String : '',
        alVolver: () => context.goNamed(RutaApp.iniciarSesion.name),
      ),
    ),
  ],
);

void main() {
  Widget app(CuentaRepo repo, {String correoInicial = ''}) => MaterialApp(
    theme: AppTheme.claro,
    home: RecuperarPasswordMovilView(
      repositorio: repo,
      correoInicial: correoInicial,
      alVolver: () {},
    ),
  );

  testWidgets('envía el correo y muestra la confirmación neutra', (
    tester,
  ) async {
    await _tamano(tester, 390);
    final repo = _CuentaRepoFake();
    await tester.pumpWidget(app(repo));

    expect(find.text('Recuperar contraseña'), findsOneWidget);
    await tester.enterText(
      _campo('campo-correo-recuperacion-movil'),
      '  ana@dominio.com ',
    );
    await _tocar(
      tester,
      find.byKey(const Key('boton-enviar-recuperacion-movil')),
    );

    expect(repo.correos.single, 'ana@dominio.com');
    expect(find.text(textoEnlaceEnviado), findsOneWidget);
    expect(find.byKey(const Key('boton-volver-login-movil')), findsOneWidget);
  });

  testWidgets('valida el formato del correo sin tocar la red', (tester) async {
    await _tamano(tester, 390);
    final repo = _CuentaRepoFake();
    await tester.pumpWidget(app(repo));

    await tester.enterText(_campo('campo-correo-recuperacion-movil'), 'ana');
    await _tocar(
      tester,
      find.byKey(const Key('boton-enviar-recuperacion-movil')),
    );

    expect(repo.correos, isEmpty);
    expect(
      find.text(SolicitarRecuperacionViewModel.errorCorreo),
      findsOneWidget,
    );
  });

  testWidgets('muestra el error del backend', (tester) async {
    await _tamano(tester, 390);
    final repo = _CuentaRepoFake(
      error: const ErrorConexion('No se pudo conectar con el servidor.'),
    );
    await tester.pumpWidget(app(repo, correoInicial: 'ana@dominio.com'));

    await _tocar(
      tester,
      find.byKey(const Key('boton-enviar-recuperacion-movil')),
    );

    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);
    expect(find.text(textoEnlaceEnviado), findsNothing);
  });

  testWidgets('el login móvil abre la pantalla con el correo precargado y '
      '«Volver» regresa al login', (tester) async {
    await _tamano(tester, 390);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.claro,
        routerConfig: _router(_CuentaRepoFake()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      _campo('campo-correo-login-movil'),
      'ana@dominio.com',
    );
    await _tocar(
      tester,
      find.byKey(const ValueKey('link-olvide-password-movil')),
    );

    expect(find.byType(RecuperarPasswordMovilView), findsOneWidget);
    expect(find.text('ana@dominio.com'), findsOneWidget);

    await _tocar(
      tester,
      find.byKey(const Key('boton-volver-recuperacion-movil')),
    );
    expect(find.byType(IniciarSesionMovilView), findsOneWidget);
  });

  for (final ancho in [320.0, 430.0]) {
    testWidgets('sin overflow en ${ancho.toInt()}px', (tester) async {
      await _tamano(tester, ancho);
      await tester.pumpWidget(app(_CuentaRepoFake()));
      expect(tester.takeException(), isNull);

      await tester.enterText(
        _campo('campo-correo-recuperacion-movil'),
        'ana@dominio.com',
      );
      await _tocar(
        tester,
        find.byKey(const Key('boton-enviar-recuperacion-movil')),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
