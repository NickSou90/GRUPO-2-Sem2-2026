import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/especialidad_repo.dart';
import 'package:medisync/data/repositories/usuario_repo.dart';
import 'package:medisync/domain/models/agenda.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/administrador/listado_consultorios/listado_consultorios_view.dart';
import 'package:medisync/ui/administrador/listado_especialidades/listado_especialidades_view.dart';
import 'package:medisync/ui/administrador/listado_usuarios/listado_usuarios_view.dart';

import 'package:medisync/ui/medico/turnos/listado_turnos_view.dart';
import 'package:medisync/ui/medico/turnos/agenda_medica.dart';

class _EspecialidadRepositoryFake implements EspecialidadRepository {
  @override
  Future<Especialidad> darAlta({
    required String nombre,
    required String descripcion,
    required bool requierePase,
  }) async => Especialidad(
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

class _UsuarioRepositoryFake implements UsuarioRepository {
  _UsuarioRepositoryFake(this.usuarios);

  final List<Usuario> usuarios;
  final bajas = <int>[];

  @override
  Future<Usuario> darAlta({
    required Perfil perfil,
    required String cedula,
    required String nombre,
    required String apellido,
    required String email,
    int? especialidadId,
  }) async => throw UnimplementedError();

  @override
  Future<List<Usuario>> listar() async => usuarios;

  @override
  Future<void> darDeBaja(int usuarioId) async {
    bajas.add(usuarioId);
  }
}

void main() {
  Future<void> seleccionar(WidgetTester tester, String opcion) async {
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcion).last);
    await tester.pumpAndSettle();
  }

  Future<void> seleccionarOrden(
    WidgetTester tester,
    String clave,
    String opcion,
  ) async {
    await tester.tap(find.byKey(ValueKey(clave)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcion).last);
    await tester.pumpAndSettle();
  }

