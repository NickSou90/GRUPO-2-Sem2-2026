import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/cabecera_movil.dart';

/// Ancho estrecho de móvil (320px) para verificar responsividad.
const anchoEstrecho = 320.0;

void main() {
  for (final ancho in [320.0, 430.0]) {
    testWidgets('CabeceraMovil muestra marca y slots en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: CabeceraMovil(
              eyebrow: 'Portal del paciente',
              saludo: 'Hola, Romina',
              subtitulo: 'Gestión de tus consultas',
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('medisync-logo')), findsOneWidget);
      expect(find.text('mediSync'), findsOneWidget);
      // El eyebrow se muestra en mayúsculas, como el mockup.
      expect(find.text('PORTAL DEL PACIENTE'), findsOneWidget);
      expect(find.text('Hola, Romina'), findsOneWidget);
      expect(find.text('Gestión de tus consultas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('CabeceraMovil muestra el título cuando no hay saludo', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: const Scaffold(body: CabeceraMovil(titulo: 'Historia clínica')),
      ),
    );
    expect(find.text('Historia clínica'), findsOneWidget);
    expect(find.byType(Text), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('CabeceraMovil sin slots deja solo la marca', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: const Scaffold(body: CabeceraMovil()),
      ),
    );
    expect(find.text('mediSync'), findsOneWidget);
    expect(find.text('PORTAL DEL PACIENTE'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CabeceraMovil ocupa todo el ancho disponible', (tester) async {
    // Con constraints sueltas (SafeArea/Padding del shell) el Column de la
    // cabecera contraía su ancho al hijo más ancho: la franja y el saludo
    // no alcanzaban el borde de la pantalla.
    await tester.binding.setSurfaceSize(Size(anchoEstrecho, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: SafeArea(
            child: CabeceraMovil(
              eyebrow: 'Portal del paciente',
              saludo: 'Hola, Romina',
            ),
          ),
        ),
      ),
    );
    final franja = tester.getRect(find.byType(DecoratedBox).first);
    expect(franja.width, anchoEstrecho);
    expect(franja.left, 0);
  });
}
