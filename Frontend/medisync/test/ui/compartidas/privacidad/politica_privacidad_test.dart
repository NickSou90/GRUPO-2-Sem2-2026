import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/privacidad_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/ui/compartidas/privacidad/politica_privacidad.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _PrivacidadRepoFalso implements PrivacidadRepo {
  _PrivacidadRepoFalso({
    this.pendiente = true,
    this.errorConsulta = false,
    this.errorAceptar = false,
  });

  final bool pendiente;
  final bool errorConsulta;
  bool errorAceptar;
  int aceptaciones = 0;

  @override
  Future<bool> aceptacionPendiente() async {
    if (errorConsulta) throw const ErrorConexion('sin conexión');
    return pendiente;
  }

  @override
  Future<void> aceptar() async {
    if (errorAceptar) throw const ErrorConexion('sin conexión');
    aceptaciones++;
  }
}

Widget _app(Widget hijo) => MaterialApp(
  theme: AppTheme.claro,
  home: Scaffold(body: hijo),
);

Widget _aviso(_PrivacidadRepoFalso repo, {VoidCallback? alCerrarSesion}) =>
    _app(
      AvisoPoliticaPrivacidad(
        sesion: null,
        repositorio: repo,
        alCerrarSesion: alCerrarSesion ?? () {},
        child: const Text('Portal del paciente'),
      ),
    );

final _avisoVisible = find.byKey(const ValueKey('aviso-politica-privacidad'));

void main() {
  group('Política de privacidad', () {
    testWidgets('el enlace de la casilla abre el texto completo', (
      tester,
    ) async {
      var marcada = false;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => CasillaPoliticaPrivacidad(
              valor: marcada,
              onChanged: (valor) => setState(() => marcada = valor),
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('casilla-politica-privacidad')),
      );
      await tester.pump();
      expect(marcada, isTrue);

      await tester.tap(
        find.byKey(const ValueKey('enlace-politica-privacidad')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dialogo-politica-privacidad')),
        findsOneWidget,
      );
      expect(find.text('7. Tus derechos'), findsOneWidget);
      expect(
        find.text('Vigente desde el 4 de diciembre de 2026'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dialogo-politica-privacidad')),
        findsNothing,
      );
    });

    testWidgets('sin aceptación pendiente el portal se usa normalmente', (
      tester,
    ) async {
      await tester.pumpWidget(_aviso(_PrivacidadRepoFalso(pendiente: false)));
      await tester.pumpAndSettle();

      expect(find.text('Portal del paciente'), findsOneWidget);
      expect(_avisoVisible, findsNothing);
    });

    testWidgets('con aceptación pendiente bloquea el portal hasta aceptar', (
      tester,
    ) async {
      final repo = _PrivacidadRepoFalso();
      await tester.pumpWidget(_aviso(repo));
      await tester.pumpAndSettle();

      expect(_avisoVisible, findsOneWidget);

      // Puede leerla antes de aceptar y el aviso sigue ahí al cerrarla.
      await tester.tap(find.byKey(const ValueKey('leer-politica-privacidad')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dialogo-politica-privacidad')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(_avisoVisible, findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('aceptar-politica-privacidad')),
      );
      await tester.pumpAndSettle();
      expect(repo.aceptaciones, 1);
      expect(_avisoVisible, findsNothing);
      expect(find.text('Portal del paciente'), findsOneWidget);
    });

    testWidgets('si no se guarda la aceptación avisa y deja reintentar', (
      tester,
    ) async {
      final repo = _PrivacidadRepoFalso(errorAceptar: true);
      await tester.pumpWidget(_aviso(repo));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('aceptar-politica-privacidad')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No se pudo guardar tu aceptación. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(_avisoVisible, findsOneWidget);

      repo.errorAceptar = false;
      await tester.tap(
        find.byKey(const ValueKey('aceptar-politica-privacidad')),
      );
      await tester.pumpAndSettle();
      expect(repo.aceptaciones, 1);
      expect(_avisoVisible, findsNothing);
    });

    testWidgets('la otra salida del aviso es cerrar sesión', (tester) async {
      var cierres = 0;
      await tester.pumpWidget(
        _aviso(_PrivacidadRepoFalso(), alCerrarSesion: () => cierres++),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('cerrar-sesion-politica-privacidad')),
      );
      await tester.tap(
        find.byKey(const ValueKey('cerrar-sesion-politica-privacidad')),
      );
      await tester.pump();
      expect(cierres, 1);
    });

    testWidgets('si la consulta falla no bloquea al paciente', (tester) async {
      await tester.pumpWidget(
        _aviso(_PrivacidadRepoFalso(errorConsulta: true)),
      );
      await tester.pumpAndSettle();

      expect(_avisoVisible, findsNothing);
      expect(find.text('Portal del paciente'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
