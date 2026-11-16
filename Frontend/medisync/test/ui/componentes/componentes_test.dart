import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/componentes/barra_navegacion.dart';
import 'package:medisync/ui/componentes/boton_principal.dart';
import 'package:medisync/ui/componentes/campo_formulario.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('La navegación permite seleccionar en $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? destino;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            appBar: BarraNavegacion(
              opciones: [
                OpcionNavegacion(
                  texto: 'Inicio',
                  seleccionada: true,
                  onSeleccionar: () => destino = 'inicio',
                ),
                OpcionNavegacion(
                  texto: 'Historia clínica',
                  onSeleccionar: () => destino = 'historia',
                ),
              ],
            ),
          ),
        ),
      );

      if (find.byTooltip('Abrir navegación').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Abrir navegación'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Historia clínica'),
        );
      } else {
        await tester.tap(find.text('Historia clínica'));
      }
      await tester.pumpAndSettle();

      expect(destino, 'historia');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('El botón bloquea envíos mientras está cargando', (tester) async {
    var envios = 0;

    Widget construir({required bool cargando}) => MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: BotonPrincipal(
          texto: 'Guardar',
          cargando: cargando,
          onPressed: () => envios++,
        ),
      ),
    );

    await tester.pumpWidget(construir(cargando: false));
    await tester.tap(find.text('Guardar'));
    expect(envios, 1);

    await tester.pumpWidget(construir(cargando: true));
    await tester.tap(find.text('Guardar'));
    await tester.pump();
    expect(envios, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('El campo delega validación y captura el valor', (tester) async {
    final formulario = GlobalKey<FormState>();
    String? guardado;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: Form(
            key: formulario,
            child: CampoFormulario(
              etiqueta: 'Nombre',
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Ingresá un nombre'
                  : null,
              onSaved: (value) => guardado = value,
            ),
          ),
        ),
      ),
    );

    expect(formulario.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Ingresá un nombre'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Ana');
    expect(formulario.currentState!.validate(), isTrue);
    formulario.currentState!.save();
    await tester.pump();

    expect(guardado, 'Ana');
    expect(find.text('Ingresá un nombre'), findsNothing);
  });
}
