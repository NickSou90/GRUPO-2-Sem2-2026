import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/repositories/perfil_repo.dart';
import 'package:medisync/domain/models/datos_perfil.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view_model.dart';
import 'package:medisync/ui/compartidas/perfil/perfil_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _CuentaRepoFake implements CuentaRepo {
  _CuentaRepoFake({this.error});

  final ApiError? error;
  final llamadas = <(String, String)>[];

  @override
  Future<void> cambiarPassword({
    required String claveActual,
    required String claveNueva,
  }) async {
    llamadas.add((claveActual, claveNueva));
    if (error != null) throw error!;
  }

  @override
  Future<void> solicitarRecuperacion({required String correo}) =>
      throw UnimplementedError();

  @override
  Future<void> restablecerPassword({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();
}

Future<void> _montarPerfil(
  WidgetTester tester,
  CuentaRepo repo, {
  double ancho = 1280,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: PerfilView(
          repositorioCuenta: repo,
          repositorioPerfil: const _PerfilRepoFijo(),
        ),
      ),
    ),
  );
}

Future<void> _completar(
  WidgetTester tester, {
  required String actual,
  required String nueva,
  required String confirmacion,
}) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('campo-password-actual')),
      matching: find.byType(TextField),
    ),
    actual,
  );
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('campo-password-nueva')),
      matching: find.byType(TextField),
    ),
    nueva,
  );
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('campo-password-confirmacion')),
      matching: find.byType(TextField),
    ),
    confirmacion,
  );
}

void main() {
  group('CambiarPasswordViewModel.validar', () {
    test('exige todos los campos', () {
      expect(
        CambiarPasswordViewModel.validar(
          actual: '',
          nueva: 'nueva12',
          confirmacion: 'nueva12',
        ),
        'Complete todos los campos.',
      );
    });

    test('exige el largo mínimo del backend', () {
      expect(
        CambiarPasswordViewModel.validar(
          actual: 'vieja1',
          nueva: 'corta',
          confirmacion: 'corta',
        ),
        contains('al menos 6'),
      );
    });

    test('la nueva debe ser distinta de la actual', () {
      expect(
        CambiarPasswordViewModel.validar(
          actual: 'misma12',
          nueva: 'misma12',
          confirmacion: 'misma12',
        ),
        'La nueva contraseña debe ser distinta de la actual.',
      );
    });

    test('la confirmación debe coincidir', () {
      expect(
        CambiarPasswordViewModel.validar(
          actual: 'vieja1',
          nueva: 'nueva12',
          confirmacion: 'nueva13',
        ),
        'La confirmación no coincide con la nueva contraseña.',
      );
    });

    test('datos válidos', () {
      expect(
        CambiarPasswordViewModel.validar(
          actual: 'vieja1',
          nueva: 'nueva12',
          confirmacion: 'nueva12',
        ),
        isNull,
      );
    });
  });

  group('Perfil — Cambiar contraseña (RF-03)', () {
    for (final ancho in [320.0, 1280.0]) {
      testWidgets('cambia la contraseña y confirma ($ancho px)', (
        tester,
      ) async {
        final repo = _CuentaRepoFake();
        await _montarPerfil(tester, repo, ancho: ancho);

        await tester.tap(find.byKey(const Key('boton-cambiar-password')));
        await tester.pumpAndSettle();
        expect(find.text('Cambiar contraseña'), findsWidgets);

        await _completar(
          tester,
          actual: 'vieja1',
          nueva: 'nueva12',
          confirmacion: 'nueva12',
        );
        await tester.ensureVisible(
          find.byKey(const Key('boton-confirmar-cambio-password')),
        );
        await tester.tap(
          find.byKey(const Key('boton-confirmar-cambio-password')),
        );
        await tester.pumpAndSettle();

        expect(repo.llamadas, [('vieja1', 'nueva12')]);
        expect(find.byType(CambiarPasswordView), findsNothing);
        expect(find.text(textoPasswordActualizada), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('la validación preventiva no llama al backend', (tester) async {
      final repo = _CuentaRepoFake();
      await _montarPerfil(tester, repo);

      await tester.tap(find.byKey(const Key('boton-cambiar-password')));
      await tester.pumpAndSettle();
      await _completar(
        tester,
        actual: 'vieja1',
        nueva: 'nueva12',
        confirmacion: 'otra123',
      );
      await tester.tap(
        find.byKey(const Key('boton-confirmar-cambio-password')),
      );
      await tester.pumpAndSettle();

      expect(repo.llamadas, isEmpty);
      expect(
        find.text('La confirmación no coincide con la nueva contraseña.'),
        findsOneWidget,
      );
      expect(find.byType(CambiarPasswordView), findsOneWidget);
    });

    testWidgets('muestra el mensaje del backend si la actual es incorrecta', (
      tester,
    ) async {
      final repo = _CuentaRepoFake(
        error: const ErrorDatosInvalidos(
          'La contraseña actual es incorrecta.',
          400,
        ),
      );
      await _montarPerfil(tester, repo);

      await tester.tap(find.byKey(const Key('boton-cambiar-password')));
      await tester.pumpAndSettle();
      await _completar(
        tester,
        actual: 'mala12',
        nueva: 'nueva12',
        confirmacion: 'nueva12',
      );
      await tester.tap(
        find.byKey(const Key('boton-confirmar-cambio-password')),
      );
      await tester.pumpAndSettle();

      expect(find.text('La contraseña actual es incorrecta.'), findsOneWidget);
      expect(find.byType(CambiarPasswordView), findsOneWidget);
    });

    testWidgets('Cancelar cierra sin llamar al backend', (tester) async {
      final repo = _CuentaRepoFake();
      await _montarPerfil(tester, repo);

      await tester.tap(find.byKey(const Key('boton-cambiar-password')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repo.llamadas, isEmpty);
      expect(find.byType(CambiarPasswordView), findsNothing);
      expect(find.text(textoPasswordActualizada), findsNothing);
    });
  });
}

class _PerfilRepoFijo implements PerfilRepo {
  const _PerfilRepoFijo();

  static const _perfil = DatosPerfil(
    nombre: 'Ana',
    apellido: 'Prueba',
    email: 'ana@dominio.com',
  );

  @override
  Future<DatosPerfil> obtener() async => _perfil;

  @override
  Future<DatosPerfil> editar({
    required String usuarioId,
    required String telefono,
    required String domicilio,
    Genero? genero,
  }) async => _perfil;
}
