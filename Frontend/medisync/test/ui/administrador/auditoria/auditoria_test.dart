import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/auditoria_repo.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/registro_auditoria.dart';
import 'package:medisync/ui/administrador/auditoria/auditoria_view.dart';
import 'package:medisync/ui/administrador/auditoria/auditoria_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

RegistroAuditoria registro(int id, {bool sistema = false, DateTime? fecha}) =>
    RegistroAuditoria(
  id: id,
  fecha: fecha ?? DateTime(2026, 11, 20, 10, 30),
  tabla: 'reserva_orden',
  operacion: OperacionAuditoria.modificacion,
  esSistema: sistema,
  filaId: {'id': id},
  usuarioId: sistema ? null : 7,
  actorNombre: sistema ? null : 'Ana Pérez',
  actorCedula: sistema ? null : '12345678',
  actorPerfil: sistema ? null : Perfil.paciente,
  procesoSistema: sistema ? 'RECORDATORIOS' : null,
  datosAnteriores: const {'estado': 'RESERVADO'},
  datosNuevos: const {'estado': 'CANCELADO'},
);

/// Repo falso: guarda cada consulta y responde con [total] registros
/// numerados, de a páginas, del más reciente al más antiguo. Con [porDia]
/// reparte los registros en días (20/11, 19/11, …); sin él, todos el 20/11.
class RepoFalso implements AuditoriaRepository {
  RepoFalso({this.total = 3, this.error, this.porDia});

  final int total;
  final int? porDia;
  ApiError? error;
  final consultas = <({FiltroAuditoria filtro, int pagina})>[];
  Completer<void>? bloqueo;

  @override
  Future<PaginaAuditoria> listar(
    FiltroAuditoria filtro, {
    int pagina = 0,
    int tamano = 20,
  }) async {
    consultas.add((filtro: filtro, pagina: pagina));
    await bloqueo?.future;
    final fallo = error;
    if (fallo != null) throw fallo;
    final desde = pagina * tamano;
    final hasta = (desde + tamano).clamp(0, total);
    return PaginaAuditoria(
      registros: [
        for (var i = desde; i < hasta; i++)
          registro(
            i + 1,
            fecha: porDia == null
                ? null
                : DateTime(2026, 11, 20 - i ~/ porDia!, 23 - i % porDia!),
          ),
      ],
      total: total,
    );
  }
}

