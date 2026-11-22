import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/repositories/notificaciones_repo.dart';
import 'package:medisync/domain/models/notificacion.dart';
import 'package:medisync/ui/componentes/panel/barra_panel.dart';
import 'package:medisync/ui/componentes/panel/campana_notificaciones.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

class _NotificacionesFake implements NotificacionesRepo {
  _NotificacionesFake(this.notificaciones, {this.fallaAlListar = false});

  List<Notificacion> notificaciones;
  bool fallaAlListar;
  bool fallaAlBorrar = false;
  int marcadas = 0;
  final borradas = <int>[];
  int borradasTodas = 0;

  @override
  Future<void> eliminar(int id) async {
    if (fallaAlBorrar) throw Exception('caído');
    borradas.add(id);
    notificaciones = [
      for (final n in notificaciones)
        if (n.id != id) n,
    ];
  }

  @override
  Future<void> eliminarTodas() async {
    if (fallaAlBorrar) throw Exception('caído');
    borradasTodas++;
    notificaciones = [];
  }

  @override
  Future<int> contarNoLeidas() async =>
      notificaciones.where((n) => !n.leida).length;

  @override
  Future<List<Notificacion>> listar() async {
    if (fallaAlListar) throw Exception('caído');
    return notificaciones;
  }

  @override
  Future<void> marcarLeidas() async {
    marcadas++;
    notificaciones = [
      for (final n in notificaciones)
        Notificacion(
          id: n.id,
          titulo: n.titulo,
          mensaje: n.mensaje,
          fecha: n.fecha,
          leida: true,
        ),
    ];
  }
}

Notificacion _notificacion(int id, {bool leida = false}) => Notificacion(
  id: id,
  titulo: 'Recordatorio de consulta $id',
  mensaje: 'Le recordamos su consulta número $id.',
  fecha: DateTime(2026, 11, 16, 9, 30),
  leida: leida,
);

