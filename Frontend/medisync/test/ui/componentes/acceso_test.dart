import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/ui/compartidas/componentes/navbar_publica.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';
import 'package:medisync/ui/paciente/registrarse/registro_view.dart';

void main() {
  for (final ancho in [320.0, 1280.0]) {
    for (final seccion in SeccionPublica.values) {
      testWidgets('${seccion.texto}: valida y simula el envío en $ancho', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(const MediSyncApp());
        await tester.tap(find.text(seccion.texto));
        await tester.pumpAndSettle();

        final registro = seccion == SeccionPublica.registrarse;
        final boton = find.text(registro ? 'Crear cuenta' : 'Ingresar');
        final resultado = find.text(
          registro
              ? 'Registro simulado. No se creó una cuenta real.'
              : 'Inicio de sesión simulado. No se inició una sesión real.',
        );
        final campos = find.byType(TextFormField);

        Future<void> enviar() async {
          await tester.ensureVisible(boton);
          await tester.tap(boton);
          await tester.pumpAndSettle();
        }

        await enviar();
        expect(find.text('Ingresá un correo válido.'), findsOneWidget);
        expect(resultado, findsNothing);

        final indiceCorreo = registro ? 1 : 0;
        final indiceContrasena = registro ? 2 : 1;
        if (registro) {
          await tester.enterText(campos.at(0), 'Paciente de prueba');
        }
        await tester.enterText(campos.at(indiceCorreo), 'correo-invalido');
        await tester.enterText(campos.at(indiceContrasena), 'prueba123');
        if (registro) {
          await tester.enterText(campos.at(3), 'otra-clave');
        }
        await enviar();
        expect(find.text('Ingresá un correo válido.'), findsOneWidget);
        expect(resultado, findsNothing);

        await tester.enterText(campos.at(indiceCorreo), 'paciente@example.com');
        if (registro) {
          await enviar();
          expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
          expect(resultado, findsNothing);
          await tester.enterText(campos.at(3), 'prueba123');
        }
        await enviar();
        expect(resultado, findsOneWidget);
        expect(find.byType(Dialog), findsOneWidget);

        // El cierre desmonta la card con sus listeners antes de abrir la otra.
        await tester.ensureVisible(find.byTooltip('Cerrar'));
        await tester.tap(find.byTooltip('Cerrar'));
        await tester.pumpAndSettle();
        final otraSeccion = registro ? 'Iniciar sesión' : 'Registrarse';
        await tester.tap(find.text(otraSeccion));
        await tester.pumpAndSettle();
        expect(find.byType(Form), findsOneWidget);
        expect(
          find.byType(registro ? IniciarSesionView : RegistroView),
          findsOneWidget,
        );
        expect(
          tester
              .widgetList<TextField>(find.byType(TextField))
              .every((campo) => campo.controller!.text.isEmpty),
          isTrue,
        );
        expect(resultado, findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
