// Widget tests del CU 4.2 «Suspender turno» (plan §6 M3.4): render del
// listado con contador y badges, búsqueda en vivo por médico/especialidad y
// sin tildes, diálogo de suspensión en dos pasos (preview con fecha en vigor y
// reservas, cancelación sin llamada, confirmación con la fecha EXACTA del
// preview) y habilitación (solo en suspendidos, valores precargados, 409 sin
// perder datos y 404 con recarga).
//
// Los fakes (`fakes.dart`) se inyectan por `SuspenderTurnoView(repo: fake)`
// porque la vista instancia el view model en `initState`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/ui/componentes/banner_mensaje.dart';
import 'package:medisync/ui/componentes/campo_formulario.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/suspender_turno/suspender_turno_view.dart';

import 'fakes.dart';

/// Campo de búsqueda: el `TextField` interno del `CampoFormulario` de la
/// vista (es el único de la pantalla).
final campoBusqueda = find.descendant(
  of: find.byType(CampoFormulario),
  matching: find.byType(TextFormField),
);

/// Monta la pantalla con el fake (superficie ancha como los demás tests de
/// UI), espera la carga inicial del listado y devuelve el fake inyectado.
Future<FakeTurnoRepo> montarPantalla(
  WidgetTester tester, {
  FakeTurnoRepo? repo,
}) async {
  final fake = repo ?? FakeTurnoRepo();
  await tester.binding.setSurfaceSize(const Size(1280, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: SuspenderTurnoView(repo: fake),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

/// Lleva el finder a la zona visible (la pantalla y los diálogos scrollean)
/// y lo toca.
Future<void> tocar(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
}

/// Filtra «ortega» (aísla la tarjeta HABILITADO de la Dra. María Ortega) y
/// abre su diálogo de suspensión; devuelve el finder del `Dialog`.
Future<Finder> abrirDialogoSuspensionDeOrtega(WidgetTester tester) async {
  await tester.enterText(campoBusqueda, 'ortega');
  await tester.pumpAndSettle();
  await tocar(tester, find.widgetWithText(OutlinedButton, 'Suspender turno'));
  await tester.pumpAndSettle();
  return find.byType(Dialog);
}

/// Filtra «mendez» (aísla la tarjeta SUSPENDIDO_TEMPORAL de la Dra. Laura
/// Méndez) y abre su diálogo de habilitación; devuelve el finder del `Dialog`.
Future<Finder> abrirDialogoHabilitacionDeMendez(WidgetTester tester) async {
  await tester.enterText(campoBusqueda, 'mendez');
  await tester.pumpAndSettle();
  await tocar(tester, find.widgetWithText(OutlinedButton, 'Habilitar'));
  await tester.pumpAndSettle();
  return find.byType(Dialog);
}

/// Pulsa «Revisar suspensión» dentro del diálogo abierto y espera el preview.
Future<void> revisarSuspension(WidgetTester tester, Finder dialogo) async {
  await tocar(
    tester,
    find.descendant(
      of: dialogo,
      matching: find.widgetWithText(FilledButton, 'Revisar suspensión'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renderiza el listado con contador y los 3 badges de estado', (
    tester,
  ) async {
    await montarPantalla(tester);

    // encabezado y contador literal del view model
    expect(find.text('Funcionario · Atención semanal'), findsOneWidget);
    expect(find.text('8 turno(s) de atención'), findsOneWidget);
    expect(find.text('Turnos de atención'), findsOneWidget);

    // títulos resueltos por ID desde los catálogos del fake
    expect(find.text('Dr. Orlando Fernández — Terapia'), findsOneWidget);
    expect(find.text('Dra. María Ortega — Pediatría'), findsOneWidget);
    expect(find.text('Dra. Laura Méndez — Oftalmología'), findsOneWidget);

    // línea de detalles con día, franja, consultorio y capacidad
    expect(
      find.text('Viernes · 09:00 a 12:00 · Consultorio 1 · 12 números'),
      findsOneWidget,
    );

    // los 3 badges de estado presentes (6 HABILITADO + 1 temporal + 1 perm.)
    expect(find.text('Disponible'), findsNWidgets(6));
    expect(find.text('Suspendido temporalmente'), findsOneWidget);
    expect(find.text('Suspendido permanentemente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la búsqueda en vivo filtra por médico («ortega»)', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.enterText(campoBusqueda, 'ortega');
    await tester.pumpAndSettle();

    expect(find.text('Dra. María Ortega — Pediatría'), findsOneWidget);
    expect(find.text('1 turno(s) de atención'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández — Terapia'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la búsqueda en vivo filtra por especialidad («terapia»)', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.enterText(campoBusqueda, 'terapia');
    await tester.pumpAndSettle();

    // los dos turnos de Terapia (Fernández y Benítez), el resto fuera
    expect(find.text('Dr. Orlando Fernández — Terapia'), findsOneWidget);
    expect(find.text('Dr. Felipe Benítez — Terapia'), findsOneWidget);
    expect(find.text('Dra. María Ortega — Pediatría'), findsNothing);
    expect(find.text('2 turno(s) de atención'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la búsqueda sin tildes encuentra igual («maria» → Ortega)', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.enterText(campoBusqueda, 'maria');
    await tester.pumpAndSettle();

    expect(find.text('Dra. María Ortega — Pediatría'), findsOneWidget);
    expect(find.text('1 turno(s) de atención'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el filtro por día muestra solo turnos de ese día', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.tap(find.byType(DropdownButtonFormField<DiaSemana?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Miércoles').last);
    await tester.pumpAndSettle();

    expect(find.text('2 turno(s) de atención'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández — Terapia'), findsOneWidget);
    expect(find.text('Dr. Gonzalo Morales — Urología'), findsOneWidget);
    expect(find.text('Dra. María Ortega — Pediatría'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el filtro por estado se combina con el día de la semana', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.tap(find.byType(DropdownButtonFormField<DiaSemana?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Viernes').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<EstadoTurno?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspendido permanentemente').last);
    await tester.pumpAndSettle();

    expect(find.text('1 turno(s) de atención'), findsOneWidget);
    expect(find.text('Dr. Andrés Silva — Psiquiatría'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández — Terapia'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el filtro por estado se puede usar junto a la búsqueda', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.enterText(campoBusqueda, 'mendez');
    await tester.tap(find.byType(DropdownButtonFormField<EstadoTurno?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspendido temporalmente').last);
    await tester.pumpAndSettle();

    expect(find.text('1 turno(s) de atención'), findsOneWidget);
    expect(find.text('Dra. Laura Méndez — Oftalmología'), findsOneWidget);
    expect(find.text('Dra. María Ortega — Pediatría'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin coincidencias muestra el estado vacío del mock-up', (
    tester,
  ) async {
    await montarPantalla(tester);

    await tester.enterText(campoBusqueda, 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('0 turno(s) de atención'), findsOneWidget);
    expect(
      find.text('No hay turnos que coincidan con tu búsqueda.'),
      findsOneWidget,
    );
    expect(find.text('Dra. María Ortega — Pediatría'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Revisar suspensión» llama al repo y muestra fecha y reservas', (
    tester,
  ) async {
    final fake = await montarPantalla(tester);
    final dialogo = await abrirDialogoSuspensionDeOrtega(tester);

    // el diálogo abre con el detalle del turno elegido
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text(
          'Dra. María Ortega · Pediatría · Viernes, 09:00 a 12:00 · '
          'Consultorio 1',
        ),
      ),
      findsOneWidget,
    );

    await revisarSuspension(tester, dialogo);

    // llamó al repo con el turno de la tarjeta y el radio Temporal por
    // DEFECTO (verificado con el argumento capturado)
    expect(fake.llamadasPrevisualizar, 1);
    expect(fake.argsPrevisualizar, (turnoId: 3, tipo: TipoSuspension.TEMPORAL));

    // sección «Revisar suspensión» con la fecha en vigor es-UY del preview
    expect(
      find.descendant(of: dialogo, matching: find.text('Revisar suspensión')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text('Entrará en vigor el 29 de octubre de 2026.'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text(
          'Se mantienen 2 reservas confirmadas. La suspensión comienza '
          'después de la última consulta reservada.',
        ),
      ),
      findsOneWidget,
    );

    // filas de reservas con numero · paciente · cédula · estado
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text('7 · Romina Oliveira · 4.821.934-2 · Reservado'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text('1 · Romina Oliveira · 4.821.934-2 · Reservado'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('el preview sin reservas informa aplicación inmediata (4.1A)', (
    tester,
  ) async {
    final fake = FakeTurnoRepo()..reservasAfectadas = const [];
    await montarPantalla(tester, repo: fake);
    final dialogo = await abrirDialogoSuspensionDeOrtega(tester);

    await revisarSuspension(tester, dialogo);

    expect(
      find.descendant(
        of: dialogo,
        matching: find.text(
          'No hay reservas confirmadas pendientes. La suspensión se aplica '
          'de forma inmediata.',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text('Entrará en vigor el 29 de octubre de 2026.'),
      ),
      findsOneWidget,
    );
    // sin filas de reservas
    expect(
      find.descendant(
        of: dialogo,
        matching: find.text('7 · Romina Oliveira · 4.821.934-2 · Reservado'),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('el radio «Permanente» llega al preview como tipo elegido', (
    tester,
  ) async {
    final fake = await montarPantalla(tester);
    final dialogo = await abrirDialogoSuspensionDeOrtega(tester);

    await tocar(
      tester,
      find.descendant(of: dialogo, matching: find.text('Permanente')),
    );
    await tester.pumpAndSettle();
    await revisarSuspension(tester, dialogo);

    expect(fake.llamadasPrevisualizar, 1);
    expect(fake.argsPrevisualizar, (
      turnoId: 3,
      tipo: TipoSuspension.PERMANENTE,
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Cancelar» cierra el diálogo sin llamar a confirmar', (
    tester,
  ) async {
    final fake = await montarPantalla(tester);
    final dialogo = await abrirDialogoSuspensionDeOrtega(tester);
    await revisarSuspension(tester, dialogo);

    await tocar(
      tester,
      find.descendant(of: dialogo, matching: find.text('Cancelar')),
    );
    await tester.pumpAndSettle();

    // el diálogo se cierra y NO hubo llamada a confirmar (paso 6.1A)
    expect(find.byType(Dialog), findsNothing);
    expect(fake.llamadasConfirmar, 0);
    // sin refresco del listado ni banner de éxito
    expect(fake.llamadasListarTurnos, FakeTurnoRepo.cantidadConsultorios);
    expect(
      find.text(
        'Suspensión confirmada desde el 29 de octubre de 2026. Las reservas '
        'confirmadas se mantienen.',
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '«Confirmar suspensión» envía la fecha y la huella del preview y refresca',
    (tester) async {
      final fake = await montarPantalla(tester);
      final dialogo = await abrirDialogoSuspensionDeOrtega(tester);
      await revisarSuspension(tester, dialogo);

      await tocar(
        tester,
        find.descendant(
          of: dialogo,
          matching: find.widgetWithText(FilledButton, 'Confirmar suspensión'),
        ),
      );
      await tester.pumpAndSettle();

      // envió EXACTAMENTE la `fechaEntradaEnVigor` y la huella que mostró el
      // preview (huella sintética del fake: 2 reservas + fecha 2026-10-29)
      expect(fake.llamadasConfirmar, 1);
      expect(fake.argsConfirmar, (
        turnoId: 3,
        tipo: TipoSuspension.TEMPORAL,
        fechaEnVigorConfirmada: '2026-10-29',
        huellaReservasConfirmadas: 'huella-demo-2-2026-10-29',
      ));

      // el diálogo cierra y aparece el banner de éxito del mock-up
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.text(
          'Suspensión confirmada desde el 29 de octubre de 2026. Las reservas '
          'confirmadas se mantienen.',
        ),
        findsOneWidget,
      );

      // el listado refresca: la tarjeta de Ortega queda suspendida temporal
      // con la acción «Habilitar» (el fake aplicó el cambio en memoria)
      expect(fake.llamadasListarTurnos, FakeTurnoRepo.cantidadConsultorios * 2);
      expect(find.text('Suspendido temporalmente'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Habilitar'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Suspender turno'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('«Habilitar» solo aparece en las tarjetas suspendidas', (
    tester,
  ) async {
    await montarPantalla(tester);

    // 2 suspendidas (Méndez temporal, Silva permanente) → 2 «Habilitar»
    expect(find.widgetWithText(OutlinedButton, 'Habilitar'), findsNWidgets(2));
    // 6 disponibles → 6 «Suspender turno»
    expect(
      find.widgetWithText(OutlinedButton, 'Suspender turno'),
      findsNWidgets(6),
    );

    // una tarjeta HABILITADO no muestra «Habilitar»
    await tester.enterText(campoBusqueda, 'ortega');
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(OutlinedButton, 'Suspender turno'),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutlinedButton, 'Habilitar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('habilitar confirma con el día y la franja precargados', (
    tester,
  ) async {
    final fake = await montarPantalla(tester);
    final dialogo = await abrirDialogoHabilitacionDeMendez(tester);

    // el diálogo abre con el detalle del turno y los valores PRECARGADOS
    expect(
      find.descendant(of: dialogo, matching: find.text('Habilitar turno')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialogo,
        matching: find.byType(DropdownButtonFormField<DiaSemana>),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogo, matching: find.text('Jueves')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogo, matching: find.text('14:00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogo, matching: find.text('18:00')),
      findsOneWidget,
    );

    await tocar(
      tester,
      find.descendant(
        of: dialogo,
        matching: find.widgetWithText(FilledButton, 'Confirmar'),
      ),
    );
    await tester.pumpAndSettle();

    // confirmó 200 con los valores precargados del turno (franja 'HH:mm:ss')
    expect(fake.llamadasHabilitar, 1);
    expect(fake.argsHabilitar, (
      turnoId: 2,
      diaSemana: DiaSemana.JUEVES,
      horaInicio: '14:00:00',
      horaFin: '18:00:00',
    ));

    // el diálogo cierra y el banner de éxito aparece
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Turno habilitado correctamente.'), findsOneWidget);

    // el listado refresca: la tarjeta de Méndez muestra «Disponible»
    expect(fake.llamadasListarTurnos, FakeTurnoRepo.cantidadConsultorios * 2);
    expect(find.text('Disponible'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Suspender turno'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('un 409 de habilitación conserva el diálogo y los valores', (
    tester,
  ) async {
    const mensaje = 'La franja se solapa con otro turno del médico.';
    final fake = FakeTurnoRepo()
      ..erroresHabilitar.add(const ErrorConflicto(mensaje));
    await montarPantalla(tester, repo: fake);
    final dialogo = await abrirDialogoHabilitacionDeMendez(tester);

    // edita el día a Lunes (dropdown precargado en Jueves)
    await tocar(
      tester,
      find.descendant(of: dialogo, matching: find.text('Jueves')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lunes'));
    await tester.pumpAndSettle();

    await tocar(
      tester,
      find.descendant(
        of: dialogo,
        matching: find.widgetWithText(FilledButton, 'Confirmar'),
      ),
    );
    await tester.pumpAndSettle();

    // envió el día EDITADO (el 409 llegó después de mandar la franja nueva)
    expect(fake.llamadasHabilitar, 1);
    expect(fake.argsHabilitar, (
      turnoId: 2,
      diaSemana: DiaSemana.LUNES,
      horaInicio: '14:00:00',
      horaFin: '18:00:00',
    ));

    // el diálogo PERMANECE ABIERTO con los valores conservados
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.descendant(of: dialogo, matching: find.text('Lunes')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogo, matching: find.text('14:00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogo, matching: find.text('18:00')),
      findsOneWidget,
    );

    // el `mensajeDeBackend` queda DENTRO del diálogo (banner de error)
    expect(
      find.descendant(of: dialogo, matching: find.text(mensaje)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('un 404 de habilitación cierra el diálogo y recarga', (
    tester,
  ) async {
    const mensaje = 'No se encontró el turno.';
    final fake = FakeTurnoRepo()
      ..erroresHabilitar.add(const ErrorNoEncontrado(mensaje));
    await montarPantalla(tester, repo: fake);
    final dialogo = await abrirDialogoHabilitacionDeMendez(tester);
    expect(
      fake.llamadasListarTurnos,
      FakeTurnoRepo.cantidadConsultorios,
    ); // solo la carga inicial

    await tocar(
      tester,
      find.descendant(
        of: dialogo,
        matching: find.widgetWithText(FilledButton, 'Confirmar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(fake.llamadasHabilitar, 1);
    // el 404 recargó el listado (carga inicial + refresco)
    expect(fake.llamadasListarTurnos, FakeTurnoRepo.cantidadConsultorios * 2);

    // el diálogo se cierra y el aviso queda en el banner global
    expect(find.byType(Dialog), findsNothing);
    expect(find.text(mensaje), findsOneWidget);

    // la tarjeta sigue suspendida (el fake no cambió su estado)
    expect(find.text('Suspendido temporalmente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'un 404 en el preview de suspensión cierra el diálogo y recarga',
    (tester) async {
      const mensaje = 'No se encontró el turno.';
      final fake = FakeTurnoRepo()
        ..erroresPrevisualizar.add(const ErrorNoEncontrado(mensaje));
      await montarPantalla(tester, repo: fake);
      final dialogo = await abrirDialogoSuspensionDeOrtega(tester);
      expect(
        fake.llamadasListarTurnos,
        FakeTurnoRepo.cantidadConsultorios,
      ); // solo la carga inicial

      await revisarSuspension(tester, dialogo);

      expect(fake.llamadasPrevisualizar, 1);
      // el 404 recargó el listado (carga inicial + refresco)
      expect(fake.llamadasListarTurnos, FakeTurnoRepo.cantidadConsultorios * 2);

      // el diálogo se cierra y el aviso queda en el banner global
      expect(find.byType(Dialog), findsNothing);
      expect(find.text(mensaje), findsOneWidget);
      expect(find.byType(BannerMensaje), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
