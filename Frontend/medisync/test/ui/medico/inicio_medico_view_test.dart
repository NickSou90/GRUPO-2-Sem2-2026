import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/inicio/inicio_medico_view.dart';

import '../../routing/flujo_consulta_medica_test.dart' show agendaDePrueba;

void main() {
  for (final ancho in [320.0, 420.0, 768.0, 1280.0]) {
    testWidgets(
      'Inicio médico lista todos los accesos, destaca Mis turnos y navega en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final agenda = agendaDePrueba();
        addTearDown(agenda.seleccion.dispose);
        final router = crearAppRouter(
          ubicacionInicial: RutaApp.medico.path,
          agendaMedica: agenda,
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();

        final inicio = find.byType(InicioMedicoView);
        final opciones = SeccionMedico.values
            .where((s) => s != SeccionMedico.inicio)
            .toList();
        expect(
          find.descendant(
            of: inicio,
            matching: find.text('MÓDULOS Y FUNCIONES DISPONIBLES'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: inicio, matching: find.byType(FilledButton)),
          findsOneWidget,
        );
        final principal = tester.widget<FilledButton>(
          find.byKey(const ValueKey('acceso-medico-turnos')),
        );
        expect(
          principal.style?.backgroundColor?.resolve({}),
          AppTheme.primario,
        );
        for (final seccion in opciones) {
          expect(
            find.descendant(of: inicio, matching: find.text(seccion.texto)),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: inicio,
              matching: find.text(seccion.descripcion),
            ),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);

        for (final seccion in opciones) {
          final acceso = find.byKey(ValueKey('acceso-medico-${seccion.name}'));
          await tester.ensureVisible(acceso);
          await tester.tap(acceso);
          await tester.pumpAndSettle();
          expect(
            router.routeInformationProvider.value.uri.path,
            seccion.ruta.path,
          );
          expect(tester.takeException(), isNull);
          router.goNamed(RutaApp.medico.name);
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
