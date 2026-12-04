import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/consulta_repo.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/domain/models/pase_consulta.dart';
import 'package:medisync/domain/models/sesion.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

import '../../routing/flujo_consulta_medica_test.dart'
    show agendaDePrueba, agregarPase, emitidasDePrueba, pulsar;
import 'otorgar_pase_view_test.dart' show abrirOtorgarPase;

const _json = {'content-type': 'application/json; charset=utf-8'};

void main() {
  for (final ancho in [320.0, 420.0, 1280.0]) {
    testWidgets(
      'El flujo real registra la consulta con sus pases y luego agrega más en $ancho',
      (tester) async {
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
        final llamadasPases = <Map<String, dynamic>>[];
        // Pases guardados de la consulta 42 (lo que «persiste» el backend).
        final pasesGuardados = <Map<String, Object?>>[];
        Map<String, Object?> paseJson(
          Map<String, dynamic> pedido,
          String tipo,
        ) => {
          'id': 50 + pasesGuardados.length,
          'especialidad': {
            'id': pedido['especialidadId'],
            'nombre': pedido['especialidadId'] == 3
                ? 'Clínica médica'
                : 'Neurología',
            'descripcion': null,
            'requierePase': true,
          },
          'fechaVencimiento': fechaIso(
            vencimientoPorMeses(DateTime.now(), pedido['mesesVigencia'] as int),
          ),
          'estado': 'HABILITADO',
          'tipo': tipo,
        };
        final cliente = MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer token-sesion-test');
          final ruta = request.url.path;
          if (ruta == '/api/consultas') {
            final datos = jsonDecode(request.body) as Map<String, dynamic>;
            llamadasConsulta.add(datos);
            if (llamadasConsulta.length == 1) {
              return http.Response(
                jsonEncode({'detail': 'No se pudo registrar la consulta.'}),
                409,
                headers: _json,
              );
            }
            for (final pase in datos['pases'] as List) {
              pasesGuardados.add(
                paseJson(
                  pase as Map<String, dynamic>,
                  pase['especialidadId'] == 3 ? 'RENOVACION' : 'DERIVACION',
                ),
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
              headers: _json,
            );
          }
          if (ruta == '/api/consultas/realizadas') {
            return http.Response(
              jsonEncode({
                'contenido': [
                  {
                    'consultaId': 42,
                    'reservaId': 101,
                    'fecha': fechaIso(DateTime.now()),
                    'hora': '09:00:00',
                    'pacienteId': 1,
                    'nombrePaciente': 'Paciente de prueba A',
                    'cedulaPaciente': '12345678',
                    'especialidadId': 3,
                    'especialidad': 'Clínica médica',
                    'urlFotoPaciente': null,
                    'motivoConsulta': 'Dato clínico 0',
                    'diagnostico': 'Dato clínico 1',
                    'tratamientoIndicado': 'Dato clínico 2',
                    'instruccionesSeguimiento': 'Dato clínico 3',
                    'otrosDatos': 'Dato clínico 4',
                    'cantidadPases': pasesGuardados.length,
                    'admitePases': true,
                  },
                ],
                'pagina': 0,
                'tamano': 20,
                'totalElementos': 1,
              }),
              200,
              headers: _json,
            );
          }
          expect(ruta, '/api/consultas/42/pases');
          if (request.method == 'POST') {
            final datos = jsonDecode(request.body) as Map<String, dynamic>;
            llamadasPases.add(datos);
            for (final pase in datos['pases'] as List) {
              pasesGuardados.add(
                paseJson(
                  pase as Map<String, dynamic>,
                  pase['especialidadId'] == 3 ? 'RENOVACION' : 'DERIVACION',
                ),
              );
            }
            return http.Response(
              jsonEncode(pasesGuardados),
              201,
              headers: _json,
            );
          }
          return http.Response(jsonEncode(pasesGuardados), 200, headers: _json);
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
          repositorioRealizadas: ConsultasRealizadasRepositoryHttp(api),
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
        for (var i = 0; i < 5; i++) {
          final campo = find.byType(TextFormField).at(i);
          await tester.ensureVisible(campo);
          await tester.enterText(campo, 'Dato clínico $i');
        }
        await agregarPase(tester, 4);

        // El borrador (datos y pases) se conserva al salir y volver.
        await pulsar(tester, find.text('Volver a «Crear consulta»'));
        await pulsar(tester, find.text('Paciente de prueba A'));
        expect(find.text('Dato clínico 0'), findsOneWidget);
        expect(find.byKey(const ValueKey('pase-pendiente-4')), findsOneWidget);

        // Si el servidor rechaza, no se pierde nada.
        await pulsar(
          tester,
          find.widgetWithText(FilledButton, 'Confirmar y registrar consulta'),
        );
        expect(find.text('No se pudo registrar la consulta.'), findsOneWidget);
        expect(agenda.borrador(101).consultaRegistrada, isNull);
        expect(find.byKey(const ValueKey('pase-pendiente-4')), findsOneWidget);

        await pulsar(
          tester,
          find.widgetWithText(FilledButton, 'Confirmar y registrar consulta'),
        );
        expect(agenda.borrador(101).consultaRegistrada?.id, 42);
        expect(llamadasConsulta, hasLength(2));
        expect(llamadasConsulta.last['cedulaPaciente'], '12345678');
        expect(llamadasConsulta.last['idReserva'], 101);
        expect(llamadasConsulta.last['otrosDatos'], 'Dato clínico 4');
        expect(llamadasConsulta.last['pases'], [
          {'especialidadId': 4, 'mesesVigencia': 1},
        ]);
        // Registrada: al inicio del panel, con el mensaje de éxito.
        expect(router.routeInformationProvider.value.uri.path, '/medico');
        expect(
          find.text('Consulta médica #42 registrada con éxito con 1 pase.'),
          findsOneWidget,
        );
        expect(agenda.borrador(102).consultaRegistrada, isNull);
        // El aviso dice «… con 1 pase»: se cierra para contar los de abajo.
        tester
            .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();

        // «Otorgar pase»: la consulta aparece con su pase y se le agrega otro.
        await abrirOtorgarPase(tester);
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/otorgar-pase',
        );
        expect(find.textContaining('1 pase'), findsOneWidget);
        await pulsar(tester, find.text('Paciente de prueba A'));
        expect(find.text('Dato clínico 2'), findsOneWidget);
        expect(find.byKey(const ValueKey('pase-otorgado-50')), findsOneWidget);
        await agregarPase(tester, 3);
        await pulsar(
          tester,
          find.widgetWithText(FilledButton, 'Confirmar pases'),
        );
        expect(llamadasPases.single['pases'], [
          {'especialidadId': 3, 'mesesVigencia': 1},
        ]);
        expect(find.byKey(const ValueKey('pase-otorgado-51')), findsOneWidget);
        expect(find.text('Se otorgó 1 pase.'), findsOneWidget);

        await pulsar(tester, find.text('Volver a «Otorgar pase»'));
        expect(find.textContaining('2 pases'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
