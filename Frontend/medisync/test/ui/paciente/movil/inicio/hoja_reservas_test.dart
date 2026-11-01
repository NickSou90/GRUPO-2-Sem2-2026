import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/datos_demo_reservas_pasadas.dart';
import 'package:medisync/domain/models/reserva_paciente.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/inicio/hoja_reservas.dart';
import 'package:go_router/go_router.dart';

/// Reserva de prueba con fecha/hora/hora exactas del plan móvil 0.
ReservaPaciente reserva(String id, int mes, int dia, int hora, {int? numero}) =>
    ReservaPaciente(
      id: id,
      turnoId: 'turno-1',
      pacienteId: 'pac-01',
      medico: 'Dr. Orlando Fernández',
      especialidad: 'Terapia',
      consultorio: 'Consultorio 3',
      fecha: DateTime(2026, mes, dia, hora, 30),
      numero: numero ?? 1,
    );

/// Router mínimo: pantalla base que abre la hoja (como llama el portal)
/// y la vista destino del pie "Reservar orden".
GoRouter routerPrueba() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'hoja',
      builder: (context, _) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => mostrarHojaReservas(
              context,
              reservas: [reserva('MS-74921', 11, 6, 10, numero: 7)],
              reservasPasadas: const [],
            ),
            child: const Text('Abrir hoja'),
          ),
        ),
      ),
    ),
    GoRoute(
      path: RutaApp.pacienteReservarOrden.path,
      name: RutaApp.pacienteReservarOrden.name,
      builder: (_, _) => const Text('Vista Reservar orden'),
    ),
  ],
);

void main() {
  testWidgets(
    'Solapa Próximas: lista asc con las futuras y badge del estado',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: [
                reserva('MS-74922', 11, 13, 9),
                reserva('MS-74921', 11, 6, 10, numero: 7),
              ],
              reservasPasadas: const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Cabecera y solapas.
      expect(find.text('Mis reservas'), findsOneWidget);
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      // Lista asc en "Próximas" (la del plan 0).
      expect(
        find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsOneWidget,
      );
      final ordenEnArbol = tester
          .widgetList<Text>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  (widget.data ?? '').startsWith('Consultorio 3 · Orden'),
            ),
          )
          .toList();
      expect(
        ordenEnArbol.map((text) => text.data),
        [
          'Consultorio 3 · Orden MS-74921 · Número 7',
          'Consultorio 3 · Orden MS-74922 · Número 1',
        ],
      );
      // M-2: en Próximas el badge sigue siendo del estado "agendada".
      expect(find.text('CONSULTA AGENDADA'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Solapa Pasadas: historial desc por fecha (RF-10)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: const [],
              reservasPasadas: [
                reserva('MS-74170', 10, 25, 10, numero: 6),
                reserva('MS-73152', 10, 2, 9),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      final ordenEnArbol = tester
          .widgetList<Text>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  (widget.data ?? '').startsWith('Consultorio 3 · Orden'),
            ),
          )
          .toList();
      // Desc: la más reciente (10/25) primero.
      expect(
        ordenEnArbol.map((text) => text.data),
        [
          'Consultorio 3 · Orden MS-74170 · Número 6',
          'Consultorio 3 · Orden MS-73152 · Número 1',
        ],
      );
      // M-2: en Pasadas el badge cambia a "realizada" (el color verde
      // sigue en el token textoInsigniaConsulta, sin hardcodeos).
      expect(find.text('CONSULTA REALIZADA'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Estado vacío por solapa con el texto correspondiente',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: const [],
              reservasPasadas: const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Próximas vacías: texto del plan 0.
      expect(
        find.text('Todavía no tenés consultas agendadas.'),
        findsOneWidget,
      );
      // Pasadas vacías: texto propio del historial.
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();
      expect(
        find.text('No tenés consultas pasadas todavía.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Sin reservasPasadas inyectadas usa las semillas demo (3 pasadas desc)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: [reserva('MS-74921', 11, 6, 10, numero: 7)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();

      final ordenEnArbol = tester
          .widgetList<Text>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  (widget.data ?? '').contains('· Orden MS-'),
            ),
          )
          .toList();
      expect(ordenEnArbol, hasLength(3));
      // Desc: MS-74170 (hace 7 días) → MS-73152 (30) → MS-72980 (60); cada
      // una con su consultorio de demo.
      expect(
        ordenEnArbol.map((text) => text.data),
        [
          'Consultorio 3 · Orden MS-74170 · Número 6',
          'Consultorio 2 · Orden MS-73152 · Número 2',
          'Consultorio 5 · Orden MS-72980 · Número 3',
        ],
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'El pie "Reservar orden" sigue navegando (regresión del plan 0)',
    (tester) async {
      final router = routerPrueba();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      // Pantalla base con acceso a la hoja (como el portal llama hoy).
      await tester.tap(find.text('Abrir hoja'));
      await tester.pumpAndSettle();
      // Solapas presentes en la hoja.
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      await tester.tap(find.text('Reservar orden'));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservarOrden.path,
      );
      expect(find.text('Mis reservas'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Solapas no se desbordan a 320px, con la hoja llena',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: [
                reserva('MS-74922', 11, 13, 9),
                reserva('MS-74921', 11, 6, 10, numero: 7),
              ],
              reservasPasadas: reservasDemoPasadas(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Pasadas'), findsOneWidget);
      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Semillas demo pasadas: orden desc y solo del paciente demo',
    (tester) async {
      final relojFijo = DateTime(2026, 11, 1, 8);
      final pasadas = reservasDemoPasadas(ahora: () => relojFijo);

      expect(pasadas, hasLength(3));
      // Desc por fecha.
      for (final (indice, pasada) in pasadas.indexed) {
        expect(pasada.fecha.isBefore(relojFijo), isTrue);
        if (indice > 0) {
          expect(
            pasada.fecha.isBefore(pasadas[indice - 1].fecha),
            isTrue,
          );
        }
        expect(pasada.pacienteId, 'pac-01');
      }
      expect(pasadas.first.id, 'MS-74170');
      // Todas son confirmadas (el estado del modelo).
      expect(
        pasadas.every(
          (pasada) => pasada.estado == EstadoReservaPaciente.confirmada,
        ),
        isTrue,
      );
    },
  );
}
