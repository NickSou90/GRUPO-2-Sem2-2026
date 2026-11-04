import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/inicio/hoja_reservas.dart';
import 'package:medisync/ui/paciente/movil/presentacion_reserva.dart';
import 'package:go_router/go_router.dart';

/// Reserva de prueba con fecha/hora exactas del plan móvil 0, presentada
/// con el helper M1.2 (`VistaReserva`): los NOMBRES no son de dominio — se
/// resuelven por el contexto del turno (`TurnoReservable`).
final contextoTerapia = [
  const TurnoReservable(
    id: 1,
    medicoId: 1,
    especialidadId: 1,
    consultorioId: 3,
    diaSemana: DiaSemana.MIERCOLES,
    horaInicio: '09:00:00',
    horaFin: '12:00:00',
    estado: EstadoTurno.HABILITADO,
    capacidadMaxima: 12,
    nombreMedico: 'Dr. Orlando Fernández',
    nombreEspecialidad: 'Terapia',
    nombreConsultorio: 'Consultorio 3',
  ),
];

VistaReserva reserva(int id, int mes, int dia, int hora, {int? numero}) =>
    VistaReserva(
      Reserva(
        id: id,
        turnoId: 1,
        fecha: DateTime(2026, mes, dia, hora, 30),
        numeroEnTurno: numero ?? 1,
        estado: EstadoReserva.RESERVADO,
        medicoId: 1,
        especialidadId: 1,
        pacienteId: 1,
      ),
      turnos: contextoTerapia,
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
              reservas: [reserva(74921, 11, 6, 10, numero: 7)],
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
                reserva(74922, 11, 13, 9),
                reserva(74921, 11, 6, 10, numero: 7),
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
                reserva(74170, 10, 25, 10, numero: 6),
                reserva(73152, 10, 2, 9),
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
    'Sin reservasPasadas inyectadas el default es la lista del VM (vacía)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: HojaReservas(
              reservas: [reserva(74921, 11, 6, 10, numero: 7)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pasadas'));
      await tester.pumpAndSettle();
      // M1.4 (plan Móvil 4): el historial vie el VM del portal
      // (obtenerReservasPaciente, RF-10) — sin inyección NO hay semillas
      // demo de pasadas: estado vacío con el texto del mockup.
      expect(
        find.text('No tenés consultas pasadas todavía.'),
        findsOneWidget,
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
                reserva(74922, 11, 13, 9),
                reserva(74921, 11, 6, 10, numero: 7),
              ],
              reservasPasadas: [
                reserva(74170, 10, 25, 10, numero: 6),
              ],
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

  test(
    'Historial del mock unificado (RF-10): pasadas desc y del paciente demo',
    () async {
      // El mismo reloj fijo del resto de la suite del CU 2.2.
      final repo = ReservaRepoMock(ahora: () => DateTime(2026, 10, 26, 8));
      final historial =
          (await repo.obtenerReservasPaciente('pac-01')).toList();

      expect(historial, hasLength(5));
      // Recientes primero (orden default del backend): próximas arriba…
      expect(
        historial.map((reserva) => reserva.id),
        [74922, 74921, 74170, 73152, 72980],
      );
      // …y las PASADAS (hace 7/30/60 días relativas al reloj) en desc:
      // 74170 (hace 7) → 73152 (hace 30) → 72980 (hace 60).
      final pasadas = historial.skip(2).toList();
      expect(pasadas[0].fecha.isBefore(DateTime(2026, 10, 26)), isTrue);
      expect(pasadas[1].fecha.isBefore(pasadas[0].fecha), isTrue);
      expect(pasadas.map((reserva) => reserva.estado).every(
            (estado) => estado == EstadoReserva.RESERVADO,
          ),
          isTrue);
    },
  );
}
