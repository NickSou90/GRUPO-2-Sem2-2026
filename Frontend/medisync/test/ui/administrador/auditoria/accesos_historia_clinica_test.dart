import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/accesos_historia_clinica_repo.dart';
import 'package:medisync/data/repositories/auditoria_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/acceso_historia_clinica.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/registro_auditoria.dart';
import 'package:medisync/ui/administrador/auditoria/accesos_historia_clinica_view_model.dart';
import 'package:medisync/ui/administrador/auditoria/auditoria_view.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

AccesoHistoriaClinica acceso(int id, {bool permitido = true}) =>
    AccesoHistoriaClinica(
      id: id,
      fecha: DateTime(2026, 12, 4, 10, 15),
      usuarioId: 731,
      usuarioNombre: 'Marta Suárez',
      perfil: Perfil.medico,
      pacienteId: 42,
      pacienteNombre: 'Ana Pérez',
      pacienteCi: '10000004',
      recurso: RecursoHistoriaClinica.historia,
      permitido: permitido,
    );

class RepoAccesosFalso implements AccesosHistoriaClinicaRepository {
  RepoAccesosFalso({this.total = 2, this.error});

  final int total;
  ApiError? error;
  final pedidos = <(FiltroAccesosHistoriaClinica, int)>[];

  @override
  Future<PaginaAccesosHistoriaClinica> listar(
    FiltroAccesosHistoriaClinica filtro, {
    int pagina = 0,
    int tamano = 20,
  }) async {
    pedidos.add((filtro, pagina));
    if (error case final fallo?) throw fallo;
    final desde = pagina * tamano;
    final hasta = (desde + tamano).clamp(0, total);
    return PaginaAccesosHistoriaClinica(
      accesos: [
        for (var id = desde; id < hasta; id++)
          acceso(id + 1, permitido: id.isEven),
      ],
      total: total,
    );
  }

  @override
  Future<PaginaAccesosHistoriaClinica> listarMios({
    int pagina = 0,
    int tamano = 20,
  }) => throw UnimplementedError();
}

class RepoAuditoriaVacio implements AuditoriaRepository {
  @override
  Future<PaginaAuditoria> listar(
    FiltroAuditoria filtro, {
    int pagina = 0,
    int tamano = 20,
  }) async => const PaginaAuditoria(registros: [], total: 0);
}

void main() {
  group('AccesosHistoriaClinicaViewModel', () {
    test('carga la primera página y después la siguiente', () async {
      final repo = RepoAccesosFalso(total: 3);
      final vm = AccesosHistoriaClinicaViewModel(
        repositorio: repo,
        tamanoPagina: 2,
      );

      await vm.cargar();
      expect(vm.accesos.map((a) => a.id), [1, 2]);
      expect(vm.hayMas, isTrue);

      await vm.cargarMas();
      expect(vm.accesos.map((a) => a.id), [1, 2, 3]);
      expect(vm.hayMas, isFalse);
      expect(repo.pedidos.map((p) => p.$2), [0, 1]);
    });

    test('la cédula incompleta no consulta; completa, sí', () async {
      final repo = RepoAccesosFalso();
      final vm = AccesosHistoriaClinicaViewModel(
        repositorio: repo,
        demoraBusqueda: Duration.zero,
      );

      vm.cambiarCedula('1.000');
      expect(vm.cedulaIncompleta, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(repo.pedidos, isEmpty);

      vm.cambiarCedula('1.000.000-4');
      expect(vm.cedulaIncompleta, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(repo.pedidos.single.$1.cedula, '10000004');
    });

    test('el resultado y las fechas consultan; «hasta» anterior a «desde» '
        'se descarta', () async {
      final repo = RepoAccesosFalso();
      final vm = AccesosHistoriaClinicaViewModel(repositorio: repo);

      vm.elegirPermitido(false);
      vm.elegirHasta(DateTime(2026, 12, 1));
      vm.elegirDesde(DateTime(2026, 12, 3));
      await Future<void>.delayed(Duration.zero);

      expect(vm.filtro.permitido, isFalse);
      expect(vm.filtro.desde, DateTime(2026, 12, 3));
      expect(vm.filtro.hasta, isNull);
      expect(repo.pedidos, hasLength(3));

      vm.limpiarFiltros();
      expect(vm.filtro.vacio, isTrue);
    });

    test('un error del backend se muestra y vacía la lista', () async {
      final vm = AccesosHistoriaClinicaViewModel(
        repositorio: RepoAccesosFalso(
          error: const ErrorServidor('Falló el servidor.'),
        ),
      );

      await vm.cargar();

      expect(vm.error, 'Falló el servidor.');
      expect(vm.accesos, isEmpty);
      expect(vm.cargando, isFalse);
    });
  });

  group('Pestaña de accesos del registro de auditoría', () {
    Future<RepoAccesosFalso> montar(
      WidgetTester tester, {
      double ancho = 1280,
    }) async {
      await tester.binding.setSurfaceSize(Size(ancho, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = RepoAccesosFalso();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AuditoriaView(
              repositorio: RepoAuditoriaVacio(),
              repositorioAccesos: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accesos a historias clínicas'));
      await tester.pumpAndSettle();
      return repo;
    }

    for (final ancho in [360.0, 1280.0]) {
      testWidgets('muestra quién leyó, de qué paciente y si se le negó '
          '($ancho)', (tester) async {
        final repo = await montar(tester, ancho: ancho);

        expect(repo.pedidos, hasLength(1));
        expect(find.text('2 accesos registrados'), findsOneWidget);
        expect(find.text('Marta Suárez'), findsNWidgets(2));
        expect(find.text('Médico'), findsNWidgets(2));
        expect(find.text('Ana Pérez'), findsNWidgets(2));
        expect(find.text('CI 10000004'), findsNWidgets(2));
        expect(find.text('04/12/2026 10:15'), findsNWidgets(2));
        expect(find.text('Permitido'), findsOneWidget);
        expect(find.text('Denegado'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('filtrar por denegados vuelve a consultar', (tester) async {
      final repo = await montar(tester);

      await tester.tap(find.byKey(const ValueKey('filtro-accesos-resultado')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Denegados').last);
      await tester.pumpAndSettle();

      expect(repo.pedidos.last.$1.permitido, isFalse);
    });

    testWidgets('volver a «Cambios» muestra el registro de auditoría', (
      tester,
    ) async {
      await montar(tester);

      await tester.tap(find.text('Cambios'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('filtro-auditoria-usuario')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('filtro-accesos-cedula')), findsNothing);
    });
  });
}
