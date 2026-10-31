import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/administrador/listado_consultorios/listado_consultorios_view.dart';
import 'package:medisync/ui/administrador/listado_especialidades/listado_especialidades_view.dart';
import 'package:medisync/ui/administrador/listado_usuarios/listado_usuarios_view.dart';
import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';

class _EspecialidadRepositoryFake implements EspecialidadRepository {
  @override
  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  }) async =>
      Especialidad(
        id: 1,
        nombre: nombre,
        descripcion: descripcion,
        requierePase: requierePase,
      );

  final cambios = <({int id, bool requierePase})>[];

  @override
  Future<List<Especialidad>> listar() async => const [];

  @override
  Future<Especialidad> configurarPasePrevio({
    required int especialidadId,
    required bool requierePase,
  }) async {
    cambios.add((id: especialidadId, requierePase: requierePase));
    return Especialidad(
      id: especialidadId,
      nombre: 'Entrada B',
      descripcion: '',
      requierePase: requierePase,
    );
  }
}

void main() {
  Future<void> seleccionar(WidgetTester tester, String opcion) async {
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcion).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'La búsqueda y el filtro se combinan y el cambio requiere confirmación',
    (tester) async {
      final repositorio = _EspecialidadRepositoryFake();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: ListadoEspecialidadesView(
              repositorio: repositorio,
              especialidades: [
                Especialidad(
                  id: 1,
                  nombre: 'Entrada A',
                  descripcion: '',
                  requierePase: false,
                ),
                Especialidad(
                  id: 2,
                  nombre: 'Entrada B',
                  descripcion: '',
                  requierePase: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'ENTRADA');
      await seleccionar(tester, 'Requiere pase');
      expect(find.text('Entrada A'), findsNothing);
      expect(find.text('Entrada B'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(repositorio.cambios, isEmpty);
      expect(find.textContaining('nuevas reservas'), findsOneWidget);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repositorio.cambios, [(id: 2, requierePase: false)]);
      expect(find.text('Entrada B'), findsNothing);
      await seleccionar(tester, 'No requiere pase');
      expect(find.text('Entrada A'), findsOneWidget);
      expect(find.text('Entrada B'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'entrada b');
      await tester.pumpAndSettle();
      expect(find.text('Entrada A'), findsNothing);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Los usuarios combinan nombre y perfil', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: const Scaffold(
          body: ListadoUsuariosView(
            usuarios: [
              Usuario(
                id: 1,
                cedula: '',
                nombre: 'Entrada A',
                apellido: '',
                email: '',
                perfil: Perfil.paciente,
              ),
              Usuario(
                id: 2,
                cedula: '',
                nombre: 'Entrada B',
                apellido: '',
                email: '',
                perfil: Perfil.medico,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'entrada');
    await seleccionar(tester, 'Paciente');
    expect(find.text('Entrada A '), findsOneWidget);
    expect(find.text('Entrada B '), findsNothing);
    await tester.enterText(find.byType(TextField), 'entrada b');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    await seleccionar(tester, 'Todos');
    expect(find.text('Entrada B '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Los consultorios combinan número y piso', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: const Scaffold(
          body: ListadoConsultoriosView(
            consultorios: [
              Consultorio(id: 1, numero: 101, piso: 1),
              Consultorio(id: 2, numero: 102, piso: 1),
              Consultorio(id: 3, numero: 101, piso: 2),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '101');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));
    await seleccionar(tester, 'Piso 2');
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Consultorio 101'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '999');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await seleccionar(tester, 'Todos los pisos');
    expect(find.byType(ListTile), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Solo los turnos habilitados del médico muestran sus reservas', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ListadoTurnosView(
            medicoId: 1,
            turnos: const [
              TurnoSemanal(
                id: 10,
                medicoId: 1,
                diaSemana: 'LUNES',
                horaInicio: '09:00',
                horaFin: '10:00',
                estado: EstadoTurno.habilitado,
              ),
              TurnoSemanal(
                id: 11,
                medicoId: 1,
                diaSemana: 'MARTES',
                horaInicio: '09:00',
                horaFin: '10:00',
                estado: EstadoTurno.habilitado,
              ),
              TurnoSemanal(
                id: 12,
                medicoId: 2,
                diaSemana: 'MIÉRCOLES',
                horaInicio: '09:00',
                horaFin: '10:00',
                estado: EstadoTurno.habilitado,
              ),
              TurnoSemanal(
                id: 13,
                medicoId: 1,
                diaSemana: 'JUEVES',
                horaInicio: '09:00',
                horaFin: '10:00',
                estado: EstadoTurno.suspendidoTemporal,
              ),
            ],
            reservas: [
              ReservaOrden(
                turnoId: 10,
                fecha: DateTime(2026, 10, 20),
                numero: 2,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(ExpansionTile), findsNWidgets(2));
    expect(find.text('Reserva 2'), findsNothing);
    await tester.tap(find.text('LUNES · 09:00–10:00'));
    await tester.pumpAndSettle();
    expect(find.text('Reserva 2'), findsOneWidget);
    await tester.tap(find.text('MARTES · 09:00–10:00'));
    await tester.pumpAndSettle();
    expect(find.text('Este turno no tiene reservas.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final ruta in [
    RutaApp.adminAltaPacientes,
    RutaApp.adminAltaUsuarios,
    RutaApp.adminAltaEspecialidades,
    RutaApp.adminAltaConsultorios,
  ]) {
    testWidgets('Las modalidades de ${ruta.name} conservan los campos', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = crearAppRouter(ubicacionInicial: ruta.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Entrada del formulario',
      );
      // Todas las vistas usan 'Carga masiva' y 'Alta individual' como etiquetas
      // de selector (excepto AltaEspecialidades que usa mayúsculas por legado).
      final textoMasivo = ruta == RutaApp.adminAltaEspecialidades
          ? 'Carga Masiva'
          : 'Carga masiva';
      final textoIndividual = ruta == RutaApp.adminAltaEspecialidades
          ? 'Alta Individual'
          : 'Alta individual';
      await tester.tap(find.text(textoMasivo));
      await tester.pumpAndSettle();
      expect(find.text('Seleccionar archivo CSV'), findsOneWidget);
      expect(find.text('Ningún archivo seleccionado'), findsOneWidget);
      await tester.tap(find.text(textoIndividual));
      await tester.pumpAndSettle();
      expect(find.text('Entrada del formulario'), findsOneWidget);
      // Todas las vistas de alta usan FilledButton para 'Confirmar alta'.
      expect(find.byType(FilledButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets(
      'Crear, editar y eliminar novedades se refleja en todos los roles en $ancho',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final modelo = NovedadesViewModel();
        addTearDown(modelo.dispose);
        final router = crearAppRouter(
          ubicacionInicial: RutaApp.funcionarioNovedades.path,
          novedades: modelo,
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
        );
        await tester.pumpAndSettle();
        expect(modelo.novedades, isEmpty);
        await tester.tap(find.text('Crear novedad'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar en memoria'));
        await tester.pumpAndSettle();
        expect(find.text('Completá este campo.'), findsNWidgets(2));
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Título ingresado',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Texto ingresado',
        );
        await tester.tap(find.text('Guardar en memoria'));
        await tester.pumpAndSettle();
        expect(modelo.novedades, hasLength(1));

        for (final ruta in [
          RutaApp.adminNovedades,
          RutaApp.paciente,
          RutaApp.medicoNovedades,
          RutaApp.inicio,
        ]) {
          router.goNamed(ruta.name);
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Título ingresado'));
          expect(find.text('Texto ingresado'), findsOneWidget);
          expect(find.text('Editar'), findsNothing);
          expect(find.text('Eliminar'), findsNothing);
        }

        router.goNamed(RutaApp.funcionarioNovedades.name);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Editar'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Título editado',
        );
        await tester.tap(find.text('Guardar en memoria'));
        await tester.pumpAndSettle();
        expect(find.text('Título ingresado'), findsNothing);
        expect(find.text('Título editado'), findsOneWidget);
        router.goNamed(RutaApp.paciente.name);
        await tester.pumpAndSettle();
        expect(find.text('Título editado'), findsOneWidget);
        router.goNamed(RutaApp.funcionarioNovedades.name);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar'));
        await tester.pumpAndSettle();
        expect(modelo.novedades, isEmpty);
        router.goNamed(RutaApp.adminNovedades.name);
        await tester.pumpAndSettle();
        expect(
          find.text('No hay novedades institucionales disponibles.'),
          findsOneWidget,
        );
        expect(find.text('Título editado'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
