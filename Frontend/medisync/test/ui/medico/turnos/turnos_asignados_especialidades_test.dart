import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/turno_repo.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/medico/turnos/turnos_asignados_view.dart';

class _TurnoRepoFalso implements TurnoRepo {
  @override
  Future<List<Turno>> listarMisTurnos({
    int? minimoReservas,
    int? maximoReservas,
  }) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EspecialidadRepoFalso implements EspecialidadRepository {
  @override
  Future<List<Especialidad>> listar() async => const [
    Especialidad(
      id: 1,
      nombre: 'Cardiología',
      descripcion: '',
      requierePase: true,
    ),
    Especialidad(
      id: 2,
      nombre: 'Pediatría',
      descripcion: '',
      requierePase: false,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'Especialidades arranca plegada y al tocarla muestra buscador y lista',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: TurnosAsignadosView(
              repositorio: _TurnoRepoFalso(),
              repositorioEspecialidades: _EspecialidadRepoFalso(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final encabezado = find.byKey(
        const ValueKey('encabezado-especialidades-medico'),
      );
      final buscador = find.widgetWithText(
        TextField,
        'Buscar especialidad por nombre',
      );

      // Plegada: solo el título.
      expect(encabezado, findsOneWidget);
      expect(find.text('Especialidades'), findsOneWidget);
      expect(buscador, findsNothing);
      expect(find.text('Cardiología'), findsNothing);

      // Expandida: buscador + lista.
      await tester.ensureVisible(encabezado);
      await tester.tap(encabezado);
      await tester.pumpAndSettle();
      expect(buscador, findsOneWidget);
      expect(find.text('Cardiología'), findsOneWidget);
      expect(find.text('Pediatría'), findsOneWidget);

      // El buscador filtra.
      await tester.enterText(buscador, 'pedi');
      await tester.pumpAndSettle();
      expect(find.text('Cardiología'), findsNothing);
      expect(find.text('Pediatría'), findsOneWidget);

      // Se vuelve a plegar.
      await tester.tap(encabezado);
      await tester.pumpAndSettle();
      expect(buscador, findsNothing);
      expect(find.text('Pediatría'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Especialidades filtra por pase previo y ordena por nombre', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: TurnosAsignadosView(
            repositorio: _TurnoRepoFalso(),
            repositorioEspecialidades: _EspecialidadRepoFalso(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final encabezado = find.byKey(
      const ValueKey('encabezado-especialidades-medico'),
    );
    await tester.ensureVisible(encabezado);
    await tester.tap(encabezado);
    await tester.pumpAndSettle();
    double alto(String nombre) => tester.getTopLeft(find.text(nombre)).dy;

    // Por nombre, de la A a la Z.
    expect(alto('Cardiología'), lessThan(alto('Pediatría')));
    final direccion = find.byKey(
      const ValueKey('orden-especialidades-medico-direccion'),
    );
    await tester.ensureVisible(direccion);
    await tester.tap(direccion);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descendente').last);
    await tester.pumpAndSettle();
    expect(alto('Pediatría'), lessThan(alto('Cardiología')));

    // Solo las que no requieren pase.
    final filtro = find.byKey(
      const ValueKey('filtro-pase-especialidades-medico'),
    );
    await tester.ensureVisible(filtro);
    await tester.tap(filtro);
    await tester.pumpAndSettle();
    await tester.tap(find.text('No requiere pase').last);
    await tester.pumpAndSettle();
    expect(find.text('Cardiología'), findsNothing);
    expect(find.text('Pediatría'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
