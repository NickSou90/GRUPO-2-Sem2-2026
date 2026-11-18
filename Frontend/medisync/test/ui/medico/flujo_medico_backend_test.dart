import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

import '../../routing/flujo_consulta_medica_test.dart'
    show agendaDePrueba, emitidasDePrueba, pulsar;

void main() {
  for (final ancho in [320.0, 420.0, 1280.0]) {
    testWidgets('El flujo real guarda consulta y pase con contexto en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final sesion = SesionActual()
        ..guardar(
          const Sesion(
            tokenAcceso: 'token-sesion-test',
            tokenRefresco: null,
            usuarioId: 'medico-test',
            correo: 'medico@example.test',
            nombreCompleto: 'Médico de prueba',
            perfil: Perfil.MEDICO,
          ),
        );
      addTearDown(sesion.dispose);
      final llamadasConsulta = <Map<String, dynamic>>[];
      final llamadasPase = <Map<String, dynamic>>[];
      final cliente = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer token-sesion-test');
        final datos = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path == '/api/consultas') {
          llamadasConsulta.add(datos);
          if (llamadasConsulta.length == 1) {
            return http.Response(
              jsonEncode({'detail': 'No se pudo registrar la consulta.'}),
              409,
            );
          }
          return http.Response(
            jsonEncode({
              'id': 42,
              'pacienteId': 1,
              'medicoId': 1,
              'especialidadId': 3,
              'fecha': '2026-10-26',
              ...datos,
            }),
            201,
          );
        }
        expect(request.url.path, '/api/pases');
        llamadasPase.add(datos);
        if (llamadasPase.length == 1) {
          return http.Response(
            jsonEncode({'detail': 'No se pudo otorgar el pase.'}),
            409,
          );
        }
        return http.Response(jsonEncode({'id': 55}), 201);
      });
      addTearDown(cliente.close);
      final api = ApiClient(
        tokenProvider: TokenProviderSesion(sesion),
        cliente: cliente,
      );
      final datos = agendaDePrueba();
      final agenda = AgendaMedica(
        medicoId: datos.medicoId,
        turnos: datos.turnos,
        reservas: datos.reservas,
        especialidades: datos.especialidades,
        seleccion: datos.seleccion,
        repositorioConsultas: ConsultaRepositoryHttp(api),
        repositorioPases: PaseRepositoryHttp(api),
        repositorioParaConsulta: datos.repositorioParaConsulta,
      )..paraConsulta = emitidasDePrueba();
      addTearDown(agenda.seleccion.dispose);
      final router = crearAppRouter(
        ubicacionInicial: '/medico/crear-consulta/101',
        agendaMedica: agenda,
        sesion: sesion,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cédula: 12345678'), findsOneWidget);
      // No se permite cambiar manualmente el paciente ni la reserva.
      expect(find.byType(TextFormField), findsNWidgets(5));
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Otorgar pase'));
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/crear-consulta/101',
      );
      expect(llamadasConsulta, isEmpty);
      for (var i = 0; i < 5; i++) {
        final campo = find.byType(TextFormField).at(i);
        await tester.ensureVisible(campo);
        await tester.enterText(campo, 'Dato clínico $i');
      }
      await pulsar(tester, find.text('Volver a Crear Consulta'));
      await pulsar(tester, find.text('Paciente de prueba A'));
      expect(find.text('Dato clínico 0'), findsOneWidget);
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Otorgar pase'));
      expect(agenda.borrador(101).consultaRegistrada, isNull);
      expect(find.text('Dato clínico 0'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/crear-consulta/101',
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Otorgar pase'),
            )
            .onPressed,
        isNotNull,
      );
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Otorgar pase'));
      expect(agenda.borrador(101).consultaRegistrada?.id, 42);
      expect(
        router.routeInformationProvider.value.uri.path,
        '/medico/crear-consulta/101/pase',
      );
      expect(llamadasConsulta.last['cedulaPaciente'], '12345678');
      expect(llamadasConsulta.last['idReserva'], 101);
      expect(llamadasConsulta.last['otrosDatos'], 'Dato clínico 4');
      final cedulaPase = tester.widget<TextFormField>(
        find.byKey(const ValueKey('cedula-pase')),
      );
      expect(cedulaPase.controller?.text, '12345678');
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const ValueKey('cedula-pase')),
                matching: find.byType(TextField),
              ),
            )
            .readOnly,
        isTrue,
      );
      await pulsar(tester, find.text('Especialidad de prueba'));
      await pulsar(tester, find.text('Derivación a otra especialidad'));
      await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
      expect(llamadasPase, isEmpty);
      expect(find.text('Seleccione el vencimiento del pase.'), findsOneWidget);
      await pulsar(tester, find.text('Seleccionar vencimiento'));
      await pulsar(tester, find.text('OK'));
      await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
      expect(agenda.borrador(101).paseId, isNull);
      await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
      expect(agenda.borrador(101).paseId, 55);
      expect(llamadasPase.last, {
        'cedulaPaciente': '12345678',
        'especialidadId': 3,
        'fechaVencimiento': DateTime.now().toIso8601String().split('T').first,
      });
      await pulsar(tester, find.text('Volver a la consulta'));
      expect(find.text('Dato clínico 0'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Consulta registrada'),
            )
            .onPressed,
        isNull,
      );
      await pulsar(tester, find.text('Ver pase otorgado'));
      expect(find.text('Pase #55 otorgado con éxito.'), findsOneWidget);
      expect(llamadasConsulta, hasLength(2));
      expect(llamadasPase, hasLength(2));
      expect(agenda.borrador(102).consultaRegistrada, isNull);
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
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('cedula-pase')))
            .controller
            ?.text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
