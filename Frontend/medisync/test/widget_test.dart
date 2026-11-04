import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio se adapta a un ancho de $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      expect(find.text('Novedades'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
