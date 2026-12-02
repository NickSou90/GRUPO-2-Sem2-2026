import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/componentes/panel/inicio_panel.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

IndicadorPanel _indicador({VoidCallback? onTap}) => IndicadorPanel(
  icono: Icons.verified_outlined,
  etiqueta: 'Pases vigentes',
  valor: '2',
  fondoIcono: AppTheme.verdeAzuladoSuave,
  colorIcono: AppTheme.verdeAzuladoModuloAdmin,
  onTap: onTap,
);

void main() {
  // Regresión: el fondo del indicador es un `Ink`, que se pinta sobre el
  // `Material` más cercano. Sin uno propio se pintaba en el del shell móvil
  // y las tarjetas quedaban flotando al cambiar de pantalla.
  for (final tocable in [false, true]) {
    testWidgets('El indicador ${tocable ? '' : 'no '}tocable tiene su propio '
        'Material', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: _indicador(onTap: tocable ? () {} : null)),
        ),
      );

      final materialPropio = find.descendant(
        of: find.byType(IndicadorPanel),
        matching: find.byType(Material),
      );
      expect(materialPropio, findsWidgets);
      final ink = find.descendant(
        of: find.byType(IndicadorPanel),
        matching: find.byType(Ink),
      );
      expect(
        find.ancestor(of: ink, matching: materialPropio.first),
        findsOneWidget,
        reason: 'el Ink se pinta en el Material del propio indicador',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tocable: muestra la flecha y llama a onTap', (tester) async {
    var toques = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: _indicador(onTap: () => toques++)),
      ),
    );

    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await tester.tap(find.byType(IndicadorPanel));
    expect(toques, 1);
  });
}