void main() {
  group('AuditoriaViewModel', () {
    test('nunca corta un día: trae páginas hasta completarlo', () async {
      // 20/11: 1-3 · 19/11: 4-6 · 18/11: 7 — páginas de a 2
      final repo = RepoFalso(total: 7, porDia: 3);
      final vm = AuditoriaViewModel(repositorio: repo, tamanoPagina: 2);

      await vm.cargar();
      // la página 0 (1, 2) no completaba el 20/11: se pidió la 1 (3, 4);
      // el 19/11 quedó a medias y no se muestra todavía
      expect(vm.registros.map((r) => r.id), [1, 2, 3]);
      expect(repo.consultas.map((c) => c.pagina), [0, 1]);
      expect(vm.hayMas, isTrue);

      await vm.cargarMas();
      // la página 2 (5, 6) tampoco cerraba el 19/11; con la 3 (7) se
      // terminó todo
      expect(vm.registros.map((r) => r.id), [1, 2, 3, 4, 5, 6, 7]);
      expect(repo.consultas.map((c) => c.pagina), [0, 1, 2, 3]);
      expect(vm.hayMas, isFalse);
      expect(vm.cargandoMas, isFalse);
    });

    test('«cargar más» suma al menos un día entero y deja el siguiente en espera',
        () async {
      // 5 días de 2 registros, páginas de a 3
      final repo = RepoFalso(total: 10, porDia: 2);
      final vm = AuditoriaViewModel(repositorio: repo, tamanoPagina: 3);

      await vm.cargar();
      expect(vm.registros.map((r) => r.id), [1, 2]);

      await vm.cargarMas();
      // trajo 4, 5 y 6: el 19/11 (3, 4) quedó completo; el 18/11 (5, 6)
      // puede seguir en la página siguiente, así que espera
      expect(vm.registros.map((r) => r.id), [1, 2, 3, 4]);
      expect(vm.registros.map((r) => r.fecha.day).toSet(), {20, 19});
      expect(vm.hayMas, isTrue);
    });

    test('cambiar un filtro vuelve a la primera página con el filtro', () async {
      final repo = RepoFalso();
      final vm = AuditoriaViewModel(repositorio: repo);
      await vm.cargar();

      vm.elegirTipo(TipoUsuarioAuditoria.medico);
      await pumpEventQueue();

      expect(repo.consultas.last.filtro.tipo, TipoUsuarioAuditoria.medico);
      expect(repo.consultas.last.pagina, 0);
    });

    test('el buscador espera la demora antes de consultar', () async {
      final repo = RepoFalso();
      final vm = AuditoriaViewModel(
        repositorio: repo,
        demoraBusqueda: const Duration(milliseconds: 20),
      );
      await vm.cargar();

      vm.cambiarUsuario('an');
      vm.cambiarUsuario('ana');
      expect(repo.consultas, hasLength(1));

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(repo.consultas, hasLength(2));
      expect(repo.consultas.last.filtro.usuario, 'ana');
      vm.dispose();
    });

    test('elegir un «desde» posterior a «hasta» descarta «hasta»', () async {
      final vm = AuditoriaViewModel(repositorio: RepoFalso());
      vm.elegirHasta(DateTime(2026, 11, 10));
      vm.elegirDesde(DateTime(2026, 11, 15));
      await pumpEventQueue();

      expect(vm.filtro.desde, DateTime(2026, 11, 15));
      expect(vm.filtro.hasta, isNull);
    });

    test('una respuesta vieja no pisa la del filtro nuevo', () async {
      final repo = RepoFalso()..bloqueo = Completer<void>();
      final vm = AuditoriaViewModel(repositorio: repo);
      final vieja = vm.cargar();

      vm.elegirTipo(TipoUsuarioAuditoria.sistema);
      repo.bloqueo!.complete();
      await vieja;
      await pumpEventQueue();

      expect(vm.filtro.tipo, TipoUsuarioAuditoria.sistema);
      expect(vm.cargando, isFalse);
      expect(repo.consultas, hasLength(2));
    });

    test('un ApiError deja el mensaje del backend', () async {
      final vm = AuditoriaViewModel(
        repositorio: RepoFalso(error: const ErrorServidor('Falló el servidor.')),
      );

      await vm.cargar();

      expect(vm.error, 'Falló el servidor.');
      expect(vm.registros, isEmpty);
      expect(vm.cargando, isFalse);
    });
  });

  group('AuditoriaView', () {
    Future<RepoFalso> montar(WidgetTester tester, {RepoFalso? repo}) async {
      final repositorio = repo ?? RepoFalso(total: 2);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(body: AuditoriaView(repositorio: repositorio)),
        ),
      );
      await tester.pumpAndSettle();
      return repositorio;
    }

    testWidgets('agrupa por día y por persona, con la hora de cada acción',
        (tester) async {
      await montar(tester);

      expect(find.text('Registro de auditoría'), findsOneWidget);
      expect(find.text('2 acciones registradas'), findsOneWidget);
      // un día, una persona con sus dos acciones
      expect(find.text('Viernes 20/11/2026'), findsOneWidget);
      expect(find.text('Ana Pérez'), findsOneWidget);
      expect(find.text('CI 12345678'), findsOneWidget);
      // en el título del día y en la cabecera de la persona
      expect(find.text('2 acciones'), findsNWidgets(2));
      expect(find.text('10:30'), findsNWidgets(2));
      expect(find.text('Canceló una reserva'), findsNWidgets(2));
      expect(find.text('Reserva #1'), findsOneWidget);
      // foto (o iniciales) junto al nombre
      expect(find.byKey(const ValueKey('avatar-auditoria-usuario:7')), findsOneWidget);
      // los campos modificados se ven sin desplegar nada
      expect(find.text('Estado: RESERVADO → CANCELADO'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('el filtro de tipo de usuario consulta al servidor',
        (tester) async {
      final repo = await montar(tester);

      await tester.tap(find.byKey(const ValueKey('filtro-auditoria-tipo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sistema').last);
      await tester.pumpAndSettle();

      expect(repo.consultas.last.filtro.tipo, TipoUsuarioAuditoria.sistema);
      await tester.ensureVisible(
        find.byKey(const ValueKey('auditoria-limpiar-filtros')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('auditoria-limpiar-filtros')));
      await tester.pumpAndSettle();
      expect(repo.consultas.last.filtro.vacio, isTrue);
    });

    testWidgets('sin resultados con filtros lo indica', (tester) async {
      await montar(tester, repo: RepoFalso(total: 0));

      expect(find.text('Todavía no hay acciones registradas.'), findsOneWidget);
    });

    testWidgets('un error muestra el aviso y «Reintentar»', (tester) async {
      final repo = RepoFalso(error: const ErrorServidor('Falló el servidor.'));
      await montar(tester, repo: repo);

      expect(find.text('Falló el servidor.'), findsOneWidget);
      repo.error = null;
      await tester.ensureVisible(find.text('Reintentar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(repo.consultas, hasLength(2));
      expect(find.text('3 acciones registradas'), findsOneWidget);
    });

    testWidgets('la flecha «Volver arriba» aparece al bajar y sube al tocarla',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await montar(tester, repo: RepoFalso(total: 20));

      double opacidad() => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.byKey(const ValueKey('boton-volver-arriba')),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      final scroll = find.byType(Scrollable).first;
      double posicion() =>
          tester.state<ScrollableState>(scroll).position.pixels;

      expect(opacidad(), 0);

      await tester.drag(scroll, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(posicion(), greaterThan(400));
      expect(opacidad(), 1);

      await tester.tap(find.byKey(const ValueKey('boton-volver-arriba')));
      await tester.pumpAndSettle();
      expect(posicion(), 0);
      expect(opacidad(), 0);
    });

    for (final ancho in [320.0, 1280.0]) {
      testWidgets('no se desborda en $ancho', (tester) async {
        await tester.binding.setSurfaceSize(Size(ancho, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await montar(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
