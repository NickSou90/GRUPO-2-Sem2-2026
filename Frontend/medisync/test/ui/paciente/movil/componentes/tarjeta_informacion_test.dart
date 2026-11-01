import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/paciente/movil/componentes/tarjeta_informacion.dart';

void main() {
  testWidgets('TarjetaInformacion renderiza etiquetas y valores', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaInformacion(
            items: const [
              ItemInformacion('Consultorio', 'Consultorio 3'),
              ItemInformacion('Orden', 'MS-74921'),
              ItemInformacion('Número', '7'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Consultorio'), findsOneWidget);
    expect(find.text('Consultorio 3'), findsOneWidget);
    expect(find.text('Orden'), findsOneWidget);
    expect(find.text('MS-74921'), findsOneWidget);
    expect(find.text('Número'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    // En el orden del mockup: etiqueta antes que valor.
    expect(
      tester.getTopLeft(find.text('Consultorio')).dy,
      lessThan(tester.getTopLeft(find.text('Consultorio 3')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Consultorio 3')).dy,
      lessThan(tester.getTopLeft(find.text('Orden')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('TarjetaInformacion sin overflow en 320px', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaInformacion(
            items: const [
              ItemInformacion(
                'Consultorio',
                'Consultorio de larga denominación',
              ),
              ItemInformacion('Orden', 'MS-999999999999'),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