/// La barra completa (como la usan los paneles) con la campana.
Future<void> _montar(
  WidgetTester tester, {
  NotificacionesRepo? repositorio,
  double ancho = 1280,
}) async {
  await tester.binding.setSurfaceSize(Size(ancho, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        appBar: BarraPanel(
          rotulo: 'Prueba - MediSync',
          nombreUsuario: 'Ana Prueba',
          opcionesExtendidas: const SizedBox.shrink(),
          anchoOpcionesExtendidas: 0,
          opcionesCompactas: const SizedBox.shrink(),
          onAbrirCuenta: (_) {},
          repositorioNotificaciones: repositorio,
        ),
        body: const SizedBox.shrink(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _abrir(WidgetTester tester) async {
  await tester.tap(find.byKey(CampanaNotificaciones.clave));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('La campana está pegada a la izquierda de la cuenta', (
    tester,
  ) async {
    await _montar(tester);

    final campana = tester.getRect(find.byKey(CampanaNotificaciones.clave));
    final cuenta = tester.getRect(find.byKey(BarraPanel.claveCuenta));
    expect(campana.right, lessThanOrEqualTo(cuenta.left));
    expect(cuenta.left - campana.right, lessThan(AppTheme.espacioSm));
    expect(campana.center.dy, closeTo(cuenta.center.dy, 1));
  });

  testWidgets('Con notificaciones sin leer muestra la bolita azul', (
    tester,
  ) async {
    await _montar(
      tester,
      repositorio: _NotificacionesFake([
        _notificacion(1),
        _notificacion(2, leida: true),
      ]),
    );

    final bolita = tester.widget<Container>(
      find.byKey(CampanaNotificaciones.claveIndicadorNoLeidas),
    );
    expect((bolita.decoration! as BoxDecoration).color, AppTheme.primario);
  });

  testWidgets('Sin notificaciones sin leer no hay bolita', (tester) async {
    await _montar(
      tester,
      repositorio: _NotificacionesFake([_notificacion(1, leida: true)]),
    );

    expect(
      find.byKey(CampanaNotificaciones.claveIndicadorNoLeidas),
      findsNothing,
    );
  });

  testWidgets(
    'Al abrirla muestra las notificaciones, resalta las nuevas y las marca '
    'como leídas',
    (tester) async {
      final repo = _NotificacionesFake([
        _notificacion(1),
        _notificacion(2, leida: true),
      ]);
      await _montar(tester, repositorio: repo);

      await _abrir(tester);

      expect(find.text(CampanaNotificaciones.textoTitulo), findsWidgets);
      expect(find.text('Recordatorio de consulta 1'), findsOneWidget);
      expect(find.text('Le recordamos su consulta número 2.'), findsOneWidget);
      expect(find.text('16/11/2026 09:30'), findsNWidgets(2));
      expect(repo.marcadas, 1);
      // La bolita de la campana desaparece al verlas.
      expect(
        find.byKey(CampanaNotificaciones.claveIndicadorNoLeidas),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Si ya estaban todas leídas no las vuelve a marcar', (
    tester,
  ) async {
    final repo = _NotificacionesFake([_notificacion(1, leida: true)]);
    await _montar(tester, repositorio: repo);

    await _abrir(tester);

    expect(repo.marcadas, 0);
  });

  testWidgets('Sin notificaciones muestra el mensaje vacío', (tester) async {
    await _montar(tester, repositorio: _NotificacionesFake([]));

    await _abrir(tester);

    expect(find.text(CampanaNotificaciones.textoVacio), findsOneWidget);
  });

  testWidgets('Si falla la carga avisa y permite reintentar', (tester) async {
    final repo = _NotificacionesFake([_notificacion(1)], fallaAlListar: true);
    await _montar(tester, repositorio: repo);

    await _abrir(tester);
    expect(find.text(CampanaNotificaciones.textoError), findsOneWidget);

    repo.fallaAlListar = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Recordatorio de consulta 1'), findsOneWidget);
  });

  testWidgets('La ✕ borra solo esa notificación de la bandeja', (tester) async {
    final repo = _NotificacionesFake([_notificacion(1), _notificacion(2)]);
    await _montar(tester, repositorio: repo);
    await _abrir(tester);

    await tester.tap(find.byKey(CampanaNotificaciones.claveBorrar(1)));
    await tester.pumpAndSettle();

    expect(repo.borradas, [1]);
    expect(find.text('Recordatorio de consulta 1'), findsNothing);
    expect(find.text('Recordatorio de consulta 2'), findsOneWidget);
    // El panel sigue abierto.
    expect(find.text(CampanaNotificaciones.textoBorrarTodas), findsOneWidget);
  });

  testWidgets('Si falla el borrado la notificación vuelve con un aviso', (
    tester,
  ) async {
    final repo = _NotificacionesFake([_notificacion(1), _notificacion(2)]);
    await _montar(tester, repositorio: repo);
    await _abrir(tester);
    repo.fallaAlBorrar = true;

    await tester.tap(find.byKey(CampanaNotificaciones.claveBorrar(1)));
    await tester.pumpAndSettle();

    expect(find.text('Recordatorio de consulta 1'), findsOneWidget);
    expect(find.text(CampanaNotificaciones.textoErrorBorrar), findsOneWidget);
  });

  testWidgets('«Borrar todas» pide confirmación en el panel', (tester) async {
    final repo = _NotificacionesFake([_notificacion(1), _notificacion(2)]);
    await _montar(tester, repositorio: repo);
    await _abrir(tester);

    await tester.tap(find.byKey(CampanaNotificaciones.claveBorrarTodas));
    await tester.pumpAndSettle();
    expect(
      find.text(CampanaNotificaciones.textoConfirmarBorrarTodas),
      findsOneWidget,
    );
    expect(repo.borradasTodas, 0);

    // Cancelar no borra nada.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.borradasTodas, 0);
    expect(find.text('Recordatorio de consulta 1'), findsOneWidget);

    await tester.tap(find.byKey(CampanaNotificaciones.claveBorrarTodas));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(CampanaNotificaciones.claveConfirmarBorrarTodas),
    );
    await tester.pumpAndSettle();

    expect(repo.borradasTodas, 1);
    expect(find.text(CampanaNotificaciones.textoVacio), findsOneWidget);
    // Sin notificaciones ya no se ofrece «Borrar todas».
    expect(find.byKey(CampanaNotificaciones.claveBorrarTodas), findsNothing);
  });

  testWidgets('Si falla «Borrar todas» se conservan con un aviso', (
    tester,
  ) async {
    final repo = _NotificacionesFake([_notificacion(1)]);
    await _montar(tester, repositorio: repo);
    await _abrir(tester);
    repo.fallaAlBorrar = true;

    await tester.tap(find.byKey(CampanaNotificaciones.claveBorrarTodas));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(CampanaNotificaciones.claveConfirmarBorrarTodas),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recordatorio de consulta 1'), findsOneWidget);
    expect(find.text(CampanaNotificaciones.textoErrorBorrar), findsOneWidget);
  });

  testWidgets('Sin sesión no consulta nada: sin bolita y panel vacío', (
    tester,
  ) async {
    await _montar(tester);

    expect(
      find.byKey(CampanaNotificaciones.claveIndicadorNoLeidas),
      findsNothing,
    );
    await _abrir(tester);
    expect(find.text(CampanaNotificaciones.textoVacio), findsOneWidget);
  });

  for (final ancho in [320.0, 420.0, 1280.0]) {
    testWidgets('La barra con la campana no desborda en $ancho', (
      tester,
    ) async {
      await _montar(
        tester,
        ancho: ancho,
        repositorio: _NotificacionesFake([
          for (var i = 1; i <= 8; i++) _notificacion(i),
        ]),
      );
      expect(tester.takeException(), isNull);

      await _abrir(tester);
      expect(find.text('Recordatorio de consulta 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
