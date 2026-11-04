import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/estadisticas_repo.dart';
import 'package:medisync/domain/models/reserva_por_mes.dart';
import 'package:medisync/ui/administrador/estadisticas/estadisticas_admin_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _EstadisticasRepositoryFake implements EstadisticasRepository {
  final periodos = <({DateTime desde, DateTime hasta})>[];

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
}
