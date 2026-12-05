import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/accesos_historia_clinica_repo.dart';
import 'package:medisync/data/repositories/consultas_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/acceso_historia_clinica.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/historia_clinica_movil_view.dart';

class RepoMiosFalso implements AccesosHistoriaClinicaRepository {
  RepoMiosFalso({this.total = 3, this.error});

  final int total;
  ApiError? error;
  final paginas = <int>[];

  @override
  Future<PaginaAccesosHistoriaClinica> listarMios({
    int pagina = 0,
    int tamano = 20,
  }) async {
    paginas.add(pagina);
    if (error case final fallo?) throw fallo;
    final desde = pagina * tamano;
    final hasta = (desde + tamano).clamp(0, total);
    return PaginaAccesosHistoriaClinica(
      accesos: [
        for (var id = desde; id < hasta; id++)
          AccesoHistoriaClinica(
            id: id + 1,
            fecha: DateTime(2026, 12, 4, 9, id),
            usuarioId: 731,
            usuarioNombre: 'Marta Suárez',
            perfil: Perfil.medico,
            pacienteId: 42,
            recurso: RecursoHistoriaClinica.antecedentes,
            permitido: true,
          ),
      ],
      total: total,
    );
  }

  @override
  Future<PaginaAccesosHistoriaClinica> listar(
    FiltroAccesosHistoriaClinica filtro, {
    int pagina = 0,
    int tamano = 20,
  }) => throw UnimplementedError();
}

Future<void> montar(
  WidgetTester tester, {
  AccesosHistoriaClinicaRepository? accesos,
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: HistoriaClinicaMovilView(
          repositorio: ConsultasRepoMock(),
          repositorioAccesos: accesos,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final botonAccesos = find.byKey(const ValueKey('boton-accesos-mi-historia'));

void main() {
  testWidgets('sin repositorio (demo/tests) no aparece el botón', (
    tester,
  ) async {
    await montar(tester);

    expect(botonAccesos, findsNothing);
  });

  testWidgets('el paciente ve quién consultó su historia y pide más', (
    tester,
  ) async {
    final repo = RepoMiosFalso(total: 25);
    await montar(tester, accesos: repo);

    await tester.tap(botonAccesos);
    await tester.pumpAndSettle();

    expect(find.text('Quién vio mi historia clínica'), findsWidgets);
    expect(find.text('Enfermedades y alergias'), findsWidgets);
    expect(find.text('Marta Suárez'), findsWidgets);
    // el paciente no ve el resultado (solo recibe accesos permitidos)
    expect(find.text('Permitido'), findsNothing);
    expect(find.byKey(const ValueKey('acceso-mi-historia-20')), findsOneWidget);

    final mas = find.byKey(const ValueKey('accesos-mi-historia-mas'));
    await tester.ensureVisible(mas);
    await tester.tap(mas);
    await tester.pumpAndSettle();

    expect(repo.paginas, [0, 1]);
    expect(find.byKey(const ValueKey('acceso-mi-historia-25')), findsOneWidget);
    expect(mas, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin accesos lo dice; con error deja reintentar', (tester) async {
    final repo = RepoMiosFalso(
      total: 0,
      error: const ErrorServidor('Falló el servidor.'),
    );
    await montar(tester, accesos: repo);

    await tester.tap(botonAccesos);
    await tester.pumpAndSettle();
    expect(find.text('Falló el servidor.'), findsOneWidget);

    repo.error = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Nadie más consultó tu historia clínica todavía.'),
      findsOneWidget,
    );
  });
}
