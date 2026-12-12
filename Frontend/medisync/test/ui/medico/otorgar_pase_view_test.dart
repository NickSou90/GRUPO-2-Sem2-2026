import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/pase_consulta.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';
import 'package:medisync/ui/medico/otorgar_pase/pases_consulta_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

import '../../routing/flujo_consulta_medica_test.dart'
    show agendaDePrueba, pulsar;

ConsultaRealizada consultaDePrueba({
  int id = 42,
  String paciente = 'Paciente de prueba A',
  String cedula = '12345678',
  DateTime? fecha,
  int pases = 0,
  bool admitePases = true,
}) => ConsultaRealizada(
  admitePases: admitePases,
  consultaId: id,
  reservaId: id + 100,
  fecha: fecha ?? DateTime(2026, 11, 2),
  hora: '09:30',
  pacienteId: 7,
  nombrePaciente: paciente,
  cedulaPaciente: cedula,
  especialidadId: 3,
  especialidad: 'Clínica médica',
  urlFotoPaciente: null,
  motivo: 'Dolor de cabeza',
  diagnostico: 'Migraña',
  tratamiento: 'Reposo',
  seguimiento: 'Control en 15 días',
  otrosDatos: null,
  cantidadPases: pases,
);

/// Devuelve [paginas] en orden y registra cada pedido.
class _RealizadasFalsas implements ConsultasRealizadasRepository {
  _RealizadasFalsas(this.paginas);

  final List<List<ConsultaRealizada>> paginas;
  final pedidos =
      <
        ({
          String? paciente,
          DateTime? fecha,
          OrdenConsultasRealizadas orden,
          bool ascendente,
          int pagina,
        })
      >[];
  Object? error;

  @override
  Future<PaginaConsultasRealizadas> listar({
    String? paciente,
    DateTime? fecha,
    OrdenConsultasRealizadas orden = OrdenConsultasRealizadas.fecha,
    bool ascendente = false,
    int pagina = 0,
  }) async {
    pedidos.add((
      paciente: paciente,
      fecha: fecha,
      orden: orden,
      ascendente: ascendente,
      pagina: pagina,
    ));
    final falla = error;
    if (falla != null) {
      error = null;
      throw falla;
    }
    final consultas = pagina < paginas.length
        ? paginas[pagina]
        : const <ConsultaRealizada>[];
    return (
      consultas: consultas,
      total: paginas.fold<int>(0, (suma, p) => suma + p.length),
    );
  }
}

Future<void> abrirOtorgarPase(WidgetTester tester) async {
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
}

