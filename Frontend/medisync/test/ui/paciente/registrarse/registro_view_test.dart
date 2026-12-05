import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/registro_paciente_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/registrarse/registro_view.dart';

http.Response respuesta(int status, Map<String, Object?> cuerpo) =>
    http.Response(
      jsonEncode(cuerpo),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Future<void> abrir(WidgetTester tester, MockClient cliente) async {
  addTearDown(cliente.close);
  final repositorio = RegistroPacienteRepositoryHttp(
    ApiClient(tokenProvider: const TokenProviderAnonimo(), cliente: cliente),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => mostrarRegistro(context, repositorio: repositorio),
            child: const Text('Abrir registro'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir registro'));
  await tester.pumpAndSettle();
}

Future<void> completar(WidgetTester tester) async {
  expect(find.text('Cédula de identidad'), findsOneWidget);
  final campos = find.byType(TextFormField);
  await tester.enterText(campos.at(0), '12345678');
  await tester.enterText(campos.at(1), 'paciente@example.com');
  await tester.enterText(campos.at(2), 'clave-segura');
  await tester.enterText(campos.at(3), 'clave-segura');
  final casilla = find.byKey(const ValueKey('casilla-politica-privacidad'));
  await tester.ensureVisible(casilla);
  await tester.tap(casilla);
  await tester.pump();
}

Future<void> enviar(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Crear cuenta'));
  await tester.tap(find.text('Crear cuenta'));
  await tester.pump();
}

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'registro real: espera, muestra error y permite corregir en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var llamadas = 0;
        final pendiente = Completer<http.Response>();
        await abrir(
          tester,
          MockClient((peticion) async {
            llamadas++;
            expect(peticion.method, 'POST');
            expect(peticion.url.path, '/api/pacientes/registro');
            expect(peticion.headers.containsKey('Authorization'), isFalse);
            expect(jsonDecode(peticion.body), {
              'ci': '12345678',
              'email': 'paciente@example.com',
              'password': 'clave-segura',
              'aceptaPrivacidad': true,
            });
            if (llamadas == 1) return pendiente.future;
            return respuesta(201, {
              'usuarioId': 42,
              'nombre': 'Paciente',
              'apellido': 'Prueba',
              'email': 'paciente@example.com',
            });
          }),
        );
        await completar(tester);
        await enviar(tester);
        expect(find.text('Cuenta creada'), findsNothing);
        expect(find.text('Creando cuenta…'), findsOneWidget);
        expect(
          tester
              .widgetList<TextFormField>(find.byType(TextFormField))
              .every((campo) => !campo.enabled),
          isTrue,
        );
        // El teclado tampoco debe provocar una segunda solicitud.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(llamadas, 1);
        pendiente.complete(
          respuesta(400, {
            'detail': 'No fue posible validar los datos de registro.',
          }),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('No fue posible validar los datos de registro.'),
          findsOneWidget,
        );
        expect(find.text('Cuenta creada'), findsNothing);
        expect(
          tester
              .widgetList<TextField>(find.byType(TextField))
              .first
              .controller!
              .text,
          '12345678',
        );
        await enviar(tester);
        await tester.pumpAndSettle();
        expect(llamadas, 2);
        expect(find.text('Cuenta creada'), findsOneWidget);
        expect(
          find.text(
            'Te registraste con éxito. Para acceder a tu cuenta, inicia sesión con tu correo y contraseña.',
          ),
          findsOneWidget,
        );
        expect(find.byType(TextFormField), findsNothing);
        expect(find.text('Crear cuenta'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Listo'));
        await tester.tap(find.text('Listo'));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(find.text('Abrir registro'), findsOneWidget);
        // Cerrar el aviso mantiene la pantalla pública y no solicita un login.
        expect(llamadas, 2);
      },
    );
  }

  testWidgets('cerrar mientras se envía no notifica una vista desmontada', (
    tester,
  ) async {
    final pendiente = Completer<http.Response>();
    await abrir(tester, MockClient((_) => pendiente.future));
    await completar(tester);
    await enviar(tester);
    await tester.ensureVisible(find.byTooltip('Cerrar'));
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    pendiente.complete(
      respuesta(201, {
        'usuarioId': 42,
        'nombre': 'Paciente',
        'apellido': 'Prueba',
        'email': 'paciente@example.com',
      }),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
