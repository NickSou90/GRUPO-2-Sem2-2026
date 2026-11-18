import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/pase_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/pases/mis_pases_view.dart';

class _PasesFalsos implements PasesPacienteRepo {
  _PasesFalsos(this.pases);

  List<PasePaciente> pases;
  ApiError? falla;
  int lecturas = 0;

  @override
  Future<List<PasePaciente>> listarMisPases() async {
    lecturas++;
    final error = falla;
    if (error != null) throw error;
    return pases;
  }
}

PasePaciente _pase(
  int id,
  String especialidad,
  String estado, {
  bool vigente = false,
  String? medico,
}) => PasePaciente(
  id: id,
  especialidadId: id,
  especialidad: especialidad,
  fechaVencimiento: DateTime(2026, 12, 31),
  estado: estado,
  vigente: vigente,
  medico: medico,
);

Future<void> _montar(
  WidgetTester tester,
  PasesPacienteRepo repo, {
  bool movil = false,
  double ancho = 800,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: MisPasesView(repositorio: repo, movil: movil),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Lista los pases con su situación, vencimiento y médico', (
    tester,
  ) async {
    await _montar(
      tester,
      _PasesFalsos([
        _pase(
          1,
          'Cardiología',
          PasePaciente.habilitado,
          vigente: true,
          medico: 'Ana Pérez',
        ),
        _pase(2, 'Psiquiatría', PasePaciente.enUso),
        _pase(3, 'Urología', PasePaciente.habilitado),
        _pase(4, 'Oftalmología', PasePaciente.consumido),
      ]),
    );

    expect(find.text(MisPasesView.titulo), findsOneWidget);
    expect(find.text('Cardiología'), findsOneWidget);
    expect(find.text('Vigente'), findsOneWidget);
    expect(find.text('Vence el 31/12/2026'), findsOneWidget);
    expect(find.text('Otorgado por Ana Pérez'), findsOneWidget);
    expect(find.text('En uso'), findsOneWidget);
    expect(
      find.text('Lo usa una reserva activa · vence el 31/12/2026'),
      findsOneWidget,
    );
    expect(find.text('Vencido'), findsOneWidget);
    expect(find.text('Venció el 31/12/2026'), findsOneWidget);
    expect(find.text('Utilizado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sin pases muestra el estado vacío', (tester) async {
    await _montar(tester, _PasesFalsos([]));

    expect(find.text(MisPasesView.textoVacio), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Error: mensaje y «Reintentar» vuelve a pedir', (tester) async {
    final repo = _PasesFalsos([
      _pase(1, 'Cardiología', PasePaciente.habilitado, vigente: true),
    ])..falla = const ErrorConexion();
    await _montar(tester, repo);

    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);

    repo.falla = null;
    await tester.tap(find.byKey(const Key('mis-pases-reintentar')));
    await tester.pumpAndSettle();
    expect(find.text('Cardiología'), findsOneWidget);
    expect(repo.lecturas, 2);
  });

  testWidgets(
    'Móvil: sin título propio, refresca deslizando y entra en 320px',
    (tester) async {
      final repo = _PasesFalsos([
        _pase(
          1,
          'Otorrinolaringología pediátrica',
          PasePaciente.habilitado,
          vigente: true,
          medico: 'Ana María Rodríguez Fernández',
        ),
      ]);
      await _montar(tester, repo, movil: true, ancho: 320);

      // El título lo pone la cabecera del shell móvil.
      expect(find.text(MisPasesView.titulo), findsNothing);
      expect(find.text('Otorrinolaringología pediátrica'), findsOneWidget);

      await tester.fling(
        find.text('Otorrinolaringología pediátrica'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(repo.lecturas, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
