import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/historia_clinica_medico_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/antecedentes_paciente.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/historia_clinica/historia_clinica_paciente_view.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};

class _HistoriaConFallas implements HistoriaClinicaMedicoRepository {
  _HistoriaConFallas({required this.consultas, this.fallasListado = 0});

  final List<ConsultaClinica> consultas;
  int fallasListado;

  @override
  Future<List<ConsultaClinica>> consultasDelPaciente(int pacienteId) async {
    if (fallasListado > 0) {
      fallasListado--;
      throw const ErrorSesion(
        'Solo puede consultar la historia clínica de sus pacientes.',
        403,
      );
    }
    return consultas;
  }

  @override
  Future<ConsultaClinica> detalle(String consultaId) async =>
      throw const ErrorNoEncontrado('La consulta no existe.', 404);

  @override
  Future<AntecedentesPaciente> antecedentes(int pacienteId) async =>
      const AntecedentesPaciente(
        enfermedades: ['Asma', 'Diabetes tipo 2'],
        alergias: ['Penicilina'],
      );
}

Future<void> _montar(
  WidgetTester tester,
  HistoriaClinicaMedicoRepository repo,
) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      body: HistoriaClinicaPacienteView(
        pacienteId: 7,
        nombrePaciente: 'Ana Pérez',
        cedulaPaciente: '12345678',
        repositorio: repo,
        onVolver: () {},
      ),
    ),
  ),
);

void main() {
  testWidgets('Muestra el error del backend y permite reintentar', (
    tester,
  ) async {
    final repo = _HistoriaConFallas(consultas: const [], fallasListado: 1);
    await _montar(tester, repo);
    await tester.pumpAndSettle();
    expect(
      find.text('Solo puede consultar la historia clínica de sus pacientes.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('historia-medico-reintentar')));
    await tester.pumpAndSettle();
    expect(find.text(HistoriaClinicaPacienteView.textoVacio), findsOneWidget);
    expect(find.text('Ana Pérez'), findsOneWidget);
  });

  testWidgets('Si el detalle falla lo informa sin romper la lista', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _HistoriaConFallas(
      consultas: [
        ConsultaClinica(
          id: '5',
          pacienteId: '7',
          medico: 'Luis Gómez',
          especialidad: 'Cardiología',
          fecha: DateTime(2026, 11, 2),
          diagnostico: 'Hipertensión',
          traeHora: false,
        ),
      ],
    );
    await _montar(tester, repo);
    await tester.pumpAndSettle();
    expect(find.text('1 consulta'), findsOneWidget);
    expect(find.text('2/11/2026 · Cardiología'), findsOneWidget);

    await tester.tap(find.text('2/11/2026 · Cardiología'));
    await tester.pumpAndSettle();
    expect(find.text('La consulta no existe.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'Muestra las enfermedades y alergias, sin editarlas, en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await _montar(tester, _HistoriaConFallas(consultas: const []));
        await tester.pumpAndSettle();

        // Foto (o iniciales) del paciente junto a su nombre.
        expect(
          find.byKey(const Key('avatar-paciente-historia')),
          findsOneWidget,
        );
        expect(find.text('AP'), findsOneWidget);
        expect(find.text('Enfermedades'), findsOneWidget);
        expect(find.text('Asma'), findsOneWidget);
        expect(find.text('Diabetes tipo 2'), findsOneWidget);
        expect(find.text('Alergias'), findsOneWidget);
        expect(find.text('Penicilina'), findsOneWidget);
        // Solo lectura: sin campo para agregar ni botón para quitar.
        expect(find.byType(TextField), findsNothing);
        expect(find.byTooltip('Quitar'), findsNothing);
        // En pantalla ancha van a la izquierda de la historia.
        final izquierda = tester.getTopLeft(find.text('Enfermedades')).dx;
        final historia = tester
            .getTopLeft(find.text(HistoriaClinicaPacienteView.textoVacio))
            .dx;
        if (ancho >= AppTheme.anchoHistoriaDosColumnas) {
          expect(izquierda, lessThan(historia));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('El repo HTTP pide las enfermedades y alergias del paciente', () async {
    final cliente = MockClient((request) async {
      expect(
        request.url.path,
        '/api/historia-clinica/pacientes/42/antecedentes',
      );
      return http.Response(
        jsonEncode({
          'enfermedades': ['Asma'],
          'alergias': ['Penicilina', 'Polen'],
        }),
        200,
        headers: _json,
      );
    });
    addTearDown(cliente.close);
    final repo = HistoriaClinicaMedicoRepositoryHttp(
      ApiClient(tokenProvider: const TokenProviderFijo('t'), cliente: cliente),
    );

    final antecedentes = await repo.antecedentes(42);

    expect(antecedentes.enfermedades, ['Asma']);
    expect(antecedentes.alergias, ['Penicilina', 'Polen']);
  });

  test('El repo HTTP recorre todas las páginas de la historia', () async {
    final pedidos = <Uri>[];
    final cliente = MockClient((request) async {
      pedidos.add(request.url);
      if (request.url.path == '/api/consultas/5') {
        return http.Response(
          jsonEncode({
            'id': 5,
            'reservaId': 73,
            'fecha': '2026-11-02',
            'medico': {'id': 9, 'nombre': 'Luis', 'apellido': 'Gómez'},
            'especialidad': {'id': 3, 'nombre': 'Cardiología'},
            'motivoConsulta': 'Dolor',
            'diagnostico': 'Hipertensión',
            'tratamientoIndicado': 'Reposo',
            'instruccionesSeguimiento': 'Control',
          }),
          200,
          headers: _json,
        );
      }
      final pagina = int.parse(request.url.queryParameters['pagina']!);
      return http.Response(
        jsonEncode({
          'contenido': [
            {
              'id': 5 + pagina,
              'fecha': '2026-11-0${2 - pagina}',
              'nombreMedico': 'Luis Gómez',
              'especialidad': 'Cardiología',
              'diagnostico': 'D$pagina',
            },
          ],
          'pagina': pagina,
          'tamano': 1,
          'totalElementos': 2,
        }),
        200,
        headers: _json,
      );
    });
    addTearDown(cliente.close);
    final repo = HistoriaClinicaMedicoRepositoryHttp(
      ApiClient(tokenProvider: const TokenProviderFijo('t'), cliente: cliente),
    );

    final consultas = await repo.consultasDelPaciente(42);
    final detalle = await repo.detalle('5');

    expect(consultas, hasLength(2));
    expect(pedidos.first.path, '/api/historia-clinica/pacientes/42');
    expect(pedidos.first.queryParameters['orden'], 'DESC');
    expect(pedidos[1].queryParameters['pagina'], '1');
    expect(consultas.first.medico, 'Luis Gómez');
    expect(detalle.tratamiento, 'Reposo');
  });
}
