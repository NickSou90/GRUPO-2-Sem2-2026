import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/orden_emision_repo.dart';
import 'package:medisync/domain/models/orden_emision.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/emitir_orden/emitir_orden_view.dart';

ReservaParaEmision _reservaPara(DateTime fechaHora) => ReservaParaEmision(
  identificador: 73,
  numero: 2,
  fecha:
      '${fechaHora.year.toString().padLeft(4, '0')}-'
      '${fechaHora.month.toString().padLeft(2, '0')}-'
      '${fechaHora.day.toString().padLeft(2, '0')}',
  hora:
      '${fechaHora.hour.toString().padLeft(2, '0')}:'
      '${fechaHora.minute.toString().padLeft(2, '0')}:00',
  paciente: 'Romina Oliveira',
  cedula: '48219342',
  especialidad: 'Terapia',
  medico: 'Orlando Fernández',
  consultorio: 'Consultorio 3',
  estado: 'RESERVADO',
);

class _OrdenEmisionRepositoryFake implements OrdenEmisionRepository {
  _OrdenEmisionRepositoryFake({List<ReservaParaEmision>? reservas})
    : reservas =
          reservas ??
          [_reservaPara(DateTime.now().add(const Duration(hours: 1)))];

  final List<ReservaParaEmision> reservas;
  final busquedas =
      <
        ({
          int? identificador,
          String? nombre,
          String? cedula,
          String? medico,
          OrdenReservasEmision orden,
          bool ascendente,
        })
      >[];

  @override
  Future<PaginaReservasEmision> buscarReservas({
    int? identificador,
    String? nombre,
    String? cedula,
    String? medico,
    OrdenReservasEmision orden = OrdenReservasEmision.hora,
    bool ascendente = true,
    required int pagina,
  }) async {
    busquedas.add((
      identificador: identificador,
      nombre: nombre,
      cedula: cedula,
      medico: medico,
      orden: orden,
      ascendente: ascendente,
    ));
    return PaginaReservasEmision(
      reservas: pagina == 0 ? reservas : const [],
      pagina: pagina,
      totalElementos: 1,
    );
  }

  @override
  Future<OrdenEmitida> emitir(int identificadorOrden) async => OrdenEmitida(
    reservaId: identificadorOrden,
    nombreArchivo: 'orden-$identificadorOrden.pdf',
    pdf: Uint8List.fromList([37, 80, 68, 70]),
  );
}

void main() {
  test('el instante exacto de 15 minutos antes todavía permite emitir', () {
    final reserva = _reservaPara(DateTime(2026, 11, 4, 10));
    final limite = reserva.fechaHoraReserva.subtract(
      const Duration(minutes: 15),
    );

    expect(reserva.puedeEmitirseEn(limite), isTrue);
    expect(
      reserva.puedeEmitirseEn(limite.add(const Duration(seconds: 1))),
      isFalse,
    );
  });

  testWidgets('cambiar el orden vuelve a buscar con el criterio elegido', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repositorio = _OrdenEmisionRepositoryFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(body: EmitirOrdenView(repositorio: repositorio)),
      ),
    );
    await tester.pumpAndSettle();
    expect(repositorio.busquedas.last.orden, OrdenReservasEmision.hora);
    expect(repositorio.busquedas.last.ascendente, isTrue);

    await tester.tap(find.byKey(const ValueKey('emitir-orden-orden-campo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Médico').last);
    await tester.pumpAndSettle();
    expect(repositorio.busquedas.last.orden, OrdenReservasEmision.medico);

    await tester.tap(
      find.byKey(const ValueKey('emitir-orden-orden-direccion')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descendente').last);
    await tester.pumpAndSettle();
    expect(repositorio.busquedas.last.orden, OrdenReservasEmision.medico);
    expect(repositorio.busquedas.last.ascendente, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('el repositorio HTTP manda el orden como sort de Spring', () {
    expect(OrdenReservasEmision.hora.propiedades, 'hora,numero');
    expect(
      OrdenReservasEmision.paciente.propiedades,
      'paciente.nombre,paciente.apellido,hora',
    );
    expect(
      OrdenReservasEmision.medico.propiedades,
      'turno.medico.nombre,turno.medico.apellido,hora',
    );
  });

  testWidgets(
    'reserva pendiente muestra «Lista para emitir» antes del límite',
    (tester) async {
      final repositorio = _OrdenEmisionRepositoryFake(
        reservas: [
          _reservaPara(DateTime.now().add(const Duration(minutes: 30))),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(body: EmitirOrdenView(repositorio: repositorio)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lista para emitir'), findsOneWidget);
      expect(find.text('Emitir y descargar PDF'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reserva fuera del plazo muestra expiración y bloquea emisión', (
    tester,
  ) async {
    final repositorio = _OrdenEmisionRepositoryFake(
      reservas: [_reservaPara(DateTime.now().add(const Duration(minutes: 10)))],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(body: EmitirOrdenView(repositorio: repositorio)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Expiró la emisión'), findsOneWidget);
    expect(find.text('Emisión expirada'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('busca por nombre, CI y médico y emite la orden con PDF', (
    tester,
  ) async {
    final repositorio = _OrdenEmisionRepositoryFake();
    String? archivoDescargado;
    Uint8List? bytesDescargados;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: EmitirOrdenView(
            repositorio: repositorio,
            descargadorPdf: (nombre, bytes) async {
              archivoDescargado = nombre;
              bytesDescargados = bytes;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Romina Oliveira'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'ID de la reserva'),
      '73',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nombre del paciente'),
      'Romina',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Cédula'),
      '4.821.934-2',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Médico'), 'Orlando');
    await tester.tap(find.text('Buscar reservas'));
    await tester.pumpAndSettle();
    expect(repositorio.busquedas.last, (
      identificador: 73,
      nombre: 'Romina',
      cedula: '48219342',
      medico: 'Orlando',
      orden: OrdenReservasEmision.hora,
      ascendente: true,
    ));

    await tester.ensureVisible(find.text('Emitir y descargar PDF'));
    await tester.tap(find.text('Emitir y descargar PDF'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no se puede deshacer'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Emitir orden'));
    await tester.pumpAndSettle();

    expect(find.text('Romina Oliveira'), findsNothing);
    expect(find.text('Orden emitida y PDF descargado.'), findsOneWidget);
    expect(archivoDescargado, 'orden-73.pdf');
    expect(bytesDescargados, [37, 80, 68, 70]);
    expect(tester.takeException(), isNull);
  });
}
