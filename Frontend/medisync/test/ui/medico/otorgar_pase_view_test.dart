import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

import '../../routing/flujo_consulta_medica_test.dart'
    show agendaDePrueba, pulsar;

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'El navbar abre un pase independiente con cédula editable en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final solicitudes = <Map<String, dynamic>>[];
        final cliente = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/pases');
          solicitudes.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (solicitudes.length == 1) {
            return http.Response(
              jsonEncode({
                'detail': 'El paciente no tiene una consulta registrada.',
              }),
              404,
            );
          }
          return http.Response(jsonEncode({'id': 70}), 201);
        });
        addTearDown(cliente.close);
        final agenda = AgendaMedica(
          especialidades: agendaDePrueba().especialidades,
          repositorioPases: PaseRepositoryHttp(
            ApiClient(
              tokenProvider: const TokenProviderFijo('token-test'),
              cliente: cliente,
            ),
          ),
        );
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
        // La barra decide sola si entra extendida o va al menú hamburguesa.
        if (find.byTooltip('Abrir navegación').evaluate().isNotEmpty) {
          await pulsar(tester, find.byTooltip('Abrir navegación'));
          await pulsar(
            tester,
            find.widgetWithText(CheckedPopupMenuItem<int>, 'Otorgar pase'),
          );
        } else {
          await pulsar(tester, find.widgetWithText(TextButton, 'Otorgar pase'));
        }
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/otorgar-pase',
        );
        expect(
          tester.widget<NavbarMedico>(find.byType(NavbarMedico)).seccionActual,
          SeccionMedico.otorgarPase,
        );
        final cedula = find.byKey(const ValueKey('cedula-pase'));
        expect(
          tester
              .widget<TextField>(
                find.descendant(of: cedula, matching: find.byType(TextField)),
              )
              .readOnly,
          isFalse,
        );
        expect(tester.widget<TextFormField>(cedula).controller?.text, isEmpty);
        await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
        expect(find.text('Ingrese la cédula del paciente.'), findsOneWidget);
        expect(solicitudes, isEmpty);
        await tester.ensureVisible(cedula);
        await tester.enterText(cedula, 'abc');
        await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
        expect(
          find.text(
            'Ingrese una cédula de 7 u 8 dígitos, sin puntos ni guion.',
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(cedula);
        await tester.enterText(cedula, '87654321');
        await pulsar(tester, find.text('Especialidad de prueba'));
        await pulsar(tester, find.text('Derivación a otra especialidad'));
        await pulsar(tester, find.text('Seleccionar vencimiento'));
        await pulsar(tester, find.text('OK'));
        await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
        expect(
          find.text('El paciente no tiene una consulta registrada.'),
          findsOneWidget,
        );
        expect(
          tester.widget<TextFormField>(cedula).controller?.text,
          '87654321',
        );
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/otorgar-pase',
        );
        await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
        expect(find.text('Pase #70 otorgado con éxito.'), findsOneWidget);
        expect(solicitudes, hasLength(2));
        expect(solicitudes.last, {
          'cedulaPaciente': '87654321',
          'especialidadId': 3,
          'fechaVencimiento': DateTime.now().toIso8601String().split('T').first,
        });
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'El acceso directo carga especialidades y permite reintentar sin perder la cédula',
    (tester) async {
      var llamadas = 0;
      final cliente = MockClient((request) async {
        expect(request.url.path, '/api/especialidades');
        llamadas++;
        if (llamadas == 1) {
          return http.Response(
            jsonEncode({'detail': 'Catalogo no disponible.'}),
            503,
          );
        }
        return http.Response(
          jsonEncode({
            'contenido': [
              {
                'id': 3,
                'nombre': 'Especialidad de prueba',
                'descripcion': '',
                'requierePase': true,
              },
            ],
            'pagina': 0,
            'totalElementos': 1,
          }),
          200,
        );
      });
      addTearDown(cliente.close);
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('token-test'),
        cliente: cliente,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: OtorgarPaseView(
              repositorioEspecialidades: EspecialidadRepositoryHttp(api),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Catalogo no disponible.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Otorgar pase'),
            )
            .onPressed,
        isNull,
      );
      final cedula = find.byKey(const ValueKey('cedula-pase'));
      await tester.ensureVisible(cedula);
      await tester.enterText(cedula, '12345678');
      await pulsar(tester, find.text('Reintentar especialidades'));
      expect(find.text('Especialidad de prueba'), findsOneWidget);
      expect(tester.widget<TextFormField>(cedula).controller?.text, '12345678');
      expect(llamadas, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
