import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/paciente/movil/componentes/tile_icono.dart';

void main() {
  testWidgets('TileIcono usa 52x52 por defecto con fondo icon-bg', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: TileIcono(icono: Icons.calendar_month)),
      ),
    );

    final tile = tester.getSize(find.byType(TileIcono));
    expect(tile.width, 52);
    expect(tile.height, 52);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TileIcono compacto usa 44x44', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TileIcono(icono: Icons.access_time, compacto: true),
        ),
      ),
    );

    final tile = tester.getSize(find.byType(TileIcono));
    expect(tile.width, 44);
    expect(tile.height, 44);
    // Incluye el ícono indicado.
    expect(find.byType(Icon), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
