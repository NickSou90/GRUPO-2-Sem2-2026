import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/ui/compartidas/activar_cuenta/activar_cuenta_view.dart';
import 'package:medisync/ui/compartidas/recuperar_password/recuperar_password_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _CuentaRepoFake implements CuentaRepo {
  _CuentaRepoFake({this.error});

  final ApiError? error;
  final activaciones = <(String, String)>[];

  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) => throw UnimplementedError();

  @override
  Future<void> solicitarRecuperacion({required String correo}) =>
      throw UnimplementedError();

  @override
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();

  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) async {
    activaciones.add((token, claveNueva));
    if (error != null) throw error!;
  }
}

Future<void> _tamano(WidgetTester tester, double ancho) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Finder _campo(String clave) => find.descendant(
  of: find.byKey(Key(clave)),
  matching: find.byType(EditableText),
);

void main() {
  group('RF-27 — Activar cuenta interna', () {
    Future<void> montar(
      WidgetTester tester,
      CuentaRepo repo, {
      String? token = 'act-123',
      VoidCallback? onIrAlInicio,
      double ancho = 1280,
    }) async {
      await _tamano(tester, ancho);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: ActivarCuentaView(
            token: token,
            repositorio: repo,
            onIrAlInicio: onIrAlInicio ?? () {},
          ),
        ),
      );
    }

    Future<void> completar(
      WidgetTester tester,
      String nueva,
      String conf,
    ) async {
      await tester.enterText(_campo('campo-activar-nueva'), nueva);
      await tester.enterText(_campo('campo-activar-confirmacion'), conf);
      await tester.tap(find.byKey(const Key('boton-activar-cuenta')));
      await tester.pumpAndSettle();
    }

    for (final ancho in [320.0, 1280.0]) {
      testWidgets('activa la cuenta con el token del enlace ($ancho px)', (
        tester,
      ) async {
        final repo = _CuentaRepoFake();
        var alInicio = 0;
        await montar(
          tester,
          repo,
          ancho: ancho,
          onIrAlInicio: () => alInicio++,
        );

        expect(find.text('Activar cuenta'), findsWidgets);
        // el usuario todavía no tiene contraseña: no se habla de «nueva»
        // (las etiquetas son RichText con asterisco de obligatorio)
        expect(
          find.textContaining('Contraseña', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining('Confirmar contraseña', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            RegExp('nueva', caseSensitive: false),
            findRichText: true,
          ),
          findsNothing,
        );
        await completar(tester, 'nueva12', 'nueva12');

        expect(repo.activaciones, [('act-123', 'nueva12')]);
        expect(find.text(textoCuentaActivada), findsOneWidget);
        await tester.tap(find.byKey(const Key('boton-ir-al-inicio')));
        expect(alInicio, 1);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('sin token muestra enlace inválido y no ofrece el formulario', (
      tester,
    ) async {
      final repo = _CuentaRepoFake();
      await montar(tester, repo, token: null);

      expect(find.text(ActivarCuentaViewModel.errorEnlace), findsOneWidget);
      expect(find.byKey(const Key('boton-activar-cuenta')), findsNothing);
    });

    testWidgets('muestra el mensaje del backend si el enlace venció', (
      tester,
    ) async {
      const mensaje =
          'El enlace de activación es inválido, ya fue usado o venció (dura '
          '1 hora).';
      final repo = _CuentaRepoFake(
        error: const ErrorDatosInvalidos(mensaje, 400),
      );
      await montar(tester, repo);

      await completar(tester, 'nueva12', 'nueva12');

      expect(find.text(mensaje), findsOneWidget);
      expect(find.text(textoCuentaActivada), findsNothing);
    });

    testWidgets('contraseña corta no llama al backend', (tester) async {
      final repo = _CuentaRepoFake();
      await montar(tester, repo);

      await completar(tester, 'corta', 'corta');

      expect(repo.activaciones, isEmpty);
      expect(
        find.text('La contraseña debe tener al menos 6 caracteres.'),
        findsOneWidget,
      );
    });

    testWidgets('el router abre la pantalla desde el enlace del correo', (
      tester,
    ) async {
      final repo = _CuentaRepoFake();
      final router = crearAppRouter(
        ubicacionInicial: ubicacionDesdeEnlace(
          Uri.parse(
            'https://medisync-front.onrender.com/activar-cuenta?token=abc',
          ),
        ),
        repositorioCuenta: repo,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActivarCuentaView), findsOneWidget);
      await completar(tester, 'nueva12', 'nueva12');
      expect(repo.activaciones, [('abc', 'nueva12')]);
    });
  });
}
