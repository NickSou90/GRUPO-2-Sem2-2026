import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/cuenta_repo.dart';
import 'package:medisync/data/repositories/dos_pasos_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/ui/compartidas/cuenta/seguridad_view.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view.dart';
import 'package:medisync/ui/compartidas/perfil/cambiar_password_view_model.dart';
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

  @override
  Future<void> activarCuenta({
    required String token,
    required String claveNueva,
  }) => throw UnimplementedError();
}

class _DosPasosRepoFake implements DosPasosRepo {
  @override
  Future<bool> estaActiva() async => false;

  @override
  Future<String> solicitarActivacion({required String clave}) =>
      throw UnimplementedError();

  @override
  Future<void> activar({required String codigo}) => throw UnimplementedError();

  @override
  Future<void> desactivar({required String clave}) =>
      throw UnimplementedError();
}

/// Pantalla «Seguridad», el único lugar desde donde se cambia la
/// contraseña con la sesión iniciada.
Future<void> _montarSeguridad(
  WidgetTester tester,
  CuentaRepo repo, {
  double ancho = 1280,
  bool movil = false,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: SeguridadView(
          repositorioCuenta: repo,
          repositorioDosPasos: _DosPasosRepoFake(),
          movil: movil,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Toca «Cambiar contraseña» para desplegar los campos.
Future<void> _abrir(WidgetTester tester) async {
  await tester.tap(find.byKey(CambiarPasswordView.claveAbrir));
  await tester.pumpAndSettle();
}

/// Toca «Guardar» debajo de los campos.
Future<void> _confirmar(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(CambiarPasswordView.claveConfirmar));
  await tester.tap(find.byKey(CambiarPasswordView.claveConfirmar));
  await tester.pumpAndSettle();
}

String _texto(WidgetTester tester, String clave) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(Key(clave)),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

Future<void> _completar(
  WidgetTester tester, {
  required String actual,
  required String nueva,
  required String confirmacion,
}) async {
  // Despliega los campos si todavía están plegados.
  if (find.byKey(CambiarPasswordView.claveAbrir).evaluate().isNotEmpty) {
    await _abrir(tester);
  }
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

  group('Seguridad — Cambiar contraseña (RF-03)', () {
    for (final (ancho, movil) in [
      (320.0, true),
      (320.0, false),
      (1280.0, false),
    ]) {
      testWidgets('los campos están en la pantalla y cambia la contraseña '
          '($ancho px${movil ? ', móvil' : ''})', (tester) async {
        final repo = _CuentaRepoFake();
        await _montarSeguridad(tester, repo, ancho: ancho, movil: movil);

        // Plegado: solo el botón, sin campos ni «Guardar».
        expect(find.byKey(CambiarPasswordView.claveAbrir), findsOneWidget);
        expect(find.byKey(const Key('campo-password-actual')), findsNothing);
        expect(find.byKey(CambiarPasswordView.claveConfirmar), findsNothing);

        // Se despliega ahí mismo, sin ventana emergente ni hoja inferior.
        await _abrir(tester);
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byKey(CambiarPasswordView.claveAbrir), findsNothing);
        expect(find.byKey(CambiarPasswordView.claveConfirmar), findsOneWidget);

        await _completar(
          tester,
          actual: 'vieja1',
          nueva: 'nueva12',
          confirmacion: 'nueva12',
        );
        await _confirmar(tester);

        expect(repo.llamadas, [('vieja1', 'nueva12')]);
        expect(find.text(textoPasswordActualizada), findsOneWidget);
        // Se vuelve a plegar.
        expect(find.byKey(const Key('campo-password-actual')), findsNothing);
        expect(find.byKey(CambiarPasswordView.claveAbrir), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('se puede cambiar otra vez sin salir de la pantalla', (
      tester,
    ) async {
      final repo = _CuentaRepoFake();
      await _montarSeguridad(tester, repo);

      await _completar(
        tester,
        actual: 'vieja1',
        nueva: 'nueva12',
        confirmacion: 'nueva12',
      );
      await _confirmar(tester);
      await _completar(
        tester,
        actual: 'nueva12',
        nueva: 'otra123',
        confirmacion: 'otra123',
      );
      await _confirmar(tester);

      expect(repo.llamadas, [('vieja1', 'nueva12'), ('nueva12', 'otra123')]);
    });

    testWidgets('la validación preventiva no llama al backend', (tester) async {
      final repo = _CuentaRepoFake();
      await _montarSeguridad(tester, repo);

      await _completar(
        tester,
        actual: 'vieja1',
        nueva: 'nueva12',
        confirmacion: 'otra123',
      );
      await _confirmar(tester);

      expect(repo.llamadas, isEmpty);
      expect(
        find.text('La confirmación no coincide con la nueva contraseña.'),
        findsOneWidget,
      );
      // Los datos quedan para corregirlos.
      expect(_texto(tester, 'campo-password-actual'), 'vieja1');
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
      await _montarSeguridad(tester, repo);

      await _completar(
        tester,
        actual: 'mala12',
        nueva: 'nueva12',
        confirmacion: 'nueva12',
      );
      await _confirmar(tester);

      expect(find.text('La contraseña actual es incorrecta.'), findsOneWidget);
      expect(find.text(textoPasswordActualizada), findsNothing);
    });

    testWidgets('«Cancelar» pliega los campos y descarta lo escrito', (
      tester,
    ) async {
      final repo = _CuentaRepoFake();
      await _montarSeguridad(tester, repo);

      await _completar(
        tester,
        actual: 'vieja1',
        nueva: 'nueva12',
        confirmacion: 'otra123',
      );
      await _confirmar(tester);
      expect(
        find.text('La confirmación no coincide con la nueva contraseña.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(CambiarPasswordView.claveCancelar));
      await tester.pumpAndSettle();
      expect(repo.llamadas, isEmpty);
      expect(find.byKey(CambiarPasswordView.claveConfirmar), findsNothing);

      // Al volver a abrir, los campos y el error ya no están.
      await _abrir(tester);
      expect(_texto(tester, 'campo-password-actual'), isEmpty);
      expect(
        find.text('La confirmación no coincide con la nueva contraseña.'),
        findsNothing,
      );
    });
  });
}
