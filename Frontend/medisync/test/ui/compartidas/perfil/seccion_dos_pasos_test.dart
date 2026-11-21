import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/dos_pasos_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/ui/compartidas/perfil/componentes/seccion_dos_pasos.dart';
import 'package:medisync/ui/compartidas/perfil/dos_pasos_view_model.dart';

class _RepoFake implements DosPasosRepo {
  _RepoFake({this.activa = false});

  bool activa;
  final llamadas = <String>[];
  ApiError? errorAlSolicitar;

  @override
  Future<bool> estaActiva() async => activa;

  @override
  Future<String> solicitarActivacion({required String clave}) async {
    llamadas.add('solicitar:$clave');
    final error = errorAlSolicitar;
    if (error != null) throw error;
    return 'a***@dominio.com';
  }

  @override
  Future<void> activar({required String codigo}) async {
    llamadas.add('activar:$codigo');
    activa = true;
  }

  @override
  Future<void> desactivar({required String clave}) async {
    llamadas.add('desactivar:$clave');
    activa = false;
  }
}

Future<void> _montar(WidgetTester tester, DosPasosRepo repo) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SeccionDosPasos(repositorio: repo)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('DosPasosViewModel', () {
    test('activar: contraseña → código → activa, con aviso de éxito',
        () async {
      final repo = _RepoFake();
      final vm = DosPasosViewModel(repositorio: repo);
      addTearDown(vm.dispose);
      await vm.cargar();

      expect(await vm.solicitarActivacion('clave'), isTrue);
      expect(vm.correoDelCodigo, 'a***@dominio.com');
      expect(await vm.activar('123456'), isTrue);

      expect(vm.activa, isTrue);
      expect(vm.exito, isNotNull);
      expect(repo.llamadas, ['solicitar:clave', 'activar:123456']);
    });

    test('validaciones locales no llaman al backend', () async {
      final repo = _RepoFake();
      final vm = DosPasosViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(await vm.solicitarActivacion(''), isFalse);
      expect(await vm.activar('12'), isFalse);
      expect(await vm.desactivar(''), isFalse);
      expect(repo.llamadas, isEmpty);
      expect(vm.error, isNotNull);
    });

    test('error del backend queda en el diálogo', () async {
      final repo = _RepoFake()
        ..errorAlSolicitar =
            const ErrorDatosInvalidos('La contraseña es incorrecta.');
      final vm = DosPasosViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(await vm.solicitarActivacion('mala'), isFalse);
      expect(vm.error, 'La contraseña es incorrecta.');
      expect(vm.correoDelCodigo, isNull);
    });
  });

  group('SeccionDosPasos', () {
    testWidgets('activar desde el interruptor: contraseña y después código',
        (tester) async {
      final repo = _RepoFake();
      await _montar(tester, repo);
      expect(
        tester.widget<Switch>(find.byKey(const Key('interruptor-dos-pasos'))).value,
        isFalse,
      );

      await tester.tap(find.byKey(const Key('interruptor-dos-pasos')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('campo-clave-activar-dos-pasos')),
          matching: find.byType(TextField),
        ),
        'clave',
      );
      await tester.tap(find.text('Enviar código'));
      await tester.pumpAndSettle();

      expect(find.textContaining('a***@dominio.com'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('campo-codigo-activar-dos-pasos')),
        '123456',
      );
      await tester.tap(find.text('Activar'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester.widget<Switch>(find.byKey(const Key('interruptor-dos-pasos'))).value,
        isTrue,
      );
      expect(find.textContaining('activada'), findsOneWidget);
      expect(repo.llamadas, ['solicitar:clave', 'activar:123456']);
    });

    testWidgets('desactivar pide la contraseña', (tester) async {
      final repo = _RepoFake(activa: true);
      await _montar(tester, repo);

      await tester.tap(find.byKey(const Key('interruptor-dos-pasos')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('campo-clave-desactivar-dos-pasos')),
          matching: find.byType(TextField),
        ),
        'clave',
      );
      await tester.tap(find.text('Desactivar'));
      await tester.pumpAndSettle();

      expect(repo.llamadas, ['desactivar:clave']);
      expect(
        tester.widget<Switch>(find.byKey(const Key('interruptor-dos-pasos'))).value,
        isFalse,
      );
    });

    testWidgets('cancelar no cambia nada', (tester) async {
      final repo = _RepoFake();
      await _montar(tester, repo);

      await tester.tap(find.byKey(const Key('interruptor-dos-pasos')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repo.llamadas, isEmpty);
      expect(
        tester.widget<Switch>(find.byKey(const Key('interruptor-dos-pasos'))).value,
        isFalse,
      );
    });
  });
}
