import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/novedades/novedades_view_model.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart';
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view.dart';
import 'package:medisync/ui/paciente/reservar_orden/reservar_orden_view_model.dart';

/// Repositorio de anuncios falso para la landing de las pruebas (MISMA pieza
/// de `app_router_test`/`guard_portal_paciente_test`/
/// `inicio_paciente_movil_view_test`): post-merge el default de
/// `NovedadesViewModel` es HTTP — en el host de pruebas el real respondería
/// error/flake; con el falso la lista queda vacía SIN error.
class _NovedadesVacias implements AnuncioRepository {
  const _NovedadesVacias();

  @override
  Future<List<Anuncio>> listar() async => const [];

  @override
  Future<Anuncio> publicar({
    required String titulo,
    required String? texto,
    required List<ImagenAnuncioAdjunta> imagenes,
  }) => throw UnsupportedError('El falso del test no publica.');

  @override
  Future<Anuncio> editar({
    required int id,
    required String titulo,
    required String? texto,
    required List<String> rutasAEliminar,
    required List<ImagenAnuncioAdjunta> imagenesNuevas,
  }) => throw UnsupportedError('El falso del test no edita.');

  @override
  Future<void> eliminar(int id) =>
      throw UnsupportedError('El falso del test no elimina.');
}

NovedadesViewModel _novedadesVacias() =>
    NovedadesViewModel(repositorio: const _NovedadesVacias());

/// Tests de M4·routing (plan móvil 2 §2.5/§4.2, M1.4 del plan Móvil 4): la
/// ruta `pacienteReservaConfirmada` navega CON el paquete
/// `DatosConfirmacionReserva` (`extra`, compartido con la web), el guard
/// redirige al wizard si llega SIN datos y la pestaña activa del shell
/// móvil para ambas pantallas es «Reservas» (plan móvil 10, ETA 2: el
/// wizard ya no es pestaña — su ruta sigue viva como pantalla apilada y
/// resalta la nueva pestaña del listado).
void main() {
  DatosConfirmacionReserva datosFija() => DatosConfirmacionReserva(
        reserva: Reserva(
          id: 74990,
          turnoId: 1,
          fecha: DateTime(2026, 11, 18),
          numeroEnTurno: 1,
          estado: EstadoReserva.RESERVADO,
          medicoId: 1,
          especialidadId: 1,
          pacienteId: 1,
        ),
        horaInicioTurno: '09:00',
        nombreEspecialidad: 'Terapia',
        nombreMedico: 'Dr. Orlando Fernández',
        nombreConsultorio: 'Consultorio 3',
      );

  GoRouter routerTestigo(NovedadesViewModel modelo) => crearAppRouter(
    // Mock demo explícito: el test arranca en /paciente (el portal monta y
    // consume el repo del shell) y navega al wizard. Desde el swap de la
    // fase de conexión (plan §2.1) el default del shell es HTTP.
    ubicacionInicial: RutaApp.paciente.path,
    novedades: modelo,
    repositorioReservas: ReservaRepoMock(),
  );

  testWidgets('Con datos, la confirmación renderiza con extra (no relee)',
      (tester) async {
    final modelo = _novedadesVacias();
    addTearDown(modelo.dispose);
    final router = routerTestigo(modelo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    router.goNamed(
      RutaApp.pacienteReservaConfirmada.name,
      extra: datosFija(),
    );
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservaConfirmada.path,
    );
    expect(find.byType(ConfirmacionReservaMovilView), findsOneWidget);
    expect(find.text('¡Reserva confirmada!'), findsOneWidget);
    expect(find.text('Código: #MS-74990'), findsOneWidget);
    // Datos navegacon con la reserva (no la saca del repo).
    expect(find.text('Terapia'), findsOneWidget);
    expect(find.text('Consultorio 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Guard: sin datos redirige al wizard (reservar-orden)',
      (tester) async {
    final modelo = _novedadesVacias();
    addTearDown(modelo.dispose);
    final router = routerTestigo(modelo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    // Deep link «pegado» sin extra: el guard debe mandar al wizard
    // (equivalente del `location.replace` del mockup).
    router.goNamed(RutaApp.pacienteReservaConfirmada.name);
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservarOrden.path,
    );
    expect(find.byType(ConfirmacionReservaMovilView), findsNothing);
    // El wizard montó en la ruta (M4 cablea la sección «Reservar orden»).
    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El guard también aplica al deep link de arranque directo',
      (tester) async {
    final modelo = _novedadesVacias();
    addTearDown(modelo.dispose);
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.pacienteReservaConfirmada.path,
      novedades: modelo,
      repositorioReservas: ReservaRepoMock(), // default HTTP tras el swap
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    // Arranque en la confirmación SIN datos → redirigido al wizard.
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservarOrden.path,
    );
    expect(find.byType(ConfirmacionReservaMovilView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La tab «Reservas» queda activa en wizard Y confirmación',
      (tester) async {
    final modelo = _novedadesVacias();
    addTearDown(modelo.dispose);
    final router = routerTestigo(modelo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    Finder pestanaActiva(String etiqueta) => find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.data == etiqueta &&
          widget.style == AppTheme.textoTabMovilActiva,
    );

    // En el wizard la pestaña «Reservas» está activa (ETA 2: el wizard ya
    // no es tab; su ruta resalta la pestaña nueva del listado).
    router.goNamed(RutaApp.pacienteReservarOrden.name);
    await tester.pumpAndSettle();
    expect(pestanaActiva('Reservas'), findsOneWidget);
    expect(pestanaActiva('Inicio'), findsNothing);

    router.goNamed(
      RutaApp.pacienteReservaConfirmada.name,
      extra: datosFija(),
    );
    await tester.pumpAndSettle();

    // En la confirmación el tab «Reservas» TAMBIÉN está marcado (ETA 2:
    // la confirmación vive en el flujo del wizard, que ya no es tab).
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.data == 'Reservas' &&
            widget.style == AppTheme.textoTabMovilActiva,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.data == 'Inicio' &&
            widget.style == AppTheme.textoTabMovilActiva,
      ),
      findsNothing,
    );
    expect(router.routeInformationProvider.value.uri.path,
        RutaApp.pacienteReservaConfirmada.path);
    expect(find.byType(ReservarOrdenMovilView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El wizard se cableó en la ruta /paciente/reservar-orden',
      (tester) async {
    final modelo = _novedadesVacias();
    addTearDown(modelo.dispose);
    final router = routerTestigo(modelo);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    router.goNamed(RutaApp.pacienteReservarOrden.name);
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteReservarOrden.path,
    );
    expect(find.text('Seleccionar especialidad'), findsOneWidget);
    expect(find.text('Confirmar reserva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