Map<String, Object?> paseJson(int id, int especialidad, String tipo) => {
  'id': id,
  'especialidad': {
    'id': especialidad,
    'nombre': especialidad == 3 ? 'Clínica médica' : 'Neurología',
    'descripcion': null,
    'requierePase': true,
  },
  'fechaVencimiento': '2026-12-31',
  'estado': 'HABILITADO',
  'tipo': tipo,
};

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'Otorgar pase lista las consultas y agrega pases a la elegida en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final pedidosPases = <Map<String, dynamic>>[];
        final cliente = MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer token-test');
          expect(request.url.path, '/api/consultas/42/pases');
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode([paseJson(8, 4, 'DERIVACION')]),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          expect(request.method, 'POST');
          pedidosPases.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(
            jsonEncode([
              paseJson(8, 4, 'DERIVACION'),
              paseJson(9, 3, 'RENOVACION'),
            ]),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });
        addTearDown(cliente.close);
        final realizadas = _RealizadasFalsas([
          [
            consultaDePrueba(pases: 1),
            consultaDePrueba(
              id: 43,
              paciente: 'Paciente de prueba B',
              cedula: '87654321',
              fecha: DateTime(2026, 10, 30),
            ),
          ],
        ]);
        final agenda = AgendaMedica(
          especialidades: agendaDePrueba().especialidades,
          repositorioRealizadas: realizadas,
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

        await abrirOtorgarPase(tester);
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/otorgar-pase',
        );
        expect(
          tester.widget<NavbarMedico>(find.byType(NavbarMedico)).seccionActual,
          SeccionMedico.otorgarPase,
        );
        expect(find.byType(OtorgarPaseView), findsOneWidget);
        expect(find.text('2 consultas'), findsOneWidget);
        expect(find.textContaining('1 pase'), findsOneWidget);
        expect(find.textContaining('Sin pases'), findsOneWidget);

        await pulsar(tester, find.text('Paciente de prueba A'));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/otorgar-pase/42',
        );
        expect(find.byType(PasesConsultaView), findsOneWidget);
        expect(
          tester.widget<NavbarMedico>(find.byType(NavbarMedico)).seccionActual,
          SeccionMedico.otorgarPase,
        );
        // Los datos de la consulta se ven pero no se editan.
        expect(find.text('Migraña'), findsOneWidget);
        expect(find.byType(TextFormField), findsNothing);
        // El pase que ya tenía.
        expect(find.byKey(const ValueKey('pase-otorgado-8')), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Confirmar pases'),
              )
              .onPressed,
          isNull,
        );

        // Renovación de la especialidad de la consulta.
        await pulsar(tester, find.byKey(const Key('agregar-pase')));
        await pulsar(tester, find.byKey(const ValueKey('pase-especialidad-3')));
        expect(
          find.text('Clínica médica · Renovación de especialidad'),
          findsOneWidget,
        );
        await pulsar(tester, find.byKey(const Key('pase-agregar')));
        await tester.enterText(find.byKey(const Key('pase-meses')), '6');
        await pulsar(tester, find.byKey(const Key('pase-confirmar-vigencia')));
        expect(find.byKey(const ValueKey('pase-pendiente-3')), findsOneWidget);
        expect(pedidosPases, isEmpty);

        await pulsar(
          tester,
          find.widgetWithText(FilledButton, 'Confirmar pases'),
        );
        expect(pedidosPases, hasLength(1));
        expect(
          [
            for (final p in pedidosPases.single['pases'] as List)
              p['especialidadId'],
          ],
          [3],
        );
        expect(
          (pedidosPases.single['pases'] as List).single['mesesVigencia'],
          6,
        );
        expect(find.text('Se otorgó 1 pase.'), findsOneWidget);
        expect(find.byKey(const ValueKey('pase-otorgado-9')), findsOneWidget);
        expect(find.byKey(const ValueKey('pase-pendiente-3')), findsNothing);
        expect(agenda.buscarRealizada(42)?.cantidadPases, 2);

        await pulsar(tester, find.text('Volver a «Otorgar pase»'));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/medico/otorgar-pase',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Filtra por paciente y por fecha, y conserva el filtro al volver',
    (tester) async {
      final realizadas = _RealizadasFalsas([
        [consultaDePrueba()],
      ]);
      final agenda = AgendaMedica(repositorioRealizadas: realizadas);
      addTearDown(agenda.seleccion.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.medicoOtorgarPase.path,
        agendaMedica: agenda,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(realizadas.pedidos.single.paciente, '');

      await tester.enterText(
        find.byKey(const Key('otorgar-pase-buscar')),
        'ana',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(realizadas.pedidos.last.paciente, 'ana');
      expect(realizadas.pedidos.last.fecha, isNull);

      await pulsar(tester, find.byKey(const Key('otorgar-pase-fecha')));
      await pulsar(tester, find.text('OK'));
      final hoy = DateUtils.dateOnly(DateTime.now());
      expect(realizadas.pedidos.last.fecha, hoy);
      expect(realizadas.pedidos.last.paciente, 'ana');
      expect(
        find.text('Fecha: ${DateUtilsAgenda.fechaCorta(hoy)}'),
        findsOneWidget,
      );

      // Al volver del detalle la búsqueda sigue puesta.
      await pulsar(tester, find.text('Paciente de prueba A'));
      await pulsar(tester, find.text('Volver a «Otorgar pase»'));
      expect(find.widgetWithText(TextField, 'ana'), findsOneWidget);
      expect(realizadas.pedidos.last.paciente, 'ana');
      expect(realizadas.pedidos.last.fecha, hoy);

      await pulsar(tester, find.byKey(const Key('otorgar-pase-quitar-fecha')));
      expect(realizadas.pedidos.last.fecha, isNull);
      expect(find.text('Filtrar por fecha'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Ordena por paciente o por fecha y pide el orden al servidor', (
    tester,
  ) async {
    final realizadas = _RealizadasFalsas([
      [
        consultaDePrueba(),
        consultaDePrueba(
          id: 43,
          paciente: 'Paciente de prueba B',
          fecha: DateTime(2026, 10, 30),
        ),
      ],
    ]);
    final agenda = AgendaMedica();
    addTearDown(agenda.seleccion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: SingleChildScrollView(
            child: OtorgarPaseView(
              agenda: agenda,
              repositorio: realizadas,
              onSeleccionar: (_) {},
              hoy: DateTime(2026, 11, 2),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Por defecto: por fecha, de la más reciente a la más vieja, agrupadas por día.
    expect(realizadas.pedidos.last.orden, OrdenConsultasRealizadas.fecha);
    expect(realizadas.pedidos.last.ascendente, isFalse);
    expect(find.textContaining('Hoy ·'), findsOneWidget);

    await pulsar(tester, find.byKey(const ValueKey('otorgar-pase-orden-campo')));
    await pulsar(tester, find.text('Paciente').last);
    expect(realizadas.pedidos.last.orden, OrdenConsultasRealizadas.paciente);
    expect(agenda.ordenRealizadas, OrdenConsultasRealizadas.paciente);
    // Sin grupos por día: la fecha va en cada fila, junto a la hora.
    expect(find.textContaining(RegExp(r'^Hoy · ')), findsNothing);
    expect(find.textContaining(RegExp(r'· Hoy · .* · 09:30')), findsOneWidget);

    await pulsar(
      tester,
      find.byKey(const ValueKey('otorgar-pase-orden-direccion')),
    );
    await pulsar(tester, find.text('Ascendente').last);
    expect(realizadas.pedidos.last.ascendente, isTrue);
    expect(realizadas.pedidos.last.orden, OrdenConsultasRealizadas.paciente);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pide la página siguiente con «Ver más consultas»', (
    tester,
  ) async {
    final realizadas = _RealizadasFalsas([
      [consultaDePrueba()],
      [consultaDePrueba(id: 43, paciente: 'Paciente de prueba B')],
    ]);
    final agenda = AgendaMedica();
    addTearDown(agenda.seleccion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: OtorgarPaseView(
            agenda: agenda,
            repositorio: realizadas,
            onSeleccionar: (_) {},
            hoy: DateTime(2026, 11, 2),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 consultas'), findsOneWidget);
    expect(find.text('Paciente de prueba B'), findsNothing);
    expect(find.textContaining('Hoy ·'), findsOneWidget);

    await pulsar(tester, find.byKey(const Key('otorgar-pase-cargar-mas')));
    expect(realizadas.pedidos.last.pagina, 1);
    expect(find.text('Paciente de prueba B'), findsOneWidget);
    expect(find.byKey(const Key('otorgar-pase-cargar-mas')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sin consultas, sin coincidencias y error con reintento', (
    tester,
  ) async {
    final realizadas = _RealizadasFalsas([[]])
      ..error = const ErrorServidor('Servicio no disponible.', 503);
    final agenda = AgendaMedica();
    addTearDown(agenda.seleccion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: OtorgarPaseView(
            agenda: agenda,
            repositorio: realizadas,
            onSeleccionar: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Servicio no disponible.'), findsOneWidget);

    await pulsar(tester, find.byKey(const Key('otorgar-pase-reintentar')));
    expect(find.text(OtorgarPaseView.textoVacio), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otorgar-pase-buscar')), 'zz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(OtorgarPaseView.textoSinCoincidencias), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Una consulta de hace más de 7 días muestra sus pases pero no admite más',
    (tester) async {
      final vieja = consultaDePrueba(pases: 1, admitePases: false);
      final agenda = AgendaMedica()..realizadas = [vieja];
      addTearDown(agenda.seleccion.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: OtorgarPaseView(
              agenda: agenda,
              repositorio: _RealizadasFalsas([
                [vieja],
              ]),
              onSeleccionar: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Fuera de plazo para pases'), findsOneWidget);

      final cliente = MockClient(
        (request) async => http.Response(
          jsonEncode([paseJson(8, 4, 'DERIVACION')]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      addTearDown(cliente.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: PasesConsultaView(
              consulta: vieja,
              repositorio: PaseRepositoryHttp(
                ApiClient(
                  tokenProvider: const TokenProviderFijo('t'),
                  cliente: cliente,
                ),
              ),
              onVolver: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pase-otorgado-8')), findsOneWidget);
      expect(find.byKey(const Key('agregar-pase')), findsNothing);
      expect(find.byKey(const Key('confirmar-pases')), findsNothing);
      expect(find.textContaining('Pasaron más de 7 días'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Una consulta que no está en la lista vuelve a Otorgar pase', (
    tester,
  ) async {
    final agenda = AgendaMedica(repositorioRealizadas: _RealizadasFalsas([[]]));
    addTearDown(agenda.seleccion.dispose);
    final router = crearAppRouter(
      ubicacionInicial: '/medico/otorgar-pase/999',
      agendaMedica: agenda,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.medicoOtorgarPase.path,
    );
    expect(find.byType(PasesConsultaView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'El detalle muestra el error del servidor y conserva los pases sin confirmar',
    (tester) async {
      var llamadasPases = 0;
      final cliente = MockClient((request) async {
        if (request.url.path == '/api/especialidades') {
          return http.Response(
            jsonEncode({
              'contenido': [
                {
                  'id': 4,
                  'nombre': 'Neurología',
                  'descripcion': '',
                  'requierePase': true,
                },
              ],
              'pagina': 0,
              'totalElementos': 1,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        expect(request.url.path, '/api/consultas/42/pases');
        if (request.method == 'GET') {
          llamadasPases++;
          return llamadasPases == 1
              ? http.Response(
                  jsonEncode({'detail': 'Sin conexión.'}),
                  500,
                  headers: {'content-type': 'application/json; charset=utf-8'},
                )
              : http.Response('[]', 200);
        }
        return http.Response(
          jsonEncode({
            'detail': 'La vigencia del pase debe ser de 1 a 12 meses.',
          }),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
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
            body: PasesConsultaView(
              consulta: consultaDePrueba(),
              repositorio: PaseRepositoryHttp(api),
              repositorioEspecialidades: EspecialidadRepositoryHttp(api),
              onVolver: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión.'), findsOneWidget);
      await pulsar(tester, find.byKey(const Key('pases-consulta-reintentar')));
      expect(find.text('La consulta no tiene pases.'), findsNothing);
      expect(find.byKey(const Key('agregar-pase')), findsOneWidget);

      await pulsar(tester, find.byKey(const Key('agregar-pase')));
      await pulsar(tester, find.byKey(const ValueKey('pase-especialidad-4')));
      await pulsar(tester, find.byKey(const Key('pase-agregar')));
      await pulsar(tester, find.byKey(const Key('pase-meses-mas')));
      await pulsar(tester, find.byKey(const Key('pase-confirmar-vigencia')));
      await pulsar(
        tester,
        find.widgetWithText(FilledButton, 'Confirmar pases'),
      );
      expect(
        find.text('La vigencia del pase debe ser de 1 a 12 meses.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('pase-pendiente-4')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