  Future<void> seleccionarPorClave(
    WidgetTester tester,
    String clave,
    String opcion,
  ) async {
    await tester.tap(find.byKey(ValueKey(clave)));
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

  testWidgets('Ordena especialidades por nombre o pase en ambos sentidos', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ListadoEspecialidadesView(
            especialidades: [
              Especialidad(
                id: 1,
                nombre: 'Zeta',
                descripcion: '',
                requierePase: false,
              ),
              Especialidad(
                id: 2,
                nombre: 'Alfa',
                descripcion: '',
                requierePase: true,
              ),
            ],
          ),
        ),
      ),
    );

    double posicionDe(String nombre) => tester.getTopLeft(find.text(nombre)).dy;

    expect(posicionDe('Alfa'), lessThan(posicionDe('Zeta')));
    await seleccionarOrden(
      tester,
      'orden-especialidades-direccion',
      'Descendente',
    );
    expect(posicionDe('Zeta'), lessThan(posicionDe('Alfa')));

    await seleccionarOrden(tester, 'orden-especialidades-campo', 'Pase previo');
    await seleccionarOrden(
      tester,
      'orden-especialidades-direccion',
      'Ascendente',
    );
    expect(posicionDe('Zeta'), lessThan(posicionDe('Alfa')));
    await seleccionarOrden(
      tester,
      'orden-especialidades-direccion',
      'Descendente',
    );
    expect(posicionDe('Alfa'), lessThan(posicionDe('Zeta')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Los usuarios combinan filtros de nombre, CI, género y perfil', (
    tester,
  ) async {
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
                genero: 'FEMENINO',
              ),
              Usuario(
                id: 2,
                cedula: '12345678',
                nombre: 'Entrada B',
                apellido: 'Apellido',
                email: '',
                perfil: Perfil.medico,
                genero: 'MASCULINO',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('filtro-usuario-nombre')),
      'entrada',
    );
    await seleccionarPorClave(tester, 'filtro-usuario-perfil', 'Paciente');
    expect(find.text('Entrada A'), findsOneWidget);
    expect(find.text('Entrada B Apellido'), findsNothing);
    await seleccionarPorClave(tester, 'filtro-usuario-genero', 'Masculino');
    expect(find.text('Entrada A'), findsNothing);
    await seleccionarPorClave(
      tester,
      'filtro-usuario-perfil',
      'Todos los tipos',
    );
    await tester.enterText(
      find.byKey(const ValueKey('filtro-usuario-cedula')),
      '1234',
    );
    await tester.pumpAndSettle();
    expect(find.text('Entrada B Apellido'), findsOneWidget);
    expect(find.text('1 usuario encontrado'), findsOneWidget);

    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('2 usuarios encontrados'), findsOneWidget);
    await seleccionarPorClave(tester, 'orden-usuario-campo', 'Nombre');
    await seleccionarPorClave(tester, 'orden-usuario-direccion', 'Ascendente');
    expect(
      tester.getTopLeft(find.text('Entrada A')).dy,
      lessThan(tester.getTopLeft(find.text('Entrada B Apellido')).dy),
    );
    await seleccionarPorClave(tester, 'orden-usuario-direccion', 'Descendente');
    expect(
      tester.getTopLeft(find.text('Entrada B Apellido')).dy,
      lessThan(tester.getTopLeft(find.text('Entrada A')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Los usuarios muestran su correo y se filtran y ordenan por él', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: const Scaffold(
          body: ListadoUsuariosView(
            usuarios: [
              Usuario(
                id: 1,
                cedula: '11111111',
                nombre: 'Ana',
                apellido: 'Uno',
                email: 'ana.uno@matute.uk',
                perfil: Perfil.administrador,
              ),
              Usuario(
                id: 2,
                cedula: '22222222',
                nombre: 'Beto',
                apellido: 'Dos',
                email: 'beto.dos@gmail.com',
                perfil: Perfil.paciente,
              ),
            ],
          ),
        ),
      ),
    );

    // cada tarjeta muestra el correo del usuario
    expect(find.text('ana.uno@matute.uk'), findsOneWidget);
    expect(find.text('beto.dos@gmail.com'), findsOneWidget);

    // coincidencia parcial y sin distinguir mayúsculas
    await tester.enterText(
      find.byKey(const ValueKey('filtro-usuario-correo')),
      'MATUTE',
    );
    await tester.pumpAndSettle();
    expect(find.text('Ana Uno'), findsOneWidget);
    expect(find.text('Beto Dos'), findsNothing);
    expect(find.text('1 usuario encontrado'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('filtro-usuario-correo')),
      'noexiste@',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No hay usuarios que coincidan con los filtros.'),
      findsOneWidget,
    );

    // "Limpiar filtros" también vacía el filtro de correo
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('2 usuarios encontrados'), findsOneWidget);
    final campoCorreo = tester.widget<TextField>(
      find.byKey(const ValueKey('filtro-usuario-correo')),
    );
    expect(campoCorreo.controller!.text, isEmpty);

    await seleccionarPorClave(tester, 'orden-usuario-campo', 'Correo');
    await seleccionarPorClave(tester, 'orden-usuario-direccion', 'Descendente');
    expect(
      tester.getTopLeft(find.text('Beto Dos')).dy,
      lessThan(tester.getTopLeft(find.text('Ana Uno')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('La baja de usuario pide confirmación y reporta el resultado', (
    tester,
  ) async {
    final usuario = Usuario(
      id: 15,
      cedula: '12345678',
      nombre: 'Ada',
      apellido: 'Lovelace',
      email: 'ada@example.test',
      perfil: Perfil.paciente,
    );
    final repositorio = _UsuarioRepositoryFake([usuario]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: ListadoUsuariosView(
            usuarios: [usuario],
            repositorio: repositorio,
          ),
        ),
      ),
    );

    final botonBaja = find.byKey(const ValueKey('dar-baja-usuario-15'));
    await tester.ensureVisible(botonBaja);
    await tester.tap(botonBaja);
    await tester.pumpAndSettle();
    expect(find.text('Confirmar baja'), findsOneWidget);
    expect(find.textContaining('si no tiene historial'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repositorio.bajas, isEmpty);
    expect(find.text('Ada Lovelace'), findsOneWidget);

    await tester.ensureVisible(botonBaja);
    await tester.tap(botonBaja);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dar de baja'));
    await tester.pumpAndSettle();
    expect(repositorio.bajas, [15]);
    expect(find.text('Ada Lovelace'), findsNothing);
    expect(find.textContaining('fue dado de baja'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Los consultorios combinan piso, ID y número', (tester) async {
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
    await tester.enterText(
      find.byKey(const ValueKey('filtro-consultorio-numero')),
      '101',
    );
    await tester.pumpAndSettle();
    expect(find.text('2 consultorios encontrados'), findsOneWidget);
    await seleccionar(tester, 'Piso 2');
    expect(find.text('1 consultorio encontrado'), findsOneWidget);
    expect(find.text('Consultorio 101'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('filtro-consultorio-numero')),
      '999',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No hay consultorios que coincidan con los filtros.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('filtro-consultorio-numero')),
      '',
    );
    await seleccionar(tester, 'Todos los pisos');
    expect(find.text('3 consultorios encontrados'), findsOneWidget);
    await seleccionarPorClave(tester, 'orden-consultorio-campo', 'ID');
    await seleccionarPorClave(
      tester,
      'orden-consultorio-direccion',
      'Descendente',
    );
    expect(
      tester.getTopLeft(find.text('ID 3 · Piso 2')).dy,
      lessThan(tester.getTopLeft(find.text('ID 2 · Piso 1')).dy),
    );
    expect(
      tester.getTopLeft(find.text('ID 2 · Piso 1')).dy,
      lessThan(tester.getTopLeft(find.text('ID 1 · Piso 1')).dy),
    );
    await tester.enterText(
      find.byKey(const ValueKey('filtro-consultorio-id')),
      '2',
    );
    await tester.pumpAndSettle();
    expect(find.text('Consultorio 102'), findsOneWidget);
    expect(find.text('1 consultorio encontrado'), findsOneWidget);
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
            seleccion: SeleccionAgendaMedica(fecha: DateTime(2026, 10, 26)),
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
                diaSemana: 'LUNES',
                horaInicio: '11:00',
                horaFin: '12:00',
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
                fecha: DateTime(2026, 10, 26),
                numero: 2,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.widgetWithText(ListTile, 'Lunes 26/10/2026'), findsOneWidget);
    expect(find.textContaining('Reserva 2'), findsNothing);
    await tester.tap(find.widgetWithText(ListTile, 'Lunes 26/10/2026'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reserva 2'), findsOneWidget);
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
}
