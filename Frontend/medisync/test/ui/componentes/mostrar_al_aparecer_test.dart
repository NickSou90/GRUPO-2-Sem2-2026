import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/componentes/banner_mensaje.dart';
import 'package:medisync/ui/componentes/mostrar_al_aparecer.dart';

const _alto = 600.0;

/// Pantalla desplazable de [_alto] px con [arriba] y [abajo] alrededor de un
/// relleno de [relleno] px.
Widget _pantalla({
  required ScrollController controlador,
  Widget arriba = const SizedBox.shrink(),
  Widget abajo = const SizedBox.shrink(),
  double relleno = 1500,
}) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      controller: controlador,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // Relleno también debajo: lo de [abajo] se puede centrar.
        children: [
          arriba,
          SizedBox(height: relleno),
          abajo,
          SizedBox(height: relleno),
        ],
      ),
    ),
  ),
);

/// Posición vertical de [buscador] dentro de la pantalla.
Rect _rect(WidgetTester tester, Finder buscador) => tester.getRect(buscador);

void main() {
  testWidgets('Lo que aparece abajo se centra en la pantalla', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, _alto));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controlador = ScrollController();
    addTearDown(controlador.dispose);
    await tester.pumpWidget(_pantalla(controlador: controlador));
    expect(controlador.offset, 0);

    await tester.pumpWidget(
      _pantalla(
        controlador: controlador,
        abajo: const MostrarAlAparecer(
          child: SizedBox(key: Key('nuevo'), height: 100),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final rect = _rect(tester, find.byKey(const Key('nuevo')));
    expect(controlador.offset, greaterThan(0));
    expect(rect.center.dy, closeTo(_alto / 2, 1));
  });

  testWidgets('Si ya se ve entero no mueve la pantalla', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, _alto));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controlador = ScrollController();
    addTearDown(controlador.dispose);
    await tester.pumpWidget(
      _pantalla(
        controlador: controlador,
        arriba: const MostrarAlAparecer(child: SizedBox(height: 100)),
      ),
    );
    await tester.pumpAndSettle();
    expect(controlador.offset, 0);
  });

  testWidgets('Más alto que la pantalla: deja su borde superior arriba', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, _alto));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controlador = ScrollController();
    addTearDown(controlador.dispose);
    await tester.pumpWidget(
      _pantalla(
        controlador: controlador,
        abajo: const MostrarAlAparecer(
          child: SizedBox(key: Key('alto'), height: 900),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_rect(tester, find.byKey(const Key('alto'))).top, closeTo(0, 1));
  });

  testWidgets('Con alAparecer: false solo se mueve cuando cambia la clave', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, _alto));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controlador = ScrollController();
    addTearDown(controlador.dispose);
    Widget conClave(Object? clave) => _pantalla(
      controlador: controlador,
      abajo: MostrarAlAparecer(
        clave: clave,
        alAparecer: false,
        child: const SizedBox(height: 100),
      ),
    );
    await tester.pumpWidget(conClave(1));
    await tester.pumpAndSettle();
    expect(controlador.offset, 0);

    await tester.pumpWidget(conClave(1));
    await tester.pumpAndSettle();
    expect(controlador.offset, 0);

    await tester.pumpWidget(conClave(2));
    await tester.pumpAndSettle();
    expect(controlador.offset, greaterThan(0));
  });

  testWidgets('Un mensaje de éxito arriba vuelve a ponerse a la vista', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, _alto));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controlador = ScrollController();
    addTearDown(controlador.dispose);
    Widget conBanner(TipoBanner? tipo) => _pantalla(
      controlador: controlador,
      arriba: tipo == null
          ? const SizedBox.shrink()
          : BannerMensaje(tipo: tipo, texto: 'Mensaje'),
    );
    await tester.pumpWidget(conBanner(null));
    controlador.jumpTo(1000);
    await tester.pump();

    // Uno informativo no mueve la pantalla.
    await tester.pumpWidget(conBanner(TipoBanner.informacion));
    await tester.pumpAndSettle();
    final antes = controlador.offset;
    expect(antes, greaterThan(0));
    await tester.pumpWidget(conBanner(TipoBanner.informacion));
    await tester.pumpAndSettle();
    expect(controlador.offset, antes);

    await tester.pumpWidget(conBanner(TipoBanner.exito));
    await tester.pumpAndSettle();
    expect(controlador.offset, 0);
    expect(find.text('Mensaje').hitTestable(), findsOneWidget);
  });

  testWidgets('Sin nada desplazable alrededor no falla', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BannerMensaje(tipo: TipoBanner.error, texto: 'Error'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Error'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
