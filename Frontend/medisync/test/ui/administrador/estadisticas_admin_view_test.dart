import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/estadisticas_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/estadisticas_porcentajes.dart';
import 'package:medisync/domain/models/reserva_por_mes.dart';
import 'package:medisync/ui/administrador/estadisticas/estadisticas_admin_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _EstadisticasRepositoryFake implements EstadisticasRepository {
  _EstadisticasRepositoryFake({this.fallarPorcentajes = false});

  final bool fallarPorcentajes;
  final periodos = <({DateTime desde, DateTime hasta})>[];
  final periodosPorcentajes = <({DateTime desde, DateTime hasta})>[];

  @override
  Future<ReservasCanceladas> reservasCanceladas({
    required DateTime desde,
    required DateTime hasta,
  }) async {
    if (fallarPorcentajes) throw const ErrorServidor('Servidor caído.');
    periodosPorcentajes.add((desde: desde, hasta: hasta));
    return const ReservasCanceladas(totalReservas: 20, canceladas: 5);
  }

  @override
  Future<OcupacionCupos> ocupacionCupos({
    required DateTime desde,
    required DateTime hasta,
  }) async => const OcupacionCupos(cuposOfrecidos: 200, cuposReservados: 50);

  @override
  Future<UsoCanales> usoCanales() async => const UsoCanales(
    totalPacientes: 8,
    soloWeb: 2,
    soloMovil: 1,
    ambas: 4,
    ninguna: 1,
  );

  @override
  Future<List<ReservaPorMes>> reservasPorPeriodo({
    required DateTime desde,
    required DateTime hasta,
  }) async {
    periodos.add((desde: desde, hasta: hasta));
    final resultados = <ReservaPorMes>[];
    for (
      var fecha = DateTime(desde.year, desde.month);
      !fecha.isAfter(DateTime(hasta.year, hasta.month));
      fecha = DateTime(fecha.year, fecha.month + 1)
    ) {
      resultados.add(
        ReservaPorMes(
          anio: fecha.year,
          mes: fecha.month,
          cantidadReservas: fecha.month,
        ),
      );
    }
    return resultados;
  }
}

void main() {
  Future<void> seleccionar(
    WidgetTester tester,
    String clave,
    String opcion,
  ) async {
    await tester.tap(find.byKey(ValueKey(clave)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcion).last);
    await tester.pumpAndSettle();
  }

  testWidgets('Muestra reservas del período y permite consultar un mes', (
    tester,
  ) async {
    final repositorio = _EstadisticasRepositoryFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: EstadisticasAdminView(
            repositorio: repositorio,
            fechaInicial: DateTime(2026, 3),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repositorio.periodos, [
      (desde: DateTime(2026, 1), hasta: DateTime(2026, 3)),
    ]);
    expect(find.text('Enero 2026'), findsOneWidget);
    expect(find.text('Febrero 2026'), findsOneWidget);
    expect(find.text('Marzo 2026'), findsOneWidget);
    expect(find.text('Reservas en el período'), findsOneWidget);

    await seleccionar(tester, 'estadisticas-inicio-mes', 'Marzo');
    expect(repositorio.periodos.last, (
      desde: DateTime(2026, 3),
      hasta: DateTime(2026, 3),
    ));
    expect(find.text('Marzo 2026'), findsNWidgets(2));
    expect(find.text('Enero 2026'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  Future<void> mostrar(
    WidgetTester tester,
    EstadisticasRepository repositorio,
  ) async {
    tester.view.physicalSize = const Size(1400, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: EstadisticasAdminView(
            repositorio: repositorio,
            fechaInicial: DateTime(2026, 3),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Muestra los tres gráficos de porcentajes del período', (
    tester,
  ) async {
    final repositorio = _EstadisticasRepositoryFake();
    await mostrar(tester, repositorio);

    // del primer día del mes inicial al último día del mes final
    expect(repositorio.periodosPorcentajes.last, (
      desde: DateTime(2026, 1, 1),
      hasta: DateTime(2026, 3, 31),
    ));
    expect(
      find.byKey(const ValueKey('torta-reservas-canceladas')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('torta-ocupacion-cupos')), findsOneWidget);
    expect(find.byKey(const ValueKey('torta-uso-canales')), findsOneWidget);
    // canceladas 5 de 20, cupos 50 de 200, ambas 4 de 8; sin porcentaje central
    expect(find.text('Reservas'), findsOneWidget);
    expect(find.text('Cupos'), findsOneWidget);
    expect(find.text('Plataformas usadas por pacientes'), findsOneWidget);
    expect(find.text('25 %'), findsNothing);
    expect(find.text('5 · 25 %'), findsOneWidget);
    expect(find.text('50 · 25 %'), findsOneWidget);
    expect(find.text('4 · 50 %'), findsOneWidget);
    expect(find.text('No usan'), findsOneWidget);
    expect(find.text('2 · 25 %'), findsOneWidget);
    expect(find.text('1 · 12,5 %'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    await seleccionar(tester, 'estadisticas-fin-mes', 'Febrero');
    expect(repositorio.periodosPorcentajes.last, (
      desde: DateTime(2026, 1, 1),
      hasta: DateTime(2026, 2, 28),
    ));
  });

  testWidgets(
    'Si fallan los porcentajes avisa sin ocultar las reservas por mes',
    (tester) async {
      await mostrar(
        tester,
        _EstadisticasRepositoryFake(fallarPorcentajes: true),
      );

      expect(find.text('Servidor caído.'), findsOneWidget);
      expect(find.text('Enero 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('torta-uso-canales')), findsNothing);
    },
  );
}
