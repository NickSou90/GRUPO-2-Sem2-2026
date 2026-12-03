import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/paciente/movil/componentes/tarjeta_auth_movil.dart';

void main() {
  testWidgets('TarjetaAuthMovil muestra título, subtítulo, child y botón', (
    tester,
  ) async {
    var accion = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TarjetaAuthMovil(
              titulo: 'Te damos la bienvenida',
              subtitulo: 'Ingresa para gestionar tus consultas',
              textoAccionPrincipal: 'Iniciar sesión',
              onAccionPrincipal: () => accion++,
              child: const TextField(
                decoration: InputDecoration(labelText: 'Correo'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Te damos la bienvenida'), findsOneWidget);
    expect(find.text('Ingresa para gestionar tus consultas'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pump();
    expect(accion, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TarjetaAuthMovil sin slots muestra solo el child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TarjetaAuthMovil(
              mostrarLogo: false,
              child: const Text('Formulario'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Formulario'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TarjetaAuthMovil limita su ancho a 414px', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TarjetaAuthMovil(
              mostrarLogo: false,
              child: const Text('Formulario'),
            ),
          ),
        ),
      ),
    );

    final ancho = tester.getSize(find.byType(TarjetaAuthMovil)).width;
    expect(ancho, 414);
    expect(tester.takeException(), isNull);
  });
}
