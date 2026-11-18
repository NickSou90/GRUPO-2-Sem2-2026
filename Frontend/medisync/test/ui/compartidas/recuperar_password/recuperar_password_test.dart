import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';
import 'package:medisync/ui/compartidas/recuperar_password/recuperar_password_view.dart';
import 'package:medisync/ui/compartidas/recuperar_password/recuperar_password_view_model.dart';
import 'package:medisync/ui/compartidas/recuperar_password/restablecer_password_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _CuentaRepoFake implements CuentaRepo {
  _CuentaRepoFake({this.error});

  final ApiError? error;
  final correos = <String>[];
  final restablecimientos = <(String, String)>[];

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
  }) async {
    restablecimientos.add((token, claveNueva));
    if (error != null) throw error!;
  }

  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();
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
  group('ubicacionDesdeEnlace', () {
    test('traduce el enlace del correo a la ruta interna con el token', () {
      expect(
        ubicacionDesdeEnlace(
          Uri.parse('http://localhost:3000/restablecer-password?token=abc%2B1'),
        ),
        '/restablecer-password?token=abc%2B1',
      );
    });

    test('traduce el enlace de activación (RF-27) a su ruta interna', () {
      expect(
        ubicacionDesdeEnlace(
          Uri.parse(
            'https://medisync-front.onrender.com/activar-cuenta?token=x%2Fy',
          ),
        ),
        '/activar-cuenta?token=x%2Fy',
      );
    });

    test('ignora cualquier otra URL', () {
      expect(ubicacionDesdeEnlace(Uri.parse('http://localhost:3000/')), isNull);
      expect(
        ubicacionDesdeEnlace(Uri.parse('http://localhost:3000/#/paciente')),
        isNull,
      );
    });
  });

  group('RestablecerPasswordViewModel.validar', () {
    test('reglas preventivas', () {
      expect(
        RestablecerPasswordViewModel.validar(nueva: '', confirmacion: ''),
        'Completá todos los campos.',
      );
      expect(
        RestablecerPasswordViewModel.validar(
          nueva: 'corta',
          confirmacion: 'corta',
        ),
        contains('al menos 6'),
      );
      expect(
        RestablecerPasswordViewModel.validar(
          nueva: 'nueva12',
          confirmacion: 'nueva13',
        ),
        'La confirmación no coincide con la nueva contraseña.',
      );
      expect(
        RestablecerPasswordViewModel.validar(
          nueva: 'nueva12',
          confirmacion: 'nueva12',
        ),
        isNull,
      );
    });
  });

  group('RF-04 paso 1 — ¿Olvidaste tu contraseña?', () {
    for (final ancho in [320.0, 1280.0]) {
      testWidgets('desde el login envía el enlace ($ancho px)', (tester) async {
        await _tamano(tester, ancho);
        final repo = _CuentaRepoFake();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.claro,
            home: Scaffold(
              body: SingleChildScrollView(
                child: IniciarSesionView(repositorioCuenta: repo),
              ),
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).first,
          'ana@dominio.com',
        );
        await tester.tap(find.text('¿Olvidaste tu contraseña?'));
        await tester.pumpAndSettle();

        expect(find.byType(RecuperarPasswordView), findsOneWidget);
        // El correo del login llega precargado.
        expect(
          tester
              .widget<EditableText>(_campo('campo-correo-recuperacion'))
              .controller
              .text,
          'ana@dominio.com',
        );

        await tester.tap(find.byKey(const Key('boton-enviar-recuperacion')));
        await tester.pumpAndSettle();

        expect(repo.correos, ['ana@dominio.com']);
        expect(find.text(textoEnlaceEnviado), findsOneWidget);

        await tester.tap(find.byKey(const Key('boton-volver-login')));
        await tester.pumpAndSettle();
        expect(find.byType(RecuperarPasswordView), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('correo inválido no llama al backend', (tester) async {
      final repo = _CuentaRepoFake();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: RecuperarPasswordView(repositorio: repo, onCerrar: () {}),
          ),
        ),
      );

      await tester.enterText(_campo('campo-correo-recuperacion'), 'no-es-mail');
      await tester.tap(find.byKey(const Key('boton-enviar-recuperacion')));
      await tester.pump();

      expect(repo.correos, isEmpty);
      expect(
        find.text(SolicitarRecuperacionViewModel.errorCorreo),
        findsOneWidget,
      );
    });
  });

  group('RF-04 paso 2 — Restablecer contraseña', () {
    Future<void> montar(
      WidgetTester tester,
      CuentaRepo repo, {
      String? token = 'token-123',
      VoidCallback? onIrAlInicio,
      double ancho = 1280,
    }) async {
      await _tamano(tester, ancho);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: RestablecerPasswordView(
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
      await tester.enterText(_campo('campo-restablecer-nueva'), nueva);
      await tester.enterText(_campo('campo-restablecer-confirmacion'), conf);
      await tester.tap(find.byKey(const Key('boton-restablecer-password')));
      await tester.pumpAndSettle();
    }

    for (final ancho in [320.0, 1280.0]) {
      testWidgets('restablece con el token del enlace ($ancho px)', (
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

        await completar(tester, 'nueva12', 'nueva12');

        expect(repo.restablecimientos, [('token-123', 'nueva12')]);
        expect(find.text(textoPasswordRestablecida), findsOneWidget);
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

      expect(
        find.text(RestablecerPasswordViewModel.errorEnlace),
        findsOneWidget,
      );
      expect(find.byKey(const Key('boton-restablecer-password')), findsNothing);
    });

    testWidgets('muestra el mensaje del backend si el enlace venció', (
      tester,
    ) async {
      final repo = _CuentaRepoFake(
        error: const ErrorDatosInvalidos(
          'El enlace de recuperación es inválido o expiró.',
          400,
        ),
      );
      await montar(tester, repo);

      await completar(tester, 'nueva12', 'nueva12');

      expect(
        find.text('El enlace de recuperación es inválido o expiró.'),
        findsOneWidget,
      );
      expect(find.text(textoPasswordRestablecida), findsNothing);
    });

    testWidgets('confirmación distinta no llama al backend', (tester) async {
      final repo = _CuentaRepoFake();
      await montar(tester, repo);

      await completar(tester, 'nueva12', 'otra123');

      expect(repo.restablecimientos, isEmpty);
      expect(
        find.text('La confirmación no coincide con la nueva contraseña.'),
        findsOneWidget,
      );
    });
  });
}
