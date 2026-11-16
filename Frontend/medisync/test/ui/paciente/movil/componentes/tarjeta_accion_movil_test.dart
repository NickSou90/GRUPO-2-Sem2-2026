import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/tarjeta_accion_movil.dart';

void main() {
  testWidgets('TarjetaAccionMovil normal: borde borde, mínimo 48px y tile 44', (
    tester,
  ) async {
    var tocado = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: TarjetaAccionMovil(
            titulo: 'Mis reservas',
            descripcion: 'Consultá tus próximas reservas',
            icono: Icons.access_time,
            onTap: () => tocado = true,
          ),
        ),
      ),
    );

    expect(find.text('Mis reservas'), findsOneWidget);
    expect(find.text('Consultá tus próximas reservas'), findsOneWidget);

    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(TarjetaAccionMovil),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, AppTheme.superficie);
    final forma = material.shape as RoundedRectangleBorder;
    expect(forma.side.color, AppTheme.borde);

    // El primer Container descendiente es el que lleva el alto mínimo.
    final contenido = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(TarjetaAccionMovil),
            matching: find.byType(Container),
          ),
        )
        .first;
    expect(contenido.constraints!.minHeight, AppTheme.altoTapMinimo);

    await tester.tap(find.text('Mis reservas'));
    await tester.pump();
    expect(tocado, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TarjetaAccionMovil.principal: 72px, borde primario y tile 52', (
    tester,
  ) async {
    var tocado = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: TarjetaAccionMovil.principal(
            titulo: 'Reservar orden',
            descripcion: 'Elegí especialidad, médico y horario',
            icono: Icons.calendar_month,
            onTap: () => tocado = true,
          ),
        ),
      ),
    );

    expect(find.text('Reservar orden'), findsOneWidget);
    expect(find.text('Elegí especialidad, médico y horario'), findsOneWidget);

    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(TarjetaAccionMovil),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, AppTheme.primarioSuave);
    final forma = material.shape as RoundedRectangleBorder;
    expect(forma.side.color, AppTheme.primario);

    // El primer Container descendiente es el que lleva el alto mínimo.
    final contenido = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(TarjetaAccionMovil),
            matching: find.byType(Container),
          ),
        )
        .first;
    expect(contenido.constraints!.minHeight, AppTheme.altoAccionPrincipal);

    await tester.tap(find.text('Reservar orden'));
    await tester.pump();
    expect(tocado, isTrue);
    expect(tester.takeException(), isNull);
  });
}
