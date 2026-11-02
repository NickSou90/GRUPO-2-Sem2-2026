import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/ruta_app.dart';

void main() {
  // CU 1.1 M3 (web): «Iniciar sesión» del navbar público ABRE UN POP-UP sobre
  // la landing. El envío valida el Form localmente y no cruza a la red.
  // Flujo WEB con ubicación explícita: el default móvil sigue otro recorrido
  // (ver widget_test / app_router_test).
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Iniciar sesión: abre el pop-up y valida en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MediSyncApp(ubicacionInicial: RutaApp.inicio.path),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();

      // Pop-up (no una página) con la cabecera del mock-up.
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      final campos = find.byType(TextFormField);
      expect(campos, findsNWidgets(2));

      Future<void> enviar() async {
        // M2: los chips agrandan la tarjeta; a 320px el botón puede quedar
        // fuera del viewport y requiere scroll (mismo patrón del test de
        // Registrarse de este archivo).
        await tester.ensureVisible(find.text('Iniciar Sesión'));
        await tester.tap(find.text('Iniciar Sesión'));
        await tester.pumpAndSettle();
      }

      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(find.text('Ingresá una contraseña.'), findsOneWidget);

      await tester.enterText(campos.first, 'correo-invalido');
      await tester.enterText(campos.at(1), 'prueba123');
      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(find.text('Ingresá una contraseña.'), findsNothing);

      // Email válido + contraseña vacía: el validador local acepta el correo
      // y el Form sigue inválido, así que NO se dispara la red (el app real
      // usa el repo HTTP porque tiene `SesionActual`).
      await tester.enterText(campos.first, 'paciente@example.com');
      await tester.enterText(campos.at(1), '');
      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsNothing);
      expect(find.text('Ingresá una contraseña.'), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // El registro (CU 2.1) mantiene su flujo demo con diálogo.
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Registrarse: valida y simula el envío en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MediSyncApp(ubicacionInicial: RutaApp.inicio.path),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrarse'));
      await tester.pumpAndSettle();

      final resultado = find.text(
        'Registro simulado. No se creó una cuenta real.',
      );
      final campos = find.byType(TextFormField);

      Future<void> enviar() async {
        await tester.ensureVisible(find.text('Crear cuenta'));
        await tester.tap(find.text('Crear cuenta'));
        await tester.pumpAndSettle();
      }

      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(resultado, findsNothing);

      await tester.enterText(campos.at(0), 'Paciente de prueba');
      await tester.enterText(campos.at(1), 'correo-invalido');
      await tester.enterText(campos.at(2), 'prueba123');
      await tester.enterText(campos.at(3), 'otra-clave');
      await enviar();
      expect(find.text('Ingresá un correo válido.'), findsOneWidget);
      expect(resultado, findsNothing);

      await tester.enterText(campos.at(1), 'paciente@example.com');
      await enviar();
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
      expect(resultado, findsNothing);
      await tester.enterText(campos.at(3), 'prueba123');

      await enviar();
      expect(resultado, findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);

      // El cierre desmonta la card con sus listeners antes de la otra sección.
      await tester.ensureVisible(find.byTooltip('Cerrar'));
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);

      // CU 1.1 M3: «Iniciar sesión» del navbar abre el pop-up (no una página).
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .every((campo) => campo.controller!.text.isEmpty),
        isTrue,
      );
      expect(resultado, findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
