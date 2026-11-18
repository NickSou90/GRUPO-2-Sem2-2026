import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/agenda_medica_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/crear_consulta/crear_consulta_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

class _Fake implements ReservasParaConsultaRepository {
  _Fake(this.reservas);

  List<ReservaOrden> reservas;
  ApiError? falla;
  int lecturas = 0;

  @override
  Future<List<ReservaOrden>> listar() async {
    lecturas++;
    if (falla case final error?) throw error;
    return reservas;
  }
}

ReservaOrden _reserva(int id, DateTime fecha, String paciente, String ci) =>
    ReservaOrden(
      id: id,
      turnoId: 10,
      fecha: fecha,
      numero: id,
      hora: '09:00',
      paciente: paciente,
      cedulaPaciente: ci,
      especialidad: 'Cardiología',
      consultorio: 'Consultorio 3',
      estado: 'EMITIDO',
    );

final _hoy = DateTime(2026, 11, 18);

Future<AgendaMedica> _montar(
  WidgetTester tester,
  _Fake repo, {
  ValueChanged<ReservaOrden>? onSeleccionar,
  double ancho = 1000,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final agenda = AgendaMedica();
  addTearDown(agenda.seleccion.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: CrearConsultaView(
          agenda: agenda,
          repositorio: repo,
          onSeleccionar: onSeleccionar ?? (_) {},
          hoy: _hoy,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return agenda;
}

void main() {
  testWidgets(
    'Lista las reservas emitidas agrupadas por día y elige al paciente',
    (tester) async {
      ReservaOrden? elegida;
      final agenda = await _montar(
        tester,
        _Fake([
          _reserva(1, _hoy, 'Ana Pérez', '1.234.567-8'),
          _reserva(
            2,
            _hoy.subtract(const Duration(days: 1)),
            'Luis Gómez',
            '87654321',
          ),
          _reserva(3, DateTime(2026, 11, 10), 'Marta Ruiz', '11112222'),
        ]),
        onSeleccionar: (r) => elegida = r,
      );

      expect(find.text(CrearConsultaView.titulo), findsOneWidget);
      expect(find.text('3 reservas pendientes'), findsOneWidget);
      expect(find.text('Hoy · Miércoles 18/11/2026'), findsOneWidget);
      expect(find.text('Ayer · Martes 17/11/2026'), findsOneWidget);
      expect(find.text('Martes 10/11/2026'), findsOneWidget);
      expect(
        find.textContaining('CI 1.234.567-8 · 09:00 · Número 1'),
        findsOneWidget,
      );
      // La lista queda en la agenda para la ruta del formulario.
      expect(agenda.buscarParaConsulta(2)?.paciente, 'Luis Gómez');

      await tester.tap(find.text('Luis Gómez'));
      expect(elegida?.id, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Busca por nombre o por cédula (sin puntos ni guion)', (
    tester,
  ) async {
    await _montar(
      tester,
      _Fake([
        _reserva(1, _hoy, 'Ana Pérez', '1.234.567-8'),
        _reserva(2, _hoy, 'Luis Gómez', '87654321'),
      ]),
    );

    await tester.enterText(
      find.byKey(const Key('crear-consulta-buscar')),
      'luis',
    );
    await tester.pump();
    expect(find.text('Luis Gómez'), findsOneWidget);
    expect(find.text('Ana Pérez'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('crear-consulta-buscar')),
      '12345678',
    );
    await tester.pump();
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Luis Gómez'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('crear-consulta-buscar')),
      'nadie',
    );
    await tester.pump();
    expect(find.text(CrearConsultaView.textoSinCoincidencias), findsOneWidget);
  });

  testWidgets('Sin reservas pendientes muestra el estado vacío', (
    tester,
  ) async {
    await _montar(tester, _Fake([]));
    expect(find.text(CrearConsultaView.textoVacio), findsOneWidget);
  });

  testWidgets('Error: mensaje y «Reintentar» vuelve a pedir', (tester) async {
    final repo = _Fake([_reserva(1, _hoy, 'Ana Pérez', '12345678')])
      ..falla = const ErrorConexion();
    await _montar(tester, repo);
    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);

    repo.falla = null;
    await tester.tap(find.byKey(const Key('crear-consulta-reintentar')));
    await tester.pumpAndSettle();
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(repo.lecturas, 2);
  });

  testWidgets('Entra sin desbordar en 320px', (tester) async {
    await _montar(
      tester,
      _Fake([
        _reserva(1, _hoy, 'Paciente con un nombre bastante largo', '12345678'),
      ]),
      ancho: 320,
    );
    expect(tester.takeException(), isNull);
  });

  test('El repo HTTP lee GET /api/consultas/pendientes', () async {
    final cliente = MockClient((request) async {
      expect(request.url.path, '/api/consultas/pendientes');
      return http.Response(
        jsonEncode([
          {
            'reservaId': 73,
            'turnoId': 11,
            'fecha': '2026-11-02',
            'hora': '09:30:00',
            'numeroEnTurno': 4,
            'pacienteId': 42,
            'nombrePaciente': 'Ana Pérez',
            'cedulaPaciente': '12345678',
            'especialidadId': 2,
            'especialidad': 'Cardiología',
            'consultorio': 'Consultorio 3',
            'urlFotoPaciente': null,
          },
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(cliente.close);
    final repo = ReservasParaConsultaRepositoryHttp(
      ApiClient(tokenProvider: const TokenProviderFijo('t'), cliente: cliente),
    );

    final reservas = await repo.listar();

    expect(reservas, hasLength(1));
    final reserva = reservas.single;
    expect(reserva.id, 73);
    expect(reserva.especialidadId, 2);
    expect(reserva.turnoId, 11);
    expect(reserva.fecha, DateTime(2026, 11, 2));
    expect(reserva.hora, '09:30');
    expect(reserva.numero, 4);
    expect(reserva.paciente, 'Ana Pérez');
    expect(reserva.cedulaPaciente, '12345678');
    expect(reserva.especialidad, 'Cardiología');
    expect(reserva.consultorio, 'Consultorio 3');
    expect(reserva.emitida, isTrue);
  });
}
